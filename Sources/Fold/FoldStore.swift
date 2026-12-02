import Foundation
import Observation

@MainActor
@Observable
final class FoldStore {
    private(set) var data = FoldData() {
        didSet { rebuild(); save() }
    }
    private(set) var expenses: [Expense] = []
    private(set) var grandTotal: Decimal = 0
    private var byBucket: [UUID?: [Expense]] = [:]
    private var totals: [UUID?: Decimal] = [:]
    var activeBucketID: UUID?

    private static var fileURL: URL {
        URL.documentsDirectory.appending(path: "fold.json")
    }

    init() {
        guard let raw = try? Data(contentsOf: Self.fileURL),
              let decoded = try? JSONDecoder().decode(FoldData.self, from: raw) else { return }
        data = decoded
        rebuild()
    }

    private func rebuild() {
        expenses = data.expenses.sorted { $0.date > $1.date }
        byBucket = Dictionary(grouping: expenses, by: \.bucketID)
        totals = byBucket.mapValues { $0.reduce(0) { $0 + $1.amount } }
        grandTotal = totals.values.reduce(0, +)
    }

    var buckets: [Bucket] { data.buckets }
    var activity: [ActivityEntry] { data.activity.sorted { $0.date > $1.date } }

    func expenses(in bucket: Bucket?) -> [Expense] {
        byBucket[bucket?.id] ?? []
    }

    func total(for bucket: Bucket?) -> Decimal {
        totals[bucket?.id] ?? 0
    }

    func totalsByAccount(in bucket: Bucket?) -> [(account: String, total: Decimal)] {
        Dictionary(grouping: expenses(in: bucket), by: \.paidWith)
            .map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    func totalsByCategory(in bucket: Bucket?) -> [(category: Category, total: Decimal)] {
        Dictionary(grouping: expenses(in: bucket), by: \.category)
            .map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    func bucketName(_ id: UUID?) -> String {
        data.buckets.first { $0.id == id }?.name ?? "No bucket"
    }

    /// Learns from history: the past expense whose title shares the most words wins (Jaccard >= 0.5).
    func suggestion(for title: String) -> (category: Category, bucketID: UUID?)? {
        let words = Self.words(title)
        guard !words.isEmpty else { return nil }
        var best: (score: Double, expense: Expense)?
        for e in expenses {
            let other = Self.words(e.title)
            let union = words.union(other).count
            guard union > 0 else { continue }
            let score = Double(words.intersection(other).count) / Double(union)
            if score >= 0.5, score > (best?.score ?? 0) { best = (score, e) }
        }
        return best.map { ($0.expense.category, $0.expense.bucketID) }
    }

    func bucketMatching(_ title: String) -> Bucket? {
        let lower = title.lowercased()
        return data.buckets.first { !$0.name.isEmpty && lower.contains($0.name.lowercased()) }
    }

    private static func words(_ s: String) -> Set<String> {
        Set(s.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { $0.count > 2 })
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
