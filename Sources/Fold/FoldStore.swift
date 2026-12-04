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
    private var categoryByID: [String: Category] = [:]
    var activeBucketID: UUID?

    private static var fileURL: URL {
        URL.documentsDirectory.appending(path: "fold.json")
    }

    init() {
        if let raw = try? Data(contentsOf: Self.fileURL),
           let decoded = try? JSONDecoder().decode(FoldData.self, from: raw) {
            data = decoded
        }
        ensureBucket()
        rebuild()
    }

    /// Every expense lives in a bucket; there is always at least one bucket.
    private func ensureBucket() {
        if data.buckets.isEmpty { data.buckets = [Bucket(name: "General", symbol: "folder.fill")] }
        let ids = Set(data.buckets.map(\.id))
        let home = data.buckets[0].id
        for i in data.expenses.indices where data.expenses[i].bucketID.map({ !ids.contains($0) }) ?? true {
            data.expenses[i].bucketID = home
        }
    }

    private func rebuild() {
        expenses = data.expenses.sorted { $0.date > $1.date }
        byBucket = Dictionary(grouping: expenses, by: \.bucketID)
        totals = byBucket.mapValues { $0.reduce(0) { $0 + $1.amount } }
        grandTotal = totals.values.reduce(0, +)
        categoryByID = Dictionary(data.categories.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    var buckets: [Bucket] { data.buckets }
    var categories: [Category] { data.categories }
    var accounts: [String] { data.accounts }
    var activity: [ActivityEntry] { data.activity.sorted { $0.date > $1.date } }

    func category(_ id: String) -> Category { categoryByID[id] ?? .fallback }

    private func key(_ bucket: Bucket?) -> UUID? { bucket?.id == Bucket.noneID ? nil : bucket?.id }

    func expenses(in bucket: Bucket?) -> [Expense] { byBucket[key(bucket)] ?? [] }
    func total(for bucket: Bucket?) -> Decimal { totals[key(bucket)] ?? 0 }

    func totalsByAccount(in bucket: Bucket?) -> [(account: String, total: Decimal)] {
        Dictionary(grouping: expenses(in: bucket), by: \.paidWith)
            .map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    func totalsByCategory(in bucket: Bucket?) -> [(category: Category, total: Decimal)] {
        totalsByCategory(of: expenses(in: bucket))
    }

    func totalsByCategory(of list: [Expense]) -> [(category: Category, total: Decimal)] {
        Dictionary(grouping: list, by: \.category)
            .map { (category($0.key), $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    func bucketName(_ id: UUID?) -> String {
        data.buckets.first { $0.id == id }?.name ?? "No bucket"
    }

    /// Picks the category whose keywords cover the most characters of the text.
    func detectCategory(_ text: String) -> String {
        let lower = text.lowercased()
        guard !lower.isEmpty else { return "other" }
        var best: (id: String, score: Int)?
        for c in data.categories {
            let score = c.keywords.map { $0.lowercased() }.filter { !$0.isEmpty && lower.contains($0) }.reduce(0) { $0 + $1.count }
            if score > (best?.score ?? 0) { best = (c.id, score) }
        }
        return best?.id ?? "other"
    }

    /// Learns from history: the past expense whose title shares the most words wins (Jaccard >= 0.5).
    func suggestion(for title: String) -> (category: String, bucketID: UUID?)? {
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

    // MARK: Buckets

    func addBucket(name: String, symbol: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        data.buckets.append(Bucket(name: trimmed, symbol: symbol))
        log("Created bucket \(trimmed)")
    }

    func updateBucket(_ bucket: Bucket) {
        guard let i = data.buckets.firstIndex(where: { $0.id == bucket.id }) else { return }
        data.buckets[i] = bucket
        log("Edited bucket \(bucket.name)")
    }

    func deleteBucket(_ bucket: Bucket, withExpenses: Bool = false) {
        data.buckets.removeAll { $0.id == bucket.id }
        if withExpenses {
            data.expenses.removeAll { $0.bucketID == bucket.id }
        }
        if data.buckets.isEmpty { data.buckets = [Bucket(name: "General", symbol: "folder.fill")] }
        let home = data.buckets[0].id
        for i in data.expenses.indices where data.expenses[i].bucketID == bucket.id {
            data.expenses[i].bucketID = home
        }
        log(withExpenses ? "Deleted bucket \(bucket.name) and its expenses" : "Deleted bucket \(bucket.name)")
    }

    // MARK: Categories and accounts

    func saveCategory(_ category: Category) {
        if let i = data.categories.firstIndex(where: { $0.id == category.id }) {
            data.categories[i] = category
        } else {
            data.categories.append(category)
        }
        log("Saved category \(category.title)")
    }

    func deleteCategory(_ category: Category) {
        data.categories.removeAll { $0.id == category.id }
        for i in data.expenses.indices where data.expenses[i].category == category.id {
            data.expenses[i].category = "other"
        }
        log("Deleted category \(category.title)")
    }

    func resetCategories() {
        data.categories = Category.defaults
        log("Reset categories")
    }

    func addAccount(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !data.accounts.contains(trimmed) else { return }
        data.accounts.append(trimmed)
        log("Added paid-with option \(trimmed)")
    }

    func renameAccount(_ old: String, to new: String) {
        let trimmed = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let i = data.accounts.firstIndex(of: old) else { return }
        data.accounts[i] = trimmed
        for j in data.expenses.indices where data.expenses[j].paidWith == old { data.expenses[j].paidWith = trimmed }
        log("Renamed \(old) to \(trimmed)")
    }

    func deleteAccount(_ name: String) {
        data.accounts.removeAll { $0 == name }
        log("Removed paid-with option \(name)")
    }

    // MARK: Expenses

    func add(_ expense: Expense) {
        var item = expense
        item.createdAt = .now
        data.expenses.append(item)
        log("Added \(item.title) \(item.amount.inr) to \(bucketName(item.bucketID))")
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

    // MARK: Export and import

    func exportFile() throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let raw = try encoder.encode(ExportFile(exportedAt: .now, data: data))
        let stamp = DateFormatter()
        stamp.locale = Locale(identifier: "en_US_POSIX")
        stamp.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let url = URL.temporaryDirectory.appending(path: "Fold-\(stamp.string(from: .now)).json")
        try raw.write(to: url, options: .atomic)
        return url
    }

    static func decodeImport(_ raw: Data) throws -> FoldData {
        let iso = JSONDecoder()
        iso.dateDecodingStrategy = .iso8601
        if let file = try? iso.decode(ExportFile.self, from: raw) { return file.data }
        if let bare = try? iso.decode(FoldData.self, from: raw) { return bare }
        return try JSONDecoder().decode(FoldData.self, from: raw)
    }

    func replaceAll(with imported: FoldData) {
        var next = imported
        if next.categories.isEmpty { next.categories = Category.defaults }
        if next.accounts.isEmpty { next.accounts = Category.defaultAccounts }
        next.activity.append(ActivityEntry(text: "Imported \(next.expenses.count) expenses and \(next.buckets.count) buckets"))
        data = next
        ensureBucket()
    }

    private func log(_ text: String) {
        data.activity.append(ActivityEntry(text: text))
    }

    private func save() {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: Self.fileURL, options: .atomic)
    }
}
