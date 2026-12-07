import SwiftUI
import UIKit

struct SymbolPicker: View {
    @Binding var symbol: String
    var tint: Color = .foldGreen
    @State private var custom = ""

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
            ForEach(SymbolCatalog.all, id: \.self) { s in
                Button { symbol = s } label: {
                    Image(systemName: s).font(.title3).frame(width: 46, height: 46)
                        .foregroundStyle(symbol == s ? .white : .primary)
                        .background(symbol == s ? tint : Color.foldBar, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        HStack {
            TextField("Any SF Symbol name", text: $custom)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .onSubmit(applyCustom)
            if UIImage(systemName: custom) != nil, !custom.isEmpty {
                Button("Use", action: applyCustom)
                Image(systemName: custom)
            }
        }
    }

    private func applyCustom() {
        if UIImage(systemName: custom) != nil { symbol = custom }
    }
}

struct BucketEditor: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let bucket: Bucket?
    @State private var name = ""
    @State private var symbol = "folder.fill"
    @State private var chosen = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack { Spacer(); BucketTile(bucket: Bucket(name: name, symbol: symbol), size: 88); Spacer() }
                        .listRowBackground(Color.clear)
                    TextField("Bucket name", text: $name)
                        .onChange(of: name) { _, new in
                            guard bucket == nil, !chosen else { return }
                            let id = store.detectCategory(new)
                            if id != "other" { symbol = store.category(id).symbol }
                        }
                }
                Section("Icon") { SymbolPicker(symbol: $symbol).onChange(of: symbol) { chosen = true } }
            }
            .navigationTitle(bucket == nil ? "New bucket" : "Edit bucket").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { if let bucket { name = bucket.name; symbol = bucket.symbol; chosen = true } }
        }
    }

    private func save() {
        if var bucket {
            bucket.name = name.trimmingCharacters(in: .whitespaces); bucket.symbol = symbol
            store.updateBucket(bucket)
        } else {
            store.addBucket(name: name, symbol: symbol)
        }
        dismiss()
    }
}

struct CategoryEditor: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let category: Category?
    @State private var title = ""
    @State private var symbol = "doc.plaintext"
    @State private var color = "gray"
    @State private var keywords = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack { Spacer()
                        Image(systemName: symbol).font(.system(size: 40)).foregroundStyle(Category.color(named: color))
                            .frame(width: 88, height: 88).background(Color.foldBar, in: RoundedRectangle(cornerRadius: 20))
                        Spacer() }
                        .listRowBackground(Color.clear)
                    TextField("Category name", text: $title)
                }
                Section("Icon") { SymbolPicker(symbol: $symbol, tint: Category.color(named: color)) }
                Section("Colour") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Category.colorNames, id: \.self) { name in
                                Button { color = name } label: {
                                    Circle().fill(Category.color(named: name)).frame(width: 38, height: 38)
                                        .overlay { if color == name { Image(systemName: "checkmark").foregroundStyle(.white) } }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                Section {
                    TextField("e.g. lunch, swiggy, dinner", text: $keywords, axis: .vertical)
                } header: { Text("Auto-detect words") } footer: { Text("Comma separated. When a description contains one of these, this category is picked.") }
            }
            .navigationTitle(category == nil ? "New category" : "Edit category").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let category { title = category.title; symbol = category.symbol; color = category.color; keywords = category.keywords.joined(separator: ", ") }
            }
        }
    }

    private func save() {
        let words = keywords.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty }
        store.saveCategory(Category(id: category?.id ?? UUID().uuidString, title: title.trimmingCharacters(in: .whitespaces),
                                    symbol: symbol, color: color, keywords: words))
        dismiss()
    }
}

struct PlaceEditor: View {
    @Environment(\.dismiss) private var dismiss
    let initial: Place?
    let onSave: (Place) -> Void
    var onRemove: (() -> Void)? = nil

    @State private var name: String
    @State private var address: String
    @State private var city: String
    @State private var state: String
    @State private var pinCode: String
    @State private var country: String
    @State private var latitude: Double
    @State private var longitude: Double
    @State private var locating = false
    @State private var errorMessage: String?

    init(initial: Place?, onSave: @escaping (Place) -> Void, onRemove: (() -> Void)? = nil) {
        self.initial = initial
        self.onSave = onSave
        self.onRemove = onRemove
        _name = State(initialValue: initial?.name ?? "")
        _address = State(initialValue: initial?.address ?? "")
        _city = State(initialValue: initial?.city ?? "")
        _state = State(initialValue: initial?.state ?? "")
        _pinCode = State(initialValue: initial?.pinCode ?? "")
        _country = State(initialValue: initial?.country ?? "")
        _latitude = State(initialValue: initial?.latitude ?? 0)
        _longitude = State(initialValue: initial?.longitude ?? 0)
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            || !address.trimmingCharacters(in: .whitespaces).isEmpty
            || !city.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button(action: locate) {
                        HStack(spacing: 12) {
                            Image(systemName: locating ? "location.circle.fill" : "location.fill")
                                .foregroundStyle(Color.foldGreen)
                            Text(locating ? "Finding your location…" : (initial == nil ? "Use current location" : "Refresh from current location"))
                            Spacer()
                            if locating { ProgressView() }
                        }
                    }
                    .disabled(locating)
                } footer: {
                    Text("Or type the details yourself. The address is attached to this expense only.")
                }

                Section("Place") {
                    TextField("Name, e.g. Blinkit or Home", text: $name)
                    TextField("Address", text: $address, axis: .vertical)
                        .lineLimit(1...3)
                    TextField("City", text: $city)
                    TextField("State", text: $state)
                    TextField("PIN code", text: $pinCode)
                        .keyboardType(.numberPad)
                    TextField("Country", text: $country)
                }

                if initial != nil, let onRemove {
                    Section {
                        Button("Remove location", role: .destructive) {
                            onRemove()
                            Haptics.impact()
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(initial == nil ? "Add location" : "Edit location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(!canSave)
                }
            }
            .alert("Location", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK") {}
            } message: { Text(errorMessage ?? "") }
        }
    }

    private func locate() {
        guard !locating else { return }
        locating = true
        Task {
            defer { locating = false }
            do {
                let found = try await LocationFetcher.current()
                withAnimation(.snappy) {
                    name = found.name ?? name
                    address = found.address
                    city = found.city
                    state = found.state
                    pinCode = found.pinCode
                    country = found.country
                    latitude = found.latitude
                    longitude = found.longitude
                }
            } catch {
                Haptics.warning()
                errorMessage = error.localizedDescription
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let place = Place(
            latitude: latitude,
            longitude: longitude,
            name: trimmedName.isEmpty ? nil : trimmedName,
            address: address.trimmingCharacters(in: .whitespacesAndNewlines),
            city: city.trimmingCharacters(in: .whitespacesAndNewlines),
            state: state.trimmingCharacters(in: .whitespacesAndNewlines),
            pinCode: pinCode.trimmingCharacters(in: .whitespacesAndNewlines),
            country: country.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        onSave(place)
        Haptics.success()
        dismiss()
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
