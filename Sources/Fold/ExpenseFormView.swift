import SwiftUI
import PhotosUI

struct ExpenseFormView: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let expense: Expense?
    let defaultBucketID: UUID?
    let startWithScan: Bool

    @State private var title = ""
    @State private var amountText = ""
    @State private var date = Date.now
    @State private var bucketID: UUID?
    @State private var paidWith = "Bank"
    @State private var note = ""
    @State private var categoryID = "other"
    @State private var place: Place?
    @State private var categoryLocked = false
    @State private var bucketLocked = false
    @State private var showPicker = false
    @State private var photo: PhotosPickerItem?
    @State private var scanning = false
    @State private var placeEditor: PlaceDraft?
    @State private var locating = false
    @State private var locationError: String?
    @State private var showNote = false
    @State private var showDate = false
    @FocusState private var focus: Field?

    enum Field { case title, amount }

    private struct PlaceDraft: Identifiable {
        let id = UUID()
        var place: Place?
    }

    private var category: Category { store.category(categoryID) }
    private var amount: Decimal? { Decimal(string: amountText.replacingOccurrences(of: ",", with: "")) }
    private var canSave: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty && (amount ?? 0) > 0 }
    private var accountOptions: [String] { store.accounts.contains(paidWith) ? store.accounts : store.accounts + [paidWith] }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            HStack {
                Text("In bucket:").foregroundStyle(Color.foldMuted)
                Menu {
                    ForEach(store.buckets) { b in
                        Button(b.name) {
                            withAnimation(.snappy) { bucketID = b.id }
                            bucketLocked = true
                            Haptics.select()
                        }
                    }
                } label: { bucketChip }
                Spacer()
            }
            .padding(.horizontal, 24).padding(.vertical, 14)
            Divider()
            Spacer()
            fields
            Spacer()
        }
        .background(Color.foldBG)
        .safeAreaInset(edge: .bottom) { bottomBar }
        .photosPicker(isPresented: $showPicker, selection: $photo, matching: .images)
        .sheet(item: $placeEditor) { draft in
            PlaceEditor(initial: draft.place) { newPlace in
                withAnimation(.snappy) { place = newPlace }
            }
        }
        .onChange(of: photo) { _, item in if let item { Task { await scan(item) } } }
        .onChange(of: title) { _, new in autoFill(from: new) }
        .alert("Note", isPresented: $showNote) {
            TextField("Add a note", text: $note)
            Button("Done") {}
        }
        .alert("Location", isPresented: Binding(get: { locationError != nil }, set: { if !$0 { locationError = nil } })) {
            Button("OK") {}
        } message: { Text(locationError ?? "") }
        .task {
            load()
            if startWithScan { showPicker = true } else { focus = .title }
            // New expenses get the current location automatically; edits are left untouched.
            if expense == nil && place == nil { fetchCurrentLocation(silent: true) }
        }
    }

    private var topBar: some View {
        ZStack {
            Text(expense == nil ? "Add an expense" : "Edit expense").font(.headline)
            HStack {
                CircleIconButton(symbol: "xmark") { dismiss() }
                Spacer()
                CircleIconButton(symbol: "checkmark", tint: canSave ? Color.foldGreen : nil, action: save)
                    .disabled(!canSave)
                    .animation(.snappy(duration: 0.25), value: canSave)
            }
        }
        .padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 16)
    }

    private var bucketChip: some View {
        HStack(spacing: 8) {
            let b = store.buckets.first { $0.id == bucketID }
            BucketTile(bucket: b, size: 26)
            Text(b?.name ?? "No bucket").foregroundStyle(.primary)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private var fields: some View {
        VStack(spacing: 26) {
            HStack(spacing: 14) {
                Menu {
                    ForEach(store.categories) { c in
                        Button(c.title, systemImage: c.symbol) {
                            withAnimation(.snappy) { categoryID = c.id }
                            categoryLocked = true
                            Haptics.select()
                        }
                    }
                } label: {
                    Image(systemName: category.symbol).font(.title2).foregroundStyle(category.tint)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 56, height: 56)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.primary, lineWidth: 1))
                }
                VStack(spacing: 4) {
                    TextField("Enter a description", text: $title)
                        .font(.title2).focused($focus, equals: .title).submitLabel(.next)
                        .onSubmit { focus = .amount }
                    Rectangle().fill(focus == .title ? Color.foldGreen : .primary).frame(height: 2)
                }
            }
            HStack(spacing: 14) {
                Image(systemName: "indianrupeesign").font(.title2)
                    .frame(width: 56, height: 56)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.primary, lineWidth: 1))
                VStack(spacing: 4) {
                    TextField("0.00", text: $amountText)
                        .font(.system(size: 34, weight: .semibold)).keyboardType(.decimalPad)
                        .focused($focus, equals: .amount)
                    Rectangle().fill(focus == .amount ? Color.foldGreen : .primary).frame(height: 2)
                }
            }
            HStack(spacing: 10) {
                Text("Paid with")
                Menu {
                    ForEach(accountOptions, id: \.self) { a in
                        Button(a) { withAnimation(.snappy) { paidWith = a }; Haptics.select() }
                    }
                } label: { pill(paidWith, color: .primary) }
                Text("as").foregroundStyle(Color.foldMuted)
                Menu {
                    ForEach(store.categories) { c in
                        Button(c.title, systemImage: c.symbol) {
                            withAnimation(.snappy) { categoryID = c.id }
                            categoryLocked = true
                            Haptics.select()
                        }
                    }
                } label: { pill(category.title, color: category.tint) }
            }
            if let place { placeCard(place) } else { addPlaceButton }
            if scanning { ProgressView("Reading receipt…") }
            if let expense {
                VStack(spacing: 8) {
                    Text("Recorded \(expense.createdAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption).foregroundStyle(Color.foldMuted)
                    Button("Delete expense", role: .destructive) { store.delete(expense); dismiss() }
                }
            }
        }
        .padding(.horizontal, 36)
    }

    private func pill(_ text: String, color: Color) -> some View {
        Text(text).foregroundStyle(color).lineLimit(1)
            .padding(.horizontal, 14).padding(.vertical, 7)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.primary, lineWidth: 1))
    }

    private func placeCard(_ place: Place) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button { presentPlace(place) } label: {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "mappin.circle.fill").font(.title2).foregroundStyle(Color.foldGreen)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(place.displayName).font(.subheadline.weight(.semibold))
                        if !place.address.isEmpty, place.address != place.displayName {
                            Text(place.address).font(.footnote)
                        }
                        if !place.detailLine.isEmpty {
                            Text(place.detailLine).font(.footnote).foregroundStyle(Color.foldMuted)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "pencil").font(.footnote).foregroundStyle(Color.foldMuted)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            Button {
                withAnimation(.snappy) { self.place = nil }
                Haptics.impact()
            } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(Color.foldMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
    }

    private var addPlaceButton: some View {
        Button { presentPlace(nil) } label: {
            HStack(spacing: 12) {
                Image(systemName: "mappin.and.ellipse").foregroundStyle(Color.foldGreen)
                Text("Add location manually").foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Color.foldMuted)
            }
            .padding(14)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
    }

    private func presentPlace(_ place: Place?) {
        placeEditor = PlaceDraft(place: place)
    }

    /// One tap on the pin grabs the current spot; tap the location card afterwards to edit it.
    private func fetchCurrentLocation(silent: Bool = false) {
        guard !locating else { return }
        locating = true
        Task {
            defer { locating = false }
            do {
                let found = try await LocationFetcher.current()
                // An automatic fix must not overwrite a place the user typed while it was running.
                if silent, place != nil { return }
                withAnimation(.snappy) { place = found }
                Haptics.success()
            } catch {
                // The automatic attempt stays quiet; tapping the pin reports the reason.
                guard !silent else { return }
                Haptics.warning()
                locationError = error.localizedDescription
            }
        }
    }

    private var dateLabel: String {
        let cal = Calendar.current
        let time = date.formatted(.dateTime.hour().minute())
        if cal.isDateInToday(date) { return "Today, \(time)" }
        if cal.isDateInYesterday(date) { return "Yesterday, \(time)" }
        return date.formatted(.dateTime.day().month(.abbreviated).year()) + ", " + time
    }

    private var bottomBar: some View {
        HStack(spacing: 14) {
            Button { showDate = true } label: {
                Text(dateLabel).font(.headline).foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 6)
            }
            .popover(isPresented: $showDate) {
                VStack(spacing: 10) {
                    DatePicker("Date", selection: $date, in: ...Date.now.addingTimeInterval(86400 * 365), displayedComponents: .date)
                        .datePickerStyle(.graphical).labelsHidden()
                    Divider()
                    HStack {
                        Label("Time", systemImage: "clock")
                        Spacer()
                        DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    .padding(.horizontal, 4)
                }
                .padding().frame(width: 340)
                .presentationCompactAdaptation(.popover)
            }
            Spacer()
            barButton(locating ? "hourglass" : (place == nil ? "mappin.and.ellipse" : "mappin.circle.fill")) {
                fetchCurrentLocation()
            }
            .disabled(locating)
            barButton("camera") { showPicker = true }
            barButton(note.isEmpty ? "square.and.pencil" : "note.text") { showNote = true }
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 12).padding(.bottom, 6)
    }

    private func barButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Color.foldGreen)
                .frame(width: 44, height: 40)
        }
    }

    private func autoFill(from text: String) {
        guard expense == nil else { return }
        let learned = store.suggestion(for: text)
        withAnimation(.snappy(duration: 0.25)) {
            if !categoryLocked { categoryID = learned?.category ?? store.detectCategory(text) }
            if !bucketLocked {
                if let id = learned?.bucketID { bucketID = id }
                else if let match = store.bucketMatching(text) { bucketID = match.id }
            }
        }
    }

    private func scan(_ item: PhotosPickerItem) async {
        scanning = true
        defer { scanning = false; photo = nil }
        guard let data = try? await item.loadTransferable(type: Data.self) else { return }
        let parsed = ReceiptScanner.parse(await ReceiptScanner.lines(from: data))
        withAnimation(.snappy) {
            if let t = parsed.title, title.isEmpty { title = t }
            if let a = parsed.amount { amountText = "\(a)" }
        }
        if parsed.title != nil || parsed.amount != nil { Haptics.success() }
    }

    private func load() {
        if let expense {
            title = expense.title; amountText = "\(expense.amount)"; date = expense.date
            bucketID = expense.bucketID; paidWith = expense.paidWith; note = expense.note
            categoryID = store.categories.contains { $0.id == expense.category } ? expense.category : Category.fallback.id
            place = expense.place; categoryLocked = true; bucketLocked = true
        } else {
            paidWith = store.accounts.first ?? "Cash"
            bucketID = defaultBucketID ?? store.buckets.first?.id
            if defaultBucketID != nil { bucketLocked = true }
        }
    }

    private func save() {
        guard let amount else { return }
        var item = expense ?? Expense(title: title, amount: amount)
        item.title = title.trimmingCharacters(in: .whitespaces)
        item.amount = amount; item.date = date; item.bucketID = bucketID
        item.paidWith = paidWith; item.note = note; item.category = categoryID; item.place = place
        if expense == nil { store.add(item) } else { store.update(item) }
        dismiss()
    }
}
