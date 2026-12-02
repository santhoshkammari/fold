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
    @State private var category = Category.other
    @State private var categoryLocked = false
    @State private var bucketLocked = false
    @State private var showPicker = false
    @State private var photo: PhotosPickerItem?
    @State private var scanning = false
    @State private var showNote = false
    @FocusState private var focus: Field?

    enum Field { case title, amount }
    private let accounts = ["Bank", "Credit card", "UPI", "Cash"]

    private var amount: Decimal? { Decimal(string: amountText.replacingOccurrences(of: ",", with: "")) }
    private var canSave: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty && (amount ?? 0) > 0 }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            HStack {
                Text("In bucket:").foregroundStyle(Color.foldMuted)
                Menu {
                    Button("No bucket") { bucketID = nil; bucketLocked = true }
                    ForEach(store.buckets) { b in Button(b.name) { bucketID = b.id; bucketLocked = true } }
                } label: { bucketChip }
                Spacer()
            }
            .padding(.horizontal, 24).padding(.vertical, 14)
            Divider().overlay(Color.foldBar)
            Spacer()
            fields
            Spacer()
        }
        .background(Color.foldBG)
        .safeAreaInset(edge: .bottom) { bottomBar }
        .photosPicker(isPresented: $showPicker, selection: $photo, matching: .images)
        .onChange(of: photo) { _, item in if let item { Task { await scan(item) } } }
        .onChange(of: title) { _, new in autoFill(from: new) }
        .alert("Note", isPresented: $showNote) {
            TextField("Add a note", text: $note)
            Button("Done") {}
        }
        .task {
            load()
            if startWithScan { showPicker = true } else { focus = .title }
        }
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        ZStack {
            Text(expense == nil ? "Add an expense" : "Edit expense").font(.headline)
            HStack {
                CircleIconButton(symbol: "xmark") { dismiss() }
                Spacer()
                CircleIconButton(symbol: "checkmark", tint: canSave ? Color.foldGreen : nil, action: save)
                    .disabled(!canSave)
            }
        }
        .padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 16)
    }

    private var bucketChip: some View {
        HStack(spacing: 8) {
            let b = store.buckets.first { $0.id == bucketID }
            BucketTile(bucket: b, size: 26)
            Text(b?.name ?? "No bucket").foregroundStyle(.white)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private var fields: some View {
        VStack(spacing: 26) {
            HStack(spacing: 14) {
                Menu {
                    ForEach(Category.allCases) { c in
                        Button(c.title, systemImage: c.symbol) { category = c; categoryLocked = true }
                    }
                } label: {
                    Image(systemName: category.symbol).font(.title2).foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white, lineWidth: 1))
                }
                VStack(spacing: 4) {
                    TextField("Enter a description", text: $title)
                        .font(.title2).focused($focus, equals: .title).submitLabel(.next)
                        .onSubmit { focus = .amount }
                    Rectangle().fill(focus == .title ? Color.foldGreen : .white).frame(height: 2)
                }
            }
            HStack(spacing: 12) {
                Image(systemName: "indianrupeesign").font(.title2).foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white, lineWidth: 1))
                VStack(spacing: 4) {
                    TextField("0.00", text: $amountText)
                        .font(.system(size: 34, weight: .semibold)).keyboardType(.decimalPad)
                        .focused($focus, equals: .amount)
                    Rectangle().fill(focus == .amount ? Color.foldGreen : .white).frame(height: 2)
                }
            }
            HStack(spacing: 10) {
                Text("Paid with")
                Menu {
                    ForEach(accounts, id: \.self) { a in Button(a) { paidWith = a } }
                } label: {
                    Text(paidWith).foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 6)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white, lineWidth: 1))
                }
                Text("as").foregroundStyle(Color.foldMuted)
                Text(category.title).foregroundStyle(category.tint).fontWeight(.semibold)
            }
            if scanning { ProgressView("Reading receipt…") }
            if let expense {
                Button("Delete expense", role: .destructive) { store.delete(expense); dismiss() }
            }
        }
        .padding(.horizontal, 40)
    }

    private var bottomBar: some View {
        HStack {
            Image(systemName: "calendar").font(.title2).foregroundStyle(Color.foldGreen)
            DatePicker("", selection: $date, displayedComponents: .date).labelsHidden()
            Spacer()
            Image(systemName: "folder.fill").foregroundStyle(.orange)
            Text(store.bucketName(bucketID)).lineLimit(1)
            Spacer()
            Button { showPicker = true } label: {
                Image(systemName: "camera").font(.title3).foregroundStyle(Color.foldGreen)
                    .frame(width: 48, height: 44).overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.foldGreen))
            }
            Button { showNote = true } label: {
                Image(systemName: note.isEmpty ? "square.and.pencil" : "note.text").font(.title3).foregroundStyle(Color.foldGreen)
                    .frame(width: 48, height: 44).overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.foldGreen))
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 12).padding(.bottom, 6)
    }

    private func autoFill(from text: String) {
        guard expense == nil else { return }
        let learned = store.suggestion(for: text)
        if !categoryLocked { category = learned?.category ?? Category.detect(text) }
        if !bucketLocked {
            if let id = learned?.bucketID { bucketID = id }
            else if let match = store.bucketMatching(text) { bucketID = match.id }
        }
    }

    private func scan(_ item: PhotosPickerItem) async {
        scanning = true
        defer { scanning = false; photo = nil }
        guard let data = try? await item.loadTransferable(type: Data.self) else { return }
        let parsed = ReceiptScanner.parse(await ReceiptScanner.lines(from: data))
        if let t = parsed.title, title.isEmpty { title = t }
        if let a = parsed.amount { amountText = "\(a)" }
    }

    private func load() {
        if let expense {
            title = expense.title; amountText = "\(expense.amount)"; date = expense.date
            bucketID = expense.bucketID; paidWith = expense.paidWith; note = expense.note
            category = expense.category; categoryLocked = true; bucketLocked = true
        } else if let id = defaultBucketID {
            bucketID = id; bucketLocked = true
        }
    }

    private func save() {
        guard let amount else { return }
        var item = expense ?? Expense(title: title, amount: amount)
        item.title = title.trimmingCharacters(in: .whitespaces)
        item.amount = amount; item.date = date; item.bucketID = bucketID
        item.paidWith = paidWith; item.note = note; item.category = category
        if expense == nil { store.add(item) } else { store.update(item) }
        dismiss()
    }
}
