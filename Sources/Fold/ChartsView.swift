import SwiftUI
import Charts

struct ChartsView: View {
    @Environment(FoldStore.self) private var store

    private struct Slice: Identifiable { let id = UUID(); let name: String; let total: Double }
    private struct MonthTotal: Identifiable { let id = UUID(); let month: Date; let total: Double }

    private var slices: [Slice] {
        (store.buckets.map { Optional($0) } + [nil]).compactMap { bucket in
            let t = store.total(for: bucket)
            return t > 0 ? Slice(name: bucket?.name ?? "No bucket", total: NSDecimalNumber(decimal: t).doubleValue) : nil
        }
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
                if store.expenses.isEmpty {
                    ContentUnavailableView("Add an expense to see charts", systemImage: "chart.pie")
                } else {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("By bucket").font(.headline)
                        Chart(slices) { s in
                            SectorMark(angle: .value("Spent", s.total), innerRadius: .ratio(0.55))
                                .foregroundStyle(by: .value("Bucket", s.name))
                        }
                        .frame(height: 240)
                        Text("By month").font(.headline)
                        Chart(months) { m in
                            BarMark(x: .value("Month", m.month, unit: .month), y: .value("Spent", m.total))
                        }
                        .frame(height: 200)
                    }
                    .padding()
                }
            }
            .navigationTitle("Charts")
        }
    }
}
