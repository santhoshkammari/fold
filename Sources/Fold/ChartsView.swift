import SwiftUI
import Charts

struct ChartsView: View {
    @Environment(FoldStore.self) private var store

    private struct MonthTotal: Identifiable { let id = UUID(); let month: Date; let total: Double }

    private var categories: [(category: Category, total: Decimal)] {
        Dictionary(grouping: store.expenses, by: \.category)
            .map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }.sorted { $0.total > $1.total }
    }

    private var months: [MonthTotal] {
        let grouped = Dictionary(grouping: store.expenses) {
            Calendar.current.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
        }
        return grouped.map { key, items in
            MonthTotal(month: key, total: items.reduce(0) { $0 + NSDecimalNumber(decimal: $1.amount).doubleValue })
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
                        Chart(categories, id: \.category) { item in
                            SectorMark(angle: .value("Spent", NSDecimalNumber(decimal: item.total).doubleValue), innerRadius: .ratio(0.55))
                                .foregroundStyle(item.category.tint)
                        }
                        .frame(height: 240)
                        ForEach(categories, id: \.category) { item in
                            HStack {
                                Image(systemName: item.category.symbol).foregroundStyle(item.category.tint).frame(width: 28)
                                Text(item.category.title)
                                Spacer()
                                Text(item.total.inr).foregroundStyle(Color.foldOrange)
                            }
                        }
                        Text("By month").font(.headline)
                        Chart(months) { m in
                            BarMark(x: .value("Month", m.month, unit: .month), y: .value("Spent", m.total))
                                .foregroundStyle(Color.foldGreen)
                        }
                        .frame(height: 200)
                    }
                    Color.clear.frame(height: 100)
                }
                .padding(20)
            }
            .background(Color.foldBG)
        }
    }
}
