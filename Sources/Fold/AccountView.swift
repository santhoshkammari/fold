import SwiftUI
import UniformTypeIdentifiers

struct ShareItem: Identifiable { let id = UUID(); let url: URL }

struct AccountView: View {
    @Environment(FoldStore.self) private var store
    @AppStorage("appearance") private var appearance = Appearance.system.rawValue
    @State private var shareItem: ShareItem?
    @State private var showImporter = false
    @State private var pending: FoldData?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: appearance) { _, _ in Haptics.select() }
                }
                Section("Customise") {
                    NavigationLink { BucketsManager() } label: { Label("Buckets", systemImage: "folder.fill") }
                    NavigationLink { CategoriesManager() } label: { Label("Categories", systemImage: "square.grid.2x2.fill") }
                    NavigationLink { AccountsManager() } label: { Label("Paid with", systemImage: "creditcard.fill") }
                }
                Section {
                    Button { export() } label: { Label("Export data (JSON)", systemImage: "square.and.arrow.up") }
                    Button { showImporter = true } label: { Label("Import data (JSON)", systemImage: "square.and.arrow.down") }
                } header: { Text("Backup") } footer: { Text("Export shares a dated .json file through the iOS share sheet. Import replaces everything in Fold with that file.") }
                Section("Totals") {
                    LabeledContent("Buckets", value: "\(store.buckets.count)")
                    LabeledContent("Expenses", value: "\(store.expenses.count)")
                    LabeledContent("Total spent", value: store.grandTotal.inr)
                }
            }
            .navigationTitle("Account")
            .sheet(item: $shareItem) { ShareSheet(url: $0.url).presentationDetents([.medium, .large]) }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    pending = try FoldStore.decodeImport(try Data(contentsOf: url))
                } catch {
                    Haptics.warning()
                    message = "Could not read that file: \(error.localizedDescription)"
                }
            }
            .alert("Replace all data?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
                Button("Import", role: .destructive) {
                    if let pending { store.replaceAll(with: pending); Haptics.success() }
                    pending = nil
                }
                Button("Cancel", role: .cancel) { pending = nil }
            } message: {
                Text("This file has \(pending?.expenses.count ?? 0) expenses and \(pending?.buckets.count ?? 0) buckets. Your current data will be overwritten.")
            }
            .alert("Fold", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK") {}
            } message: { Text(message ?? "") }
        }
    }

    private func export() {
        do {
            shareItem = ShareItem(url: try store.exportFile())
            Haptics.success()
        } catch {
            Haptics.warning()
            message = "Export failed: \(error.localizedDescription)"
        }
    }
}

struct BucketsManager: View {
    @Environment(FoldStore.self) private var store
    @State private var editing: Bucket?
    @State private var adding = false

    var body: some View {
        List {
            ForEach(store.buckets) { b in
                Button { editing = b } label: {
                    HStack(spacing: 14) { BucketTile(bucket: b, size: 40); Text(b.name); Spacer()
                        Text("\(store.expenses(in: b).count)").foregroundStyle(Color.foldMuted) }
                }
                .tint(.primary)
            }
            .onDelete { $0.map { store.buckets[$0] }.forEach { store.deleteBucket($0) } }
        }
        .navigationTitle("Buckets")
        .toolbar { Button("Add", systemImage: "plus") { adding = true } }
        .sheet(item: $editing) { BucketEditor(bucket: $0) }
        .sheet(isPresented: $adding) { BucketEditor(bucket: nil) }
        .overlay { if store.buckets.isEmpty { ContentUnavailableView("No buckets", systemImage: "folder") } }
    }
}

struct CategoriesManager: View {
    @Environment(FoldStore.self) private var store
    @State private var editing: Category?
    @State private var adding = false

    var body: some View {
        List {
            ForEach(store.categories) { c in
                Button { editing = c } label: {
                    HStack(spacing: 14) {
                        Image(systemName: c.symbol).foregroundStyle(c.tint).frame(width: 32)
                        Text(c.title)
                        Spacer()
                        Text("\(c.keywords.count) words").font(.caption).foregroundStyle(Color.foldMuted)
                    }
                }
                .tint(.primary)
                .deleteDisabled(c.id == Category.fallback.id)
            }
            .onDelete { $0.map { store.categories[$0] }.forEach(store.deleteCategory) }
            Button("Reset to defaults", role: .destructive) { store.resetCategories() }
        }
        .navigationTitle("Categories")
        .toolbar { Button("Add", systemImage: "plus") { adding = true } }
        .sheet(item: $editing) { CategoryEditor(category: $0) }
        .sheet(isPresented: $adding) { CategoryEditor(category: nil) }
    }
}

struct AccountsManager: View {
    @Environment(FoldStore.self) private var store
    @State private var renaming: String?
    @State private var text = ""
    @State private var adding = false

    var body: some View {
        List {
            ForEach(store.accounts, id: \.self) { a in
                Button { text = a; renaming = a } label: {
                    HStack { Image(systemName: "creditcard").frame(width: 32); Text(a); Spacer()
                        Image(systemName: "pencil").foregroundStyle(Color.foldMuted) }
                }
                .tint(.primary)
            }
            .onDelete { $0.map { store.accounts[$0] }.forEach(store.deleteAccount) }
        }
        .navigationTitle("Paid with")
        .toolbar { Button("Add", systemImage: "plus") { text = ""; adding = true } }
        .alert("New option", isPresented: $adding) {
            TextField("e.g. HDFC card", text: $text)
            Button("Add") { store.addAccount(text) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $text)
            Button("Save") { if let renaming { store.renameAccount(renaming, to: text) } }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Existing expenses with this option are renamed too.") }
    }
}
