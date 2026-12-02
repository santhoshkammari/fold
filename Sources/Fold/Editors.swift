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

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
