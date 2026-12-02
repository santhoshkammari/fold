import Foundation

struct Bucket: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var symbol: String = "folder.fill"
}

struct Expense: Identifiable, Codable, Equatable {
    var id = UUID()
    var bucketID: UUID?
    var title: String
    var amount: Decimal
    var date: Date = .now
    var paidWith: String = "Bank"
    var note: String = ""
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

extension Decimal {
    var inr: String { formatted(.currency(code: "INR")) }
}
