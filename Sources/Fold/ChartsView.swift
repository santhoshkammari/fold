import SwiftUI
import Charts

struct ChartsView: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var chartAnimation: Animation { reduceMotion ? .easeInOut(duration: 0.2) : .snappy }

    private struct MonthTotal: Identifiable { let id = UUID(); let month: Date; let total: Double }

    private var categories: [(category: Category, total: Decimal)] { store.totalsByCategory(of: store.expenses) }

    private var months: [MonthTotal] {
        let grouped = Dictionary(grouping: store.expenses) {
            Calendar.current.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
        }
        return grouped.map { key, items in
            MonthTotal(month: key, total: items.reduce(0) { $0 + $1.amount.doubleValue })
        }.sorted { $0.month < $1.month }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Charts").font(.largeTitle.bold())
                    if store.expenses.isEmpty {
                        Text("Add an expense to see charts").foregroundStyle(Color.foldMuted)
                            .frame(maxWidth: .infinity).padding(.top, 60)
                    } else {
                        Text("By category").font(.headline)
                        Chart(categories, id: \.category.id) { item in
                            SectorMark(angle: .value("Spent", item.total.doubleValue), innerRadius: .ratio(0.55))
                                .foregroundStyle(item.category.tint)
                        }
                        .frame(height: 240)
                        .animation(chartAnimation, value: store.expenses.count)
                        ForEach(categories, id: \.category.id) { item in
                            HStack {
                                Image(systemName: item.category.symbol).foregroundStyle(item.category.tint).frame(width: 28)
                                Text(item.category.title)
                                Spacer()
                                Text(item.total.inr).foregroundStyle(Color.foldOrange)
                                    .contentTransition(.numericText(value: item.total.doubleValue))
                            }
                        }
                        Text("By month").font(.headline)
                        Chart(months) { m in
                            BarMark(x: .value("Month", m.month, unit: .month), y: .value("Spent", m.total))
                                .foregroundStyle(Color.foldGreen)
                        }
                        .frame(height: 200)
                        .animation(chartAnimation, value: store.expenses.count)
                    }
                    Color.clear.frame(height: 100)
                }
                .padding(20)
            }
            .background(Color.foldBG)
        }
    }
}
