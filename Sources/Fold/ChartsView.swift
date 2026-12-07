import SwiftUI
import Charts

enum ChartPeriod: String, CaseIterable, Identifiable {
    case month, threeMonths, sixMonths, year, all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .month: "1M"
        case .threeMonths: "3M"
        case .sixMonths: "6M"
        case .year: "1Y"
        case .all: "All"
        }
    }

    var caption: String {
        switch self {
        case .month: "this month"
        case .threeMonths: "last 3 months"
        case .sixMonths: "last 6 months"
        case .year: "last 12 months"
        case .all: "all time"
        }
    }

    var months: Int? {
        switch self {
        case .month: 1
        case .threeMonths: 3
        case .sixMonths: 6
        case .year: 12
        case .all: nil
        }
    }

    func start(now: Date = .now, calendar: Calendar = .current) -> Date? {
        guard let months else { return nil }
        let monthStart = calendar.dateInterval(of: .month, for: now)?.start ?? now
        return calendar.date(byAdding: .month, value: -(months - 1), to: monthStart)
    }
}

struct ChartsView: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("chartsPeriod") private var periodRaw = ChartPeriod.all.rawValue
    @State private var bucketID: UUID?

    private var chartAnimation: Animation { reduceMotion ? .easeInOut(duration: 0.2) : .snappy }

    private struct CategorySlice: Identifiable {
        let category: Category
        let total: Decimal
        let share: Double
        var id: String { category.id }
    }

    private struct MonthBar: Identifiable {
        let month: Date
        let total: Double
        var id: Date { month }
    }

    private struct AccountSlice: Identifiable {
        let account: String
        let total: Double
        var id: String { account }
    }

    private struct BucketSlice: Identifiable {
        let bucket: Bucket
        let total: Double
        var id: UUID { bucket.id }
    }

    private struct PlaceSlice: Identifiable {
        let name: String
        let total: Decimal
        let count: Int
        var id: String { name }
    }

    private var period: ChartPeriod { ChartPeriod(rawValue: periodRaw) ?? .all }

    private var selectedBucket: Bucket? {
        bucketID.flatMap { id in store.buckets.first { $0.id == id } }
    }

    private var baseExpenses: [Expense] {
        if let selectedBucket { return store.expenses(in: selectedBucket) }
        return store.expenses
    }

    private var expenses: [Expense] {
        guard let start = period.start() else { return baseExpenses }
        return baseExpenses.filter { $0.date >= start }
    }

    private var previousExpenses: [Expense] {
        guard let months = period.months, let start = period.start(),
              let previousStart = Calendar.current.date(byAdding: .month, value: -months, to: start) else { return [] }
        return baseExpenses.filter { $0.date >= previousStart && $0.date < start }
    }

    private var grandTotal: Decimal {
        expenses.reduce(0) { $0 + $1.amount }
    }

    private var categorySlices: [CategorySlice] {
        let total = grandTotal
        return store.totalsByCategory(of: expenses).map { item in
            CategorySlice(category: item.category, total: item.total,
                          share: total > 0 ? (item.total / total).doubleValue : 0)
        }
    }

    private var monthBars: [MonthBar] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: expenses) {
            calendar.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
        }
        let totals = grouped.mapValues { $0.reduce(0) { $0 + $1.amount.doubleValue } }
        let first = period.start()
            ?? expenses.map { calendar.dateInterval(of: .month, for: $0.date)?.start ?? $0.date }.min()
        guard let first else { return [] }
        let currentMonth = calendar.dateInterval(of: .month, for: .now)?.start ?? .now
        // Include future-dated expenses the user may have recorded.
        let last = max(currentMonth, totals.keys.max() ?? currentMonth)
        var bars: [MonthBar] = []
        var cursor = first
        while cursor <= last {
            bars.append(MonthBar(month: cursor, total: totals[cursor] ?? 0))
            guard let next = calendar.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = next
        }
        return bars
    }

    private var monthlyAverage: Double {
        guard !monthBars.isEmpty else { return 0 }
        return grandTotal.doubleValue / Double(monthBars.count)
    }

    private var bucketSlices: [BucketSlice] {
        Dictionary(grouping: expenses, by: \.bucketID).compactMap { id, list in
            guard let id, let bucket = store.buckets.first(where: { $0.id == id }) else { return nil }
            return BucketSlice(bucket: bucket, total: list.reduce(0) { $0 + $1.amount.doubleValue })
        }
        .sorted { $0.total > $1.total }
    }

    private var accountSlices: [AccountSlice] {
        Dictionary(grouping: expenses, by: \.paidWith)
            .map { AccountSlice(account: $0.key, total: $0.value.reduce(0) { $0 + $1.amount.doubleValue }) }
            .sorted { $0.total > $1.total }
    }

    private var placeSlices: [PlaceSlice] {
        let located = expenses.compactMap { expense -> (String, Decimal)? in
            guard let place = expense.place else { return nil }
            let name = place.displayName.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else { return nil }
            return (name, expense.amount)
        }
        return Dictionary(grouping: located, by: { $0.0 })
            .map { PlaceSlice(name: $0.key, total: $0.value.reduce(0) { $0 + $1.1 }, count: $0.value.count) }
            .sorted { $0.total > $1.total }
    }

    private var change: (text: String, up: Bool)? {
        guard period.months != nil else { return nil }
        let previous = previousExpenses.reduce(0) { $0 + $1.amount }
        guard previous > 0 else { return nil }
        let percent = (grandTotal - previous).doubleValue / previous.doubleValue * 100
        if abs(percent) < 1 { return ("About the same as before", false) }
        let when = period == .month ? "last month" : "the previous \(period.months ?? 0) months"
        return ("\(String(format: "%.0f", abs(percent)))% \(percent > 0 ? "more" : "less") than \(when)", percent > 0)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    periodChips
                    if expenses.isEmpty {
                        emptyState
                    } else {
                        summary
                        if selectedBucket == nil, !bucketSlices.isEmpty { bucketSection }
                        categorySection
                        monthlySection
                        if !accountSlices.isEmpty { accountSection }
                        if !placeSlices.isEmpty { placesSection }
                    }
                    Color.clear.frame(height: 100)
                }
                .padding(20)
            }
            .background(Color.foldBG)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            Text("Charts").font(.largeTitle.bold())
            Spacer()
            Menu {
                Button { bucketID = nil; Haptics.select() } label: {
                    Label("All buckets", systemImage: "square.stack.3d.up.fill")
                }
                ForEach(store.buckets) { bucket in
                    Button { bucketID = bucket.id; Haptics.select() } label: {
                        Label(bucket.name, systemImage: bucket.symbol)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: selectedBucket?.symbol ?? "square.stack.3d.up.fill")
                    Text(selectedBucket?.name ?? "All buckets").lineLimit(1)
                    Image(systemName: "chevron.down").font(.caption2)
                }
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14).padding(.vertical, 9)
                .glassEffect(.regular.interactive(), in: .capsule)
            }
        }
    }

    private var periodChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(ChartPeriod.allCases) { option in
                    Button {
                        withAnimation(.snappy) { periodRaw = option.rawValue }
                        Haptics.select()
                    } label: {
                        Chip(text: option.title, filled: option == period)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(grandTotal.inr)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color.foldOrange)
                    .contentTransition(.numericText(value: grandTotal.doubleValue))
                Text(period.caption).font(.subheadline).foregroundStyle(Color.foldMuted)
                Spacer(minLength: 0)
            }
            HStack(spacing: 0) {
                metric("Average / month", monthlyAverage.inr)
                divider
                metric("Top category", categorySlices.first?.category.title ?? "—")
                divider
                metric("Expenses", "\(expenses.count)")
            }
            if let change {
                HStack(spacing: 6) {
                    Image(systemName: change.up ? "arrow.up.right" : "arrow.down.right")
                    Text(change.text)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(change.up ? Color.foldOrange : Color.foldGreen)
            }
        }
        .padding(16)
        .background(Color.foldCard, in: RoundedRectangle(cornerRadius: 18))
    }

    private var divider: some View {
        Divider().frame(height: 34).padding(.horizontal, 10)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(Color.foldMuted).lineLimit(1)
            Text(value).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("By category").font(.headline)
            ZStack {
                Chart(categorySlices) { slice in
                    SectorMark(angle: .value("Spent", slice.total.doubleValue), innerRadius: .ratio(0.58), angularInset: 2)
                        .cornerRadius(4)
                        .foregroundStyle(slice.category.tint)
                }
                .chartLegend(.hidden)
                .frame(height: 230)
                .animation(chartAnimation, value: expenses.count)
                VStack(spacing: 2) {
                    Text("Spent").font(.caption).foregroundStyle(Color.foldMuted)
                    Text(grandTotal.inr)
                        .font(.headline)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(width: 130)
                    Text("\(categorySlices.count) \(categorySlices.count == 1 ? "category" : "categories")")
                        .font(.caption2).foregroundStyle(Color.foldMuted)
                }
            }
            ForEach(categorySlices) { slice in
                HStack(spacing: 12) {
                    Image(systemName: slice.category.symbol)
                        .foregroundStyle(slice.category.tint)
                        .frame(width: 26)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Text(slice.category.title).font(.subheadline)
                            Spacer(minLength: 4)
                            Text(slice.total.inr).font(.subheadline.weight(.semibold)).foregroundStyle(Color.foldOrange)
                            Text(slice.share, format: .percent.precision(.fractionLength(0)))
                                .font(.caption).foregroundStyle(Color.foldMuted)
                                .frame(width: 38, alignment: .trailing)
                        }
                        ProgressView(value: min(max(slice.share, 0), 1))
                            .tint(slice.category.tint)
                    }
                }
            }
        }
    }

    private var monthlySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("By month").font(.headline)
                Spacer()
                Text("avg \(monthlyAverage.inr)")
                    .font(.caption).foregroundStyle(Color.foldMuted)
            }
            Chart {
                ForEach(monthBars) { bar in
                    BarMark(x: .value("Month", bar.month, unit: .month), y: .value("Spent", bar.total))
                        .foregroundStyle(Color.foldGreen.gradient)
                        .cornerRadius(5)
                }
                if monthlyAverage > 0 {
                    RuleMark(y: .value("Average", monthlyAverage))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .foregroundStyle(Color.foldOrange.opacity(0.85))
                        .annotation(position: .top, alignment: .trailing, spacing: 2) {
                            Text("avg").font(.caption2).foregroundStyle(Color.foldOrange)
                        }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine().foregroundStyle(Color.foldMuted.opacity(0.15))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(amount.inrCompact).font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 6)) { value in
                    AxisGridLine().foregroundStyle(.clear)
                    AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true)
                        .font(.caption2)
                }
            }
            .frame(height: 210)
            .animation(chartAnimation, value: expenses.count)
        }
    }

    private var bucketSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("By bucket").font(.headline)
            Chart(bucketSlices) { slice in
                BarMark(x: .value("Spent", slice.total), y: .value("Bucket", slice.bucket.name))
                    .foregroundStyle(BucketPalette.forName(slice.bucket.name).gradient)
                    .cornerRadius(5)
                    .annotation(position: .trailing, spacing: 6) {
                        Text(slice.total.inr).font(.caption2).foregroundStyle(Color.foldMuted)
                    }
            }
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks { _ in
                    AxisValueLabel().font(.caption)
                }
            }
            .frame(height: max(CGFloat(bucketSlices.count) * 42, 80))
            .animation(chartAnimation, value: expenses.count)
        }
    }

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("By paid-with").font(.headline)
            Chart(accountSlices) { slice in
                BarMark(x: .value("Spent", slice.total), y: .value("Account", slice.account))
                    .foregroundStyle(Color.foldOrange.gradient)
                    .cornerRadius(5)
                    .annotation(position: .trailing, spacing: 6) {
                        Text(slice.total.inr).font(.caption2).foregroundStyle(Color.foldMuted)
                    }
            }
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel().font(.caption)
                }
            }
            .frame(height: max(CGFloat(accountSlices.count) * 42, 80))
            .animation(chartAnimation, value: expenses.count)
        }
    }

    private var placesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where you spent").font(.headline)
            ForEach(Array(placeSlices.prefix(5))) { place in
                HStack(spacing: 12) {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundStyle(Color.foldGreen)
                        .frame(width: 26)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(place.name).lineLimit(1)
                        Text("\(place.count) \(place.count == 1 ? "expense" : "expenses")")
                            .font(.caption).foregroundStyle(Color.foldMuted)
                    }
                    Spacer()
                    Text(place.total.inr)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.foldOrange)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.pie").font(.system(size: 44)).foregroundStyle(Color.foldMuted)
            Text("No expenses in this view").font(.headline)
            Text(selectedBucket == nil ? "Try a wider period." : "Try a wider period or all buckets.")
                .font(.subheadline).foregroundStyle(Color.foldMuted)
        }
        .frame(maxWidth: .infinity).padding(.top, 60)
    }
}
