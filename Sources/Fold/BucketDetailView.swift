import SwiftUI
import Charts

struct BucketDetailView: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let bucket: Bucket
    @State private var editing: Expense?
    @State private var showBreakdown = true
    @State private var showCharts = false
    @State private var showAllMonths = false
    @State private var confirmDelete = false
    @State private var editingBucket = false
    @State private var deleting: Expense?

    private var isNone: Bool { bucket.id == Bucket.noneID }

    private var live: Bucket { store.buckets.first { $0.id == bucket.id } ?? bucket }

    private var months: [(month: Date, items: [Expense])] {
        let grouped = Dictionary(grouping: store.expenses(in: bucket)) {
            Calendar.current.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
        }
        return grouped.keys.sorted(by: >).map { ($0, grouped[$0] ?? []) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                LazyVStack(alignment: .leading, spacing: 22) {
                    summary
                    chips
                    let shown = showAllMonths ? months : Array(months.prefix(2))
                    ForEach(shown, id: \.month) { group in
                        Text(group.month.formatted(.dateTime.month(.wide).year())).font(.headline)
                        ForEach(group.items) { expense in
                            Button { editing = expense } label: { ExpenseRow(expense: expense) }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Edit", systemImage: "pencil") { editing = expense }
                                    Button("Delete", systemImage: "trash", role: .destructive) { deleting = expense }
                                }
                        }
                    }
                    if months.count > 2 && !showAllMonths {
                        Button { showAllMonths = true } label: {
                            Text("Earlier months are hidden.\nTap to show \(months.count - 2) more")
                                .multilineTextAlignment(.center).font(.footnote)
                                .foregroundStyle(Color.foldMuted).frame(maxWidth: .infinity)
                        }
                    }
                    if months.isEmpty {
                        Text("No expenses yet. Tap Add expense.").foregroundStyle(Color.foldMuted)
                            .frame(maxWidth: .infinity).padding(.top, 30)
                    }
                    Color.clear.frame(height: 200)
                }
                .padding(.horizontal, 24).padding(.top, 24)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.foldBG)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !isNone { Menu {
                    Button("Edit bucket", systemImage: "pencil") { editingBucket = true }
                    Button("Delete bucket", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: { Image(systemName: "gearshape") } }
            }
        }
        .onAppear { store.activeBucketID = isNone ? nil : bucket.id }
        .onDisappear { store.activeBucketID = nil }
        .sheet(item: $editing) { ExpenseFormView(expense: $0, defaultBucketID: isNone ? nil : bucket.id, startWithScan: false) }
        .sheet(isPresented: $editingBucket) { BucketEditor(bucket: live) }
        .sheet(isPresented: $showCharts) { BucketChartsSheet(bucket: bucket) }
        .confirmationDialog("Delete this expense?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete expense", role: .destructive) { if let deleting { store.delete(deleting) }; deleting = nil }
        }
        .confirmationDialog("Delete \(bucket.name)", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete bucket, keep expenses") { store.deleteBucket(bucket); dismiss() }
            Button("Delete bucket and its expenses", role: .destructive) { store.deleteBucket(bucket, withExpenses: true); dismiss() }
        }
    }

    private var hero: some View {
        let palette = BucketPalette.forName(live.name)
        return ZStack(alignment: .bottomLeading) {
            palette.gradient
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.08))
                    .frame(width: geo.size.width * 0.5, height: 70).rotationEffect(.degrees(-8))
                    .offset(x: geo.size.width * 0.35, y: 70)
                RoundedRectangle(cornerRadius: 14).fill(.black.opacity(0.10))
                    .frame(width: geo.size.width * 0.6, height: 50).rotationEffect(.degrees(6))
                    .offset(x: geo.size.width * 0.05, y: 140)
            }
            VStack(alignment: .leading, spacing: 12) {
                Text(live.name).font(.system(size: 42, weight: .bold)).foregroundStyle(.white)
                Label("\(store.expenses(in: bucket).count) expenses", systemImage: live.symbol)
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.black.opacity(0.35), in: Capsule())
            }
            .padding(24).padding(.bottom, 8)
        }
        .frame(height: 330)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation { showBreakdown.toggle() } } label: {
                HStack {
                    (Text("You spent ") + Text(store.total(for: bucket).inr).foregroundColor(.foldOrange).bold() + Text(" overall"))
                        .font(.title3)
                    Spacer()
                    Image(systemName: showBreakdown ? "chevron.up" : "chevron.down").foregroundStyle(Color.foldMuted)
                }
            }
            .buttonStyle(.plain)
            if showBreakdown {
                ForEach(store.totalsByAccount(in: bucket), id: \.account) { item in
                    Text("with \(item.account) ").foregroundStyle(Color.foldMuted)
                        + Text(item.total.inr).foregroundColor(.foldOrange)
                }
                .padding(.leading, 14)
                .overlay(alignment: .leading) { Rectangle().fill(Color.foldBar).frame(width: 2) }
            }
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                Chip(text: "This month \(monthTotal.inr)", filled: true)
                Button { showCharts = true } label: { Chip(text: "Charts", symbol: "chart.pie.fill") }
                Button { withAnimation { showAllMonths.toggle() } } label: {
                    Chip(text: showAllMonths ? "Recent only" : "All months", symbol: "calendar")
                }
            }
        }
    }

    private var monthTotal: Decimal {
        let now = Calendar.current.dateInterval(of: .month, for: .now)
        return store.expenses(in: bucket).filter { now?.contains($0.date) ?? false }.reduce(0) { $0 + $1.amount }
    }
}

struct ExpenseRow: View {
    @Environment(FoldStore.self) private var store
    let expense: Expense

    var body: some View {
        HStack(spacing: 14) {
            VStack {
                Text(expense.date.formatted(.dateTime.month(.abbreviated))).font(.subheadline)
                Text(expense.date.formatted(.dateTime.day())).font(.title3)
            }
            .foregroundStyle(Color.foldMuted).frame(width: 44)
            let cat = store.category(expense.category)
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(Color.foldCard)
                Image(systemName: cat.symbol).font(.title3).foregroundStyle(cat.tint)
            }
            .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title).font(.title3).lineLimit(2)
                Text(([ "Paid with \(expense.paidWith)" ] + (expense.place.map { [$0.city].filter { !$0.isEmpty } } ?? [])).joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(Color.foldMuted)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing) {
                Text("you spent").font(.caption).foregroundStyle(Color.foldOrange)
                Text(expense.amount.inr).font(.title3.weight(.semibold)).foregroundStyle(Color.foldOrange)
            }
        }
    }
}

struct BucketChartsSheet: View {
    @Environment(FoldStore.self) private var store
    let bucket: Bucket

    var body: some View {
        let items = store.totalsByCategory(in: bucket)
        VStack(alignment: .leading, spacing: 16) {
            Text("\(bucket.name) by category").font(.title3.bold())
            Chart(items, id: \.category.id) { item in
                SectorMark(angle: .value("Spent", NSDecimalNumber(decimal: item.total).doubleValue), innerRadius: .ratio(0.55))
                    .foregroundStyle(item.category.tint)
            }
            .frame(height: 240)
            ForEach(items, id: \.category.id) { item in
                HStack {
                    Image(systemName: item.category.symbol).foregroundStyle(item.category.tint).frame(width: 28)
                    Text(item.category.title)
                    Spacer()
                    Text(item.total.inr).foregroundStyle(Color.foldOrange)
                }
            }
            Spacer()
        }
        .padding(24).background(Color.foldBG).presentationDetents([.medium, .large])
    }
}
