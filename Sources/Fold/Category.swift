import SwiftUI

struct Category: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var title: String
    var symbol: String
    var color: String
    var keywords: [String]

    var tint: Color { Self.color(named: color) }

    static let colorNames = ["orange", "green", "mint", "teal", "cyan", "blue", "indigo", "purple", "pink", "red", "yellow", "brown", "gray"]

    static func color(named name: String) -> Color {
        switch name {
        case "orange": .orange
        case "green": .green
        case "mint": .mint
        case "teal": .teal
        case "cyan": .cyan
        case "blue": .blue
        case "indigo": .indigo
        case "purple": .purple
        case "pink": .pink
        case "red": .red
        case "yellow": .yellow
        case "brown": .brown
        default: .gray
        }
    }

    static let fallback = Category(id: "other", title: "Other", symbol: "doc.plaintext", color: "gray", keywords: [])

    static let defaults: [Category] = [
        Category(id: "food", title: "Food", symbol: "fork.knife", color: "orange",
                 keywords: ["lunch", "dinner", "breakfast", "restaurant", "cafe", "coffee", "tea", "swiggy", "zomato", "biryani", "pizza", "burger", "snack", "meal", "food", "juice"]),
        Category(id: "groceries", title: "Groceries", symbol: "cart.fill", color: "green",
                 keywords: ["grocery", "groceries", "vegetable", "fruit", "milk", "bigbasket", "blinkit", "zepto", "dmart", "supermarket", "kirana"]),
        Category(id: "travel", title: "Travel", symbol: "airplane", color: "cyan",
                 keywords: ["flight", "train", "bus", "uber", "ola", "rapido", "cab", "taxi", "metro", "hotel", "trip", "ticket", "irctc", "auto"]),
        Category(id: "fuel", title: "Fuel", symbol: "fuelpump.fill", color: "yellow", keywords: ["petrol", "diesel", "fuel", "gas", "cng"]),
        Category(id: "shopping", title: "Shopping", symbol: "bag.fill", color: "pink",
                 keywords: ["amazon", "flipkart", "myntra", "shirt", "shoes", "clothes", "shopping", "mall", "gift"]),
        Category(id: "bills", title: "Bills", symbol: "bolt.fill", color: "indigo",
                 keywords: ["electricity", "water", "internet", "wifi", "broadband", "recharge", "bill", "mobile", "airtel", "jio", "emi", "insurance"]),
        Category(id: "rent", title: "Rent", symbol: "house.fill", color: "brown", keywords: ["rent", "maintenance", "deposit", "pg", "hostel"]),
        Category(id: "sport", title: "Sport", symbol: "figure.badminton", color: "mint",
                 keywords: ["badminton", "cricket", "gym", "football", "turf", "court", "yoga", "swim", "sports"]),
        Category(id: "health", title: "Health", symbol: "cross.case.fill", color: "red",
                 keywords: ["doctor", "medicine", "pharmacy", "hospital", "clinic", "dental", "lab", "apollo", "medical"]),
        Category(id: "entertainment", title: "Entertainment", symbol: "popcorn.fill", color: "purple",
                 keywords: ["movie", "cinema", "netflix", "concert", "game", "party", "pvr", "show", "bookmyshow"]),
        Category(id: "subscriptions", title: "Subscriptions", symbol: "arrow.triangle.2.circlepath", color: "teal",
                 keywords: ["subscription", "prime", "spotify", "youtube", "icloud", "hotstar", "chatgpt", "membership"]),
        Category(id: "education", title: "Education", symbol: "book.fill", color: "blue",
                 keywords: ["course", "udemy", "book", "tuition", "exam", "fee", "college", "class"]),
        fallback,
    ]

    static let defaultAccounts = ["Bank", "Credit card", "UPI", "Cash"]
}

enum SymbolCatalog {
    static let all = [
        "folder.fill", "house.fill", "building.2.fill", "airplane", "car.fill", "bus.fill", "tram.fill", "bicycle",
        "fuelpump.fill", "cart.fill", "bag.fill", "gift.fill", "fork.knife", "cup.and.saucer.fill", "wineglass.fill", "birthday.cake.fill",
        "figure.badminton", "figure.run", "dumbbell.fill", "soccerball", "cross.case.fill", "pills.fill", "heart.fill", "pawprint.fill",
        "bolt.fill", "wifi", "iphone", "tv.fill", "popcorn.fill", "gamecontroller.fill", "music.note", "headphones",
        "book.fill", "graduationcap.fill", "briefcase.fill", "laptopcomputer", "creditcard.fill", "banknote.fill", "indianrupeesign", "chart.line.uptrend.xyaxis",
        "arrow.triangle.2.circlepath", "scissors", "wrench.and.screwdriver.fill", "leaf.fill", "sun.max.fill", "star.fill", "camera.fill", "doc.plaintext",
    ]
}
