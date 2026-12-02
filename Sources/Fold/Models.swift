import Foundation

struct Bucket: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String = "folder.fill"

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct Expense: Identifiable, Codable, Equatable {
    var id = UUID()
    var bucketID: UUID?
    var title: String
    var amount: Decimal
    var date: Date = .now
    var paidWith: String = "Bank"
    var note: String = ""
    var category: Category = .other

    init(bucketID: UUID? = nil, title: String, amount: Decimal, date: Date = .now,
         paidWith: String = "Bank", note: String = "", category: Category = .other) {
        self.bucketID = bucketID; self.title = title; self.amount = amount; self.date = date
        self.paidWith = paidWith; self.note = note; self.category = category
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        bucketID = try c.decodeIfPresent(UUID.self, forKey: .bucketID)
        title = try c.decode(String.self, forKey: .title)
        amount = try c.decode(Decimal.self, forKey: .amount)
        date = try c.decode(Date.self, forKey: .date)
        paidWith = try c.decodeIfPresent(String.self, forKey: .paidWith) ?? "Bank"
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        category = try c.decodeIfPresent(Category.self, forKey: .category) ?? Category.detect(title)
    }
}

struct ActivityEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var date: Date = .now
}

struct FoldData: Codable {
    var buckets: [Bucket] = []
    var expenses: [Expense] = []
    var activity: [ActivityEntry] = []
}
