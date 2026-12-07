import Foundation

struct Bucket: Identifiable, Codable, Equatable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var symbol: String = "folder.fill"

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension Bucket {
    static let noneID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
    static let none = Bucket(id: noneID, name: "No bucket", symbol: "tray.fill")
}

struct Place: Codable, Equatable, Sendable {
    var latitude: Double = 0
    var longitude: Double = 0
    var name: String?
    var address: String = ""
    var city: String = ""
    var state: String = ""
    var pinCode: String = ""
    var country: String = ""

    /// The most human-friendly title: place name, then city, then address.
    var displayName: String {
        if let name, !name.isEmpty { return name }
        if !city.isEmpty { return city }
        return address
    }

    /// City / PIN / state parts that are not already shown in the title.
    var detailLine: String {
        [city, state, pinCode]
            .filter { !$0.isEmpty && $0 != displayName }
            .joined(separator: " · ")
    }

    var isEmpty: Bool {
        address.isEmpty && city.isEmpty && state.isEmpty && pinCode.isEmpty && (name?.isEmpty ?? true)
    }
}

struct Expense: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var bucketID: UUID?
    var title: String
    var amount: Decimal
    var date: Date = .now
    /// When the expense was recorded, kept separate from the spend date.
    var createdAt: Date = .now
    var paidWith: String = "Bank"
    var note: String = ""
    var category: String = "other"
    var place: Place?

    init(bucketID: UUID? = nil, title: String, amount: Decimal, date: Date = .now, createdAt: Date = .now,
         paidWith: String = "Bank", note: String = "", category: String = "other", place: Place? = nil) {
        self.bucketID = bucketID; self.title = title; self.amount = amount; self.date = date
        self.createdAt = createdAt
        self.paidWith = paidWith; self.note = note; self.category = category; self.place = place
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        bucketID = try c.decodeIfPresent(UUID.self, forKey: .bucketID)
        title = try c.decode(String.self, forKey: .title)
        amount = try c.decode(Decimal.self, forKey: .amount)
        date = try c.decode(Date.self, forKey: .date)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? date
        paidWith = try c.decodeIfPresent(String.self, forKey: .paidWith) ?? "Bank"
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "other"
        place = try c.decodeIfPresent(Place.self, forKey: .place)
    }
}

struct ActivityEntry: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var text: String
    var date: Date = .now
}

struct FoldData: Codable, Sendable {
    var buckets: [Bucket] = []
    var expenses: [Expense] = []
    var activity: [ActivityEntry] = []
    var categories: [Category] = Category.defaults
    var accounts: [String] = Category.defaultAccounts
    /// Tracks which default keyword list has been merged into this file.
    var keywordsVersion: Int = Category.keywordsVersion

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        buckets = try c.decodeIfPresent([Bucket].self, forKey: .buckets) ?? []
        expenses = try c.decodeIfPresent([Expense].self, forKey: .expenses) ?? []
        activity = try c.decodeIfPresent([ActivityEntry].self, forKey: .activity) ?? []
        categories = try c.decodeIfPresent([Category].self, forKey: .categories) ?? Category.defaults
        accounts = try c.decodeIfPresent([String].self, forKey: .accounts) ?? Category.defaultAccounts
        keywordsVersion = try c.decodeIfPresent(Int.self, forKey: .keywordsVersion) ?? 0
    }
}

struct ExportFile: Codable {
    var app = "Fold"
    var version = 1
    var exportedAt: Date
    var data: FoldData
}
