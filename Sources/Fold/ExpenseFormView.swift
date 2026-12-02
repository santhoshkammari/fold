import SwiftUI

struct ExpenseFormView: View {
    @Environment(FoldStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let expense: Expense?
    let defaultBucket: Bucket?

    @State private var title = ""
    @State private var amountText = ""
    @State private var date = Date.now
    @State private var bucketID: UUID?
    @State private var paidWith = "Bank"
    @State private var note = ""

    private let accounts = ["Bank", "Credit card", "UPI", "Cash"]

    private var amount: Decimal? { Decimal(string: amountText.replacingOccurrences(of: ",", with: "")) }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Description", text: $title)
                TextField("Amount (₹)", text: $amountText).keyboardType(.decimalPad)
                DatePicker("Date", selection: $date, displayedComponents: .date)
                Picker("Bucket", selection: $bucketID) {
                    Text("No bucket").tag(UUID?.none)
                    ForEach(store.buckets) { Text($0.name).tag(UUID?.some($0.id)) }
                }
                Picker("Paid with", selection: $paidWith) {
                    ForEach(accounts, id: \.self) { Text($0) }
                }
                TextField("Note", text: $note)
                if let expense {
                    Button("Delete expense", role: .destructive) { store.delete(expense); dismiss() }
                }
            }
            .navigationTitle(expense == nil ? "Add expense" : "Edit expense")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || (amount ?? 0) <= 0)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        if let expense {
            title = expense.title; amountText = "\(expense.amount)"; date = expense.date
            bucketID = expense.bucketID; paidWith = expense.paidWith; note = expense.note
        } else {
            bucketID = defaultBucket?.id
        }
    }

    private func save() {
        guard let amount else { return }
        var item = expense ?? Expense(title: title, amount: amount)
        item.title = title.trimmingCharacters(in: .whitespaces)
        item.amount = amount; item.date = date
        item.bucketID = bucketID; item.paidWith = paidWith; item.note = note
        if expense == nil { store.add(item) } else { store.update(item) }
        dismiss()
    }
}
