import SwiftUI

enum Category: String, Codable, CaseIterable, Identifiable {
    case food, groceries, travel, fuel, shopping, bills, rent, sport, health
    case entertainment, subscriptions, education, other

    var id: String { rawValue }

    var title: String { rawValue.capitalized }

    var symbol: String {
        switch self {
        case .food: "fork.knife"
        case .groceries: "cart.fill"
        case .travel: "airplane"
        case .fuel: "fuelpump.fill"
        case .shopping: "bag.fill"
        case .bills: "bolt.fill"
        case .rent: "house.fill"
        case .sport: "figure.badminton"
        case .health: "cross.case.fill"
        case .entertainment: "popcorn.fill"
        case .subscriptions: "arrow.triangle.2.circlepath"
        case .education: "book.fill"
        case .other: "doc.plaintext"
        }
    }

    var keywords: [String] {
        switch self {
        case .food: ["lunch", "dinner", "breakfast", "restaurant", "cafe", "coffee", "tea", "swiggy", "zomato", "biryani", "pizza", "burger", "snack", "meal", "food", "juice"]
        case .groceries: ["grocery", "groceries", "vegetable", "fruit", "milk", "bigbasket", "blinkit", "zepto", "dmart", "supermarket", "kirana"]
        case .travel: ["flight", "train", "bus", "uber", "ola", "rapido", "cab", "taxi", "metro", "hotel", "trip", "ticket", "irctc", "auto"]
        case .fuel: ["petrol", "diesel", "fuel", "gas", "cng"]
        case .shopping: ["amazon", "flipkart", "myntra", "shirt", "shoes", "clothes", "shopping", "mall", "gift"]
        case .bills: ["electricity", "water", "internet", "wifi", "broadband", "recharge", "bill", "mobile", "airtel", "jio", "emi", "insurance"]
        case .rent: ["rent", "maintenance", "deposit", "pg", "hostel"]
        case .sport: ["badminton", "cricket", "gym", "football", "turf", "court", "yoga", "swim", "sports"]
        case .health: ["doctor", "medicine", "pharmacy", "hospital", "clinic", "dental", "lab", "apollo", "medical"]
        case .entertainment: ["movie", "cinema", "netflix", "concert", "game", "party", "pvr", "show", "bookmyshow"]
        case .subscriptions: ["subscription", "prime", "spotify", "youtube", "icloud", "hotstar", "chatgpt", "membership"]
        case .education: ["course", "udemy", "book", "tuition", "exam", "fee", "college", "class"]
        case .other: []
        }
    }

    var tint: Color {
        switch self {
        case .food: .orange
        case .groceries: .green
        case .travel: .cyan
        case .fuel: .yellow
        case .shopping: .pink
        case .bills: .indigo
        case .rent: .brown
        case .sport: .mint
        case .health: .red
        case .entertainment: .purple
        case .subscriptions: .teal
        case .education: .blue
        case .other: .gray
        }
    }

    /// Scores every category by the total length of keywords found in the text; longest evidence wins.
    static func detect(_ text: String) -> Category {
        let lower = text.lowercased()
        guard !lower.isEmpty else { return .other }
        var best = Category.other
        var bestScore = 0
        for c in Category.allCases {
            let score = c.keywords.filter { lower.contains($0) }.reduce(0) { $0 + $1.count }
            if score > bestScore { best = c; bestScore = score }
        }
        return best
    }
}
