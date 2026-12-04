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
    @State private var editingBucket: Bucket?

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
                        CircleIconButton(symbol: "magnifyingglass") {
                            withAnimation(.snappy) { searching.toggle() }
                            Haptics.select()
                        }
                        Spacer()
                        Button { showingNew = true } label: {
                            Text("Create bucket").fontWeight(.semibold)
                                .padding(.horizontal, 22).padding(.vertical, 15)
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                    }
                    if searching {
                        TextField("Search buckets", text: $query)
                            .padding(12).background(Color.foldCard, in: RoundedRectangle(cornerRadius: 12))
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    HStack(spacing: 5) {
                        Text("Overall, you spent")
                        Text(store.grandTotal.inr).foregroundColor(.foldOrange).bold()
                            .contentTransition(.numericText(value: store.grandTotal.doubleValue))
                    }
                    .font(.title2)
                    ForEach(active) { bucket in row(bucket) }
                    if !empty.isEmpty {
                        if showEmpty {
                            ForEach(empty) { row($0) }
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                        Button {
                            withAnimation(.snappy) { showEmpty.toggle() }
                            Haptics.select()
                        } label: {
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
            .sheet(isPresented: $showingNew) { BucketEditor(bucket: nil) }
            .sheet(item: $editingBucket) { BucketEditor(bucket: $0) }
        }
    }

    @ViewBuilder
    private func row(_ bucket: Bucket?) -> some View {
        let top = store.totalsByCategory(in: bucket).prefix(2)
        let content = HStack(alignment: .top, spacing: 18) {
            BucketTile(bucket: bucket)
            VStack(alignment: .leading, spacing: 8) {
                Text(bucket?.name ?? "No bucket").font(.title3)
                ForEach(Array(top), id: \.category.id) { item in
                    Text("\(item.category.title) \(item.total.inr)")
                        .font(.subheadline).foregroundStyle(Color.foldMuted)
                }
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text("you spent").font(.caption).foregroundStyle(Color.foldOrange)
                Text(store.total(for: bucket).inr).font(.title3.weight(.semibold)).foregroundStyle(Color.foldOrange)
                    .contentTransition(.numericText(value: store.total(for: bucket).doubleValue))
            }
        }
        if let bucket {
            NavigationLink(value: bucket) { content.contentShape(.rect) }
                .buttonStyle(PressableRowStyle())
                .simultaneousGesture(TapGesture().onEnded { Haptics.tap() })
                .contextMenu {
                    Button("Edit", systemImage: "pencil") { editingBucket = bucket }
                    Menu("Delete", systemImage: "trash") {
                        Button("Delete bucket, move expenses to \(store.buckets.first { $0.id != bucket.id }?.name ?? "General")") { store.deleteBucket(bucket) }
                        Button("Delete bucket and its expenses", role: .destructive) { store.deleteBucket(bucket, withExpenses: true) }
                    }
                }
        }
    }
}

