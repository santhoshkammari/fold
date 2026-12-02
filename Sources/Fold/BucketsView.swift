import SwiftUI

struct BucketTile: View {
    let bucket: Bucket?
    var size: CGFloat = 56

    var body: some View {
        let palette = BucketPalette.forName(bucket?.name ?? "none")
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22).fill(palette.gradient)
            Image(systemName: bucket?.symbol ?? "tray.fill")
                .font(.system(size: size * 0.45, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct BucketsView: View {
    let onAdd: (Bool) -> Void
    @Environment(FoldStore.self) private var store
    @State private var showingNew = false
    @State private var searching = false
    @State private var query = ""
    @State private var showEmpty = false

    private var visible: [Bucket] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return store.buckets.filter { q.isEmpty || $0.name.lowercased().contains(q) }
    }
    private var active: [Bucket] { visible.filter { !store.expenses(in: $0).isEmpty } }
    private var empty: [Bucket] { visible.filter { store.expenses(in: $0).isEmpty } }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    HStack {
                        CircleIconButton(symbol: "magnifyingglass") { searching.toggle() }
                        Spacer()
                        Button { showingNew = true } label: {
                            Text("Create bucket").fontWeight(.semibold)
                                .padding(.horizontal, 22).padding(.vertical, 15)
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                    }
                    if searching {
                        TextField("Search buckets", text: $query)
                            .padding(12).background(Color.foldCard, in: RoundedRectangle(cornerRadius: 12))
                    }
                    (Text("Overall, you spent ") + Text(store.grandTotal.inr).foregroundColor(.foldOrange).bold())
                        .font(.title2)
                    ForEach(active) { bucket in row(bucket) }
                    if !store.expenses(in: nil).isEmpty { row(nil) }
                    if !empty.isEmpty {
                        if showEmpty { ForEach(empty) { row($0) } }
                        Button { showEmpty.toggle() } label: {
                            Text(showEmpty ? "Hide empty buckets" : "Show \(empty.count) empty buckets")
                                .fontWeight(.semibold).foregroundStyle(Color.foldGreen)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .overlay(Capsule().stroke(Color.foldGreen, lineWidth: 1))
                        }
                    }
                    if store.buckets.isEmpty && store.expenses.isEmpty {
                        Text("Create a bucket, then add your first expense.")
                            .foregroundStyle(Color.foldMuted).frame(maxWidth: .infinity)
                    }
                    Color.clear.frame(height: 190)
                }
                .padding(.horizontal, 24).padding(.top, 8)
            }
            .background(Color.foldBG)
            .overlay(alignment: .bottomTrailing) { AddButtons(onAdd: onAdd).padding(.trailing, 20).padding(.bottom, 12) }
            .navigationDestination(for: Bucket.self) { BucketDetailView(bucket: $0) }
            .sheet(isPresented: $showingNew) { NewBucketView() }
        }
    }

    @ViewBuilder
    private func row(_ bucket: Bucket?) -> some View {
        let top = store.totalsByCategory(in: bucket).prefix(2)
        let content = HStack(alignment: .top, spacing: 18) {
            BucketTile(bucket: bucket)
            VStack(alignment: .leading, spacing: 8) {
                Text(bucket?.name ?? "No bucket").font(.title3)
                ForEach(Array(top), id: \.category) { item in
                    Text("\(item.category.title) \(item.total.inr)")
                        .font(.subheadline).foregroundStyle(Color.foldMuted)
                }
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text("you spent").font(.caption).foregroundStyle(Color.foldOrange)
                Text(store.total(for: bucket).inr).font(.title3.weight(.semibold)).foregroundStyle(Color.foldOrange)
            }
        }
        if let bucket {
            NavigationLink(value: bucket) { content }.buttonStyle(.plain)
        } else {
            content
        }
    }
}

struct NewBucketView: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var symbol = "folder.fill"
    @State private var chosen = false

    private let symbols = ["folder.fill", "house.fill", "airplane", "cart.fill", "fork.knife", "figure.badminton",
                           "car.fill", "creditcard.fill", "heart.fill", "tv.fill", "gift.fill", "graduationcap.fill",
                           "fuelpump.fill", "cross.case.fill", "bag.fill", "bolt.fill", "pawprint.fill", "music.note"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                BucketTile(bucket: Bucket(name: name, symbol: symbol), size: 88)
                TextField("Bucket name", text: $name)
                    .font(.title2).multilineTextAlignment(.center)
                    .onChange(of: name) { _, new in
                        if !chosen, Category.detect(new) != .other { symbol = Category.detect(new).symbol }
                    }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                    ForEach(symbols, id: \.self) { s in
                        Button { symbol = s; chosen = true } label: {
                            Image(systemName: s).font(.title3).frame(width: 46, height: 46)
                                .background(symbol == s ? Color.foldGreen : Color.foldCard, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                    }
                }
                Spacer()
            }
            .padding(24)
            .background(Color.foldBG)
            .navigationTitle("New bucket").navigationBarTitleDisplayMode(.inline)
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
