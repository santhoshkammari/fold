import SwiftUI

struct BucketDetailView: View {
    @Environment(FoldStore.self) private var store
    let bucket: Bucket
    @State private var editing: Expense?

    private var months: [(month: Date, items: [Expense])] {
        let items = store.expenses(in: bucket)
        let grouped = Dictionary(grouping: items) {
            Calendar.current.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
        }
        return grouped.keys.sorted(by: >).map { ($0, grouped[$0] ?? []) }
    }

    var body: some View {
        List {
            Section {
                Text("Spent \(store.total(for: bucket).inr)")
                    .font(.title3.bold()).foregroundStyle(.orange)
            }
            ForEach(months, id: \.month) { group in
                Section(group.month.formatted(.dateTime.month(.wide).year())) {
                    ForEach(group.items) { expense in
                        Button { editing = expense } label: { ExpenseRow(expense: expense) }
                            .tint(.primary)
                    }
                    .onDelete { offsets in
                        offsets.map { group.items[$0] }.forEach(store.delete)
                    }
                }
            }
        }
        .navigationTitle(bucket.name)
        .sheet(item: $editing) { ExpenseFormView(expense: $0, defaultBucket: bucket) }
    }
}

struct ExpenseRow: View {
    let expense: Expense

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(expense.date.formatted(.dateTime.day().month(.abbreviated)))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 48, alignment: .leading)
            Image(systemName: "receipt").font(.title3)
            VStack(alignment: .leading) {
                Text(expense.title)
                Text("Paid with \(expense.paidWith)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(expense.amount.inr).foregroundStyle(.orange)
        }
    }
}
