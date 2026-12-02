import SwiftUI

struct BucketsView: View {
    @Environment(FoldStore.self) private var store
    @State private var showingNew = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Total spent \(store.grandTotal.inr)")
                        .font(.title3.bold())
                }
                Section("Buckets") {
                    ForEach(store.buckets) { bucket in
                        NavigationLink(value: bucket) {
                            HStack {
                                Image(systemName: bucket.symbol).frame(width: 32)
                                Text(bucket.name)
                                Spacer()
                                Text(store.total(for: bucket).inr).foregroundStyle(.orange)
                            }
                        }
                    }
                    .onDelete { offsets in
                        offsets.map { store.buckets[$0] }.forEach(store.deleteBucket)
                    }
                    if !store.expenses(in: nil).isEmpty {
                        HStack {
                            Image(systemName: "tray").frame(width: 32)
                            Text("No bucket")
                            Spacer()
                            Text(store.total(for: nil).inr).foregroundStyle(.orange)
                        }
                    }
                }
            }
            .navigationTitle("Buckets")
            .navigationDestination(for: Bucket.self) { BucketDetailView(bucket: $0) }
            .toolbar {
                Button("New bucket", systemImage: "plus") { showingNew = true }
            }
            .sheet(isPresented: $showingNew) { NewBucketView() }
        }
    }
}

extension Bucket: Hashable {
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct NewBucketView: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var symbol = "folder.fill"
    private let symbols = ["folder.fill", "house.fill", "airplane", "cart.fill", "fork.knife",
                           "figure.badminton", "car.fill", "creditcard.fill", "heart.fill", "tv.fill"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                Picker("Icon", selection: $symbol) {
                    ForEach(symbols, id: \.self) { Image(systemName: $0).tag($0) }
                }
                .pickerStyle(.palette)
            }
            .navigationTitle("New bucket")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.addBucket(name: name, symbol: symbol); dismiss() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
