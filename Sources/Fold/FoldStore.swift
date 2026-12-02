import Foundation
import Observation

@MainActor
@Observable
final class FoldStore {
    private(set) var data = FoldData() {
        didSet { save() }
    }

    private static var fileURL: URL {
        URL.documentsDirectory.appending(path: "fold.json")
    }

    init() {
        guard let raw = try? Data(contentsOf: Self.fileURL),
              let decoded = try? JSONDecoder().decode(FoldData.self, from: raw) else { return }
        data = decoded
    }

    var buckets: [Bucket] { data.buckets }
    var expenses: [Expense] { data.expenses.sorted { $0.date > $1.date } }
    var activity: [ActivityEntry] { data.activity.sorted { $0.date > $1.date } }

    func expenses(in bucket: Bucket?) -> [Expense] {
        expenses.filter { $0.bucketID == bucket?.id }
    }

    func total(for bucket: Bucket?) -> Decimal {
        expenses(in: bucket).reduce(0) { $0 + $1.amount }
    }

    var grandTotal: Decimal { data.expenses.reduce(0) { $0 + $1.amount } }

    func bucketName(_ id: UUID?) -> String {
        data.buckets.first { $0.id == id }?.name ?? "No bucket"
    }

    func addBucket(name: String, symbol: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        data.buckets.append(Bucket(name: trimmed, symbol: symbol))
        log("Created bucket \(trimmed)")
    }

    func deleteBucket(_ bucket: Bucket) {
        data.buckets.removeAll { $0.id == bucket.id }
        for i in data.expenses.indices where data.expenses[i].bucketID == bucket.id {
            data.expenses[i].bucketID = nil
        }
        log("Deleted bucket \(bucket.name)")
    }

    func add(_ expense: Expense) {
        data.expenses.append(expense)
        log("Added \(expense.title) \(expense.amount.inr) to \(bucketName(expense.bucketID))")
    }

    func update(_ expense: Expense) {
        guard let i = data.expenses.firstIndex(where: { $0.id == expense.id }) else { return }
        data.expenses[i] = expense
        log("Edited \(expense.title)")
    }

    func delete(_ expense: Expense) {
        data.expenses.removeAll { $0.id == expense.id }
        log("Deleted \(expense.title)")
    }

    private func log(_ text: String) {
        data.activity.append(ActivityEntry(text: text))
    }

    private func save() {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: Self.fileURL, options: .atomic)
    }
}
