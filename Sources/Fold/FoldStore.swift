import Foundation
import Observation
import SwiftUI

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

    nonisolated private static var fileURL: URL {
        URL.documentsDirectory.appending(path: "fold.json")
    }

    init() {
        if let raw = try? Data(contentsOf: Self.fileURL) {
            if let decoded = try? JSONDecoder().decode(FoldData.self, from: raw) {
                data = decoded
            } else {
                // Never let a file we cannot read be overwritten by the next save: keep a copy.
                Self.setAside(raw)
            }
        }
        let migrated = mergeDefaultKeywords()
        ensureBucket()
        rebuild()
        if migrated { Self.writeNow(data) }
    }

    /// One-time upgrade: adds new default categories and tops up keywords on existing ones.
    /// User edits are kept; only missing words are appended.
    private func mergeDefaultKeywords() -> Bool {
        guard data.keywordsVersion < Category.keywordsVersion else { return false }
        var categories = data.categories
        for defaultCategory in Category.defaults {
            if let i = categories.firstIndex(where: { $0.id == defaultCategory.id }) {
                var existing = categories[i]
                var seen = Set(existing.keywords.map { $0.lowercased() })
                for word in defaultCategory.keywords where seen.insert(word.lowercased()).inserted {
                    existing.keywords.append(word)
                }
                categories[i] = existing
            } else {
                categories.append(defaultCategory)
            }
        }
        data.categories = categories
        data.keywordsVersion = Category.keywordsVersion
        return true
    }

    /// Every expense lives in a bucket; there is always at least one bucket.
    private func ensureBucket() {
        withAnimation(.snappy) {
            if data.buckets.isEmpty { data.buckets = [Bucket(name: "General", symbol: "folder.fill")] }
            let ids = Set(data.buckets.map(\.id))
            let home = data.buckets[0].id
            for i in data.expenses.indices where data.expenses[i].bucketID.map({ !ids.contains($0) }) ?? true {
                data.expenses[i].bucketID = home
            }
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

    /// Picks the category whose keywords best match whole words of the description.
    /// Matching whole words stops "tea" from matching "steak" or "cab" from matching "cable".
    func detectCategory(_ text: String) -> String {
        let title = Self.tokens(text)
        guard !title.isEmpty else { return "other" }
        var best: (id: String, score: Double)?
        for c in data.categories {
            var score = 0.0
            for keyword in c.keywords {
                let needle = Self.tokens(keyword)
                guard !needle.isEmpty else { continue }
                if needle.count > 1 {
                    if Self.containsSequence(title, needle) { score += 5 + Double(keyword.count) }
                } else if let word = needle.first {
                    if title.contains(word) {
                        score += 3 + Double(word.count)
                    } else if word.count >= 4, title.contains(where: { $0.hasPrefix(word) || (word.hasPrefix($0) && $0.count >= 4) }) {
                        score += 1 + Double(word.count) * 0.5
                    }
                }
            }
            if score > (best?.score ?? 0) { best = (c.id, score) }
        }
        return best?.id ?? "other"
    }

    private static func tokens(_ text: String) -> [String] {
        text.lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
            .filter { $0.count >= 2 }
    }

    private static func containsSequence(_ haystack: [String], _ needle: [String]) -> Bool {
        guard !needle.isEmpty, needle.count <= haystack.count else { return false }
        for start in 0...(haystack.count - needle.count) {
            if Array(haystack[start..<(start + needle.count)]) == needle { return true }
        }
        return false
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
        withAnimation(.snappy) { data.buckets.append(Bucket(name: trimmed, symbol: symbol)) }
        Haptics.success()
        log("Created bucket \(trimmed)")
    }

    func updateBucket(_ bucket: Bucket) {
        guard let i = data.buckets.firstIndex(where: { $0.id == bucket.id }) else { return }
        withAnimation(.snappy) { data.buckets[i] = bucket }
        Haptics.tap()
        log("Edited bucket \(bucket.name)")
    }

    func deleteBucket(_ bucket: Bucket, withExpenses: Bool = false) {
        withAnimation(.snappy) {
            data.buckets.removeAll { $0.id == bucket.id }
            if withExpenses {
                data.expenses.removeAll { $0.bucketID == bucket.id }
            }
            if data.buckets.isEmpty { data.buckets = [Bucket(name: "General", symbol: "folder.fill")] }
            let home = data.buckets[0].id
            for i in data.expenses.indices where data.expenses[i].bucketID == bucket.id {
                data.expenses[i].bucketID = home
            }
        }
        Haptics.impact()
        log(withExpenses ? "Deleted bucket \(bucket.name) and its expenses" : "Deleted bucket \(bucket.name)")
    }

    // MARK: Categories and accounts

    func saveCategory(_ category: Category) {
        withAnimation(.snappy) {
            if let i = data.categories.firstIndex(where: { $0.id == category.id }) {
                data.categories[i] = category
            } else {
                data.categories.append(category)
            }
        }
        Haptics.success()
        log("Saved category \(category.title)")
    }

    func deleteCategory(_ category: Category) {
        // "Other" is the catch-all every expense can fall back to.
        guard category.id != Category.fallback.id else { return }
        withAnimation(.snappy) {
            data.categories.removeAll { $0.id == category.id }
            for i in data.expenses.indices where data.expenses[i].category == category.id {
                data.expenses[i].category = "other"
            }
        }
        Haptics.impact()
        log("Deleted category \(category.title)")
    }

    func resetCategories() {
        withAnimation(.snappy) { data.categories = Category.defaults }
        Haptics.tap()
        log("Reset categories")
    }

    func addAccount(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !data.accounts.contains(trimmed) else { return }
        withAnimation(.snappy) { data.accounts.append(trimmed) }
        Haptics.success()
        log("Added paid-with option \(trimmed)")
    }

    func renameAccount(_ old: String, to new: String) {
        let trimmed = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let i = data.accounts.firstIndex(of: old) else { return }
        withAnimation(.snappy) {
            data.accounts[i] = trimmed
            for j in data.expenses.indices where data.expenses[j].paidWith == old { data.expenses[j].paidWith = trimmed }
        }
        Haptics.tap()
        log("Renamed \(old) to \(trimmed)")
    }

    func deleteAccount(_ name: String) {
        withAnimation(.snappy) { data.accounts.removeAll { $0 == name } }
        Haptics.impact()
        log("Removed paid-with option \(name)")
    }

    // MARK: Expenses

    func add(_ expense: Expense) {
        var item = expense
        item.createdAt = .now
        // Never leave an expense outside every bucket; it would be invisible in Buckets.
        item.bucketID = validBucket(item.bucketID)
        withAnimation(.snappy) { data.expenses.append(item) }
        Haptics.success()
        log("Added \(item.title) \(item.amount.inr) to \(bucketName(item.bucketID))")
    }

    func update(_ expense: Expense) {
        guard let i = data.expenses.firstIndex(where: { $0.id == expense.id }) else { return }
        var item = expense
        item.bucketID = validBucket(item.bucketID)
        withAnimation(.snappy) { data.expenses[i] = item }
        Haptics.tap()
        log("Edited \(expense.title)")
    }

    func delete(_ expense: Expense) {
        withAnimation(.snappy) { data.expenses.removeAll { $0.id == expense.id } }
        Haptics.impact()
        log("Deleted \(expense.title)")
    }

    private func validBucket(_ id: UUID?) -> UUID? {
        guard let id, data.buckets.contains(where: { $0.id == id }) else { return data.buckets.first?.id }
        return id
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
        try raw.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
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
        withAnimation(.snappy) { data = next }
        ensureBucket()
    }

    private func log(_ text: String) {
        withAnimation(.snappy) {
            data.activity.append(ActivityEntry(text: text))
            // Keep the file and the Activity tab from growing forever.
            if data.activity.count > 500 {
                data.activity.removeFirst(data.activity.count - 500)
            }
        }
    }

    // MARK: Saving

    private var saveTask: Task<Void, Never>?

    /// Writes shortly after the last change, off the main thread, so edits never hitch.
    private func save() {
        saveTask?.cancel()
        let snapshot = data
        saveTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            await Self.persist(snapshot)
        }
    }

    /// Writes right now; called when the app leaves the foreground.
    func flush() {
        saveTask?.cancel()
        saveTask = nil
        Self.writeNow(data)
    }

    private static func persist(_ data: FoldData) async {
        await Task.detached(priority: .utility) { writeNow(data) }.value
    }

    /// Expenses and places are personal: the file stays encrypted while the phone is locked.
    /// "Unless open" still lets a save that started before locking finish.
    nonisolated private static let writeOptions: Data.WritingOptions = [.atomic, .completeFileProtectionUnlessOpen]

    nonisolated private static func writeNow(_ data: FoldData) {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: Self.fileURL, options: writeOptions)
    }

    nonisolated private static func setAside(_ raw: Data) {
        let stamp = Int(Date.now.timeIntervalSince1970)
        let url = URL.documentsDirectory.appending(path: "fold-unreadable-\(stamp).json")
        try? raw.write(to: url, options: writeOptions)
    }
}
