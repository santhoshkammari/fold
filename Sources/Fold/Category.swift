import SwiftUI

struct Category: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var title: String
    var symbol: String
    var color: String
    var keywords: [String]

    var tint: Color { Self.color(named: color) }

    /// Bump when the default keyword lists change, so existing installs pick them up once.
    static let keywordsVersion = 2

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
                 keywords: [
                    "food", "meal", "lunch", "dinner", "breakfast", "brunch", "snack", "snacks", "tiffin", "mess", "canteen",
                    "restaurant", "resto", "dhaba", "cafe", "coffee", "tea", "chai", "juice", "smoothie", "milkshake",
                    "bakery", "cake", "pastry", "dessert", "ice cream", "biryani", "pizza", "burger", "sandwich", "roll",
                    "shawarma", "momo", "noodles", "pasta", "sushi", "dosa", "idli", "vada", "poha", "paratha", "thali",
                    "chinese", "south indian", "north indian", "street food", "food court", "buffet", "catering",
                    "water bottle", "mineral water", "swiggy", "zomato", "eatsure", "dominos", "domino's", "pizza hut",
                    "kfc", "mcdonald", "mcdonalds", "burger king", "starbucks", "third wave", "chaayos", "chai point",
                    "faasos", "behrouz", "biryani blues", "truffles", "empire", "hotel food",
                 ]),
        Category(id: "groceries", title: "Groceries", symbol: "cart.fill", color: "green",
                 keywords: [
                    "grocery", "groceries", "kirana", "provision", "provisions", "supermarket", "hypermarket", "mart",
                    "vegetable", "vegetables", "veggies", "fruit", "fruits", "milk", "curd", "paneer", "butter", "cheese",
                    "egg", "eggs", "meat", "chicken", "mutton", "fish", "prawn", "seafood", "rice", "atta", "flour",
                    "dal", "pulse", "pulses", "oil", "ghee", "sugar", "salt", "spice", "masala", "biscuit", "bread",
                    "dairy", "frozen food", "instant food", "bigbasket", "big basket", "blinkit", "zepto", "instamart",
                    "swiggy instamart", "dmart", "d mart", "reliance fresh", "reliance smart", "more supermarket",
                    "spencer", "licious", "country delight", "milkbasket", "jiomart", "jio mart", "amazon fresh",
                    "weekly groceries", "monthly groceries", "ration",
                 ]),
        Category(id: "travel", title: "Travel", symbol: "airplane", color: "cyan",
                 keywords: [
                    "travel", "trip", "vacation", "holiday", "tour", "outing", "flight", "flights", "airline", "air ticket",
                    "airfare", "airport", "indigo", "air india", "vistara", "spicejet", "akasa", "train", "railway",
                    "rail", "irctc", "bus", "redbus", "red bus", "ksrtc", "volvo", "sleeper", "cab", "taxi", "uber", "ola",
                    "rapido", "auto", "auto rickshaw", "rickshaw", "metro", "namma metro", "dmrc", "toll", "fastag",
                    "parking", "hotel", "resort", "homestay", "guest house", "lodge", "booking", "makemytrip",
                    "make my trip", "goibibo", "cleartrip", "ixigo", "agoda", "airbnb", "visa", "passport", "luggage",
                    "baggage", "railway station", "bus stand", "ferry", "boat", "cruise", "intercity", "outstation",
                    "travel insurance", "car service", "bike service", "vehicle service", "car wash",
                    "tyre", "tyres", "challan", "driving licence",
                 ]),
        Category(id: "fuel", title: "Fuel", symbol: "fuelpump.fill", color: "yellow",
                 keywords: [
                    "petrol", "diesel", "cng", "lpg", "gas", "fuel", "filling station", "petrol pump", "petrol bunk",
                    "hp petrol", "indian oil", "bharat petroleum", "shell", "nayara", "ev charging", "electric charging",
                    "charging", "gas cylinder", "cylinder",
                 ]),
        Category(id: "shopping", title: "Shopping", symbol: "bag.fill", color: "pink",
                 keywords: [
                    "shopping", "shop", "store", "mall", "amazon", "flipkart", "myntra", "ajio", "meesho", "nykaa",
                    "tatacliq", "snapdeal", "firstcry", "decathlon", "ikea", "pepperfry", "urban ladder", "croma",
                    "reliance digital", "vijay sales", "shirt", "tshirt", "t-shirt", "jeans", "trouser", "dress",
                    "saree", "kurta", "shoe", "shoes", "footwear", "sandal", "sneaker", "clothes", "clothing", "apparel",
                    "watch", "bag", "wallet", "belt", "jewellery", "jewelry", "accessory", "accessories", "electronics",
                    "gadget", "mobile phone", "laptop", "headphone", "earphone", "charger", "cable", "appliance",
                 ]),
        Category(id: "bills", title: "Bills", symbol: "bolt.fill", color: "indigo",
                 keywords: [
                    "bill", "bills", "electricity", "power bill", "water bill", "gas bill", "piped gas", "internet",
                    "broadband", "wifi", "fibre", "fiber", "mobile bill", "phone bill", "recharge", "postpaid", "prepaid",
                    "dth", "cable tv", "tata play", "airtel", "jio", "bsnl", "act fibernet", "hathway", "emi", "loan",
                    "insurance", "premium", "tax", "gst", "property tax", "municipal", "utility", "utilities",
                 ]),
        Category(id: "rent", title: "Rent", symbol: "house.fill", color: "brown",
                 keywords: [
                    "rent", "house rent", "flat rent", "room rent", "pg", "hostel", "deposit", "security deposit",
                    "maintenance", "society maintenance", "society charges", "apartment", "landlord", "lease",
                    "lease rent", "accommodation", "stay", "dorm", "co-living",
                 ]),
        Category(id: "sport", title: "Sport", symbol: "figure.badminton", color: "mint",
                 keywords: [
                    "sport", "sports", "badminton", "cricket", "football", "soccer", "tennis", "squash", "table tennis",
                    "tt", "basketball", "volleyball", "hockey", "golf", "swimming", "swim", "gym", "fitness", "workout",
                    "yoga", "zumba", "aerobics", "crossfit", "cult", "cultfit", "turf", "court", "ground", "stadium",
                    "racket", "shuttlecock", "bat", "ball", "jersey", "kit", "coach", "training", "personal trainer",
                    "marathon", "run", "cycle", "cycling", "trek", "trekking", "hiking", "adventure",
                    "gym membership",
                 ]),
        Category(id: "health", title: "Health", symbol: "cross.case.fill", color: "red",
                 keywords: [
                    "health", "medical", "doctor", "hospital", "clinic", "medicine", "medicines", "pharmacy", "chemist",
                    "tablet", "capsule", "syrup", "injection", "vaccine", "vaccination", "lab", "lab test", "blood test",
                    "scan", "x-ray", "mri", "ct scan", "dental", "dentist", "orthodontist", "eye", "optical",
                    "spectacles", "glasses", "lens", "physiotherapy", "therapy", "therapist", "counseling",
                    "psychiatrist", "dermatologist", "pediatrician", "gynecologist", "consultation", "surgery",
                    "treatment", "apollo", "fortis", "manipal", "max hospital", "narayana", "pharmeasy", "1mg",
                    "netmeds", "practo", "ambulance", "nursing", "home care", "hospital bill",
                    "health checkup", "doctor visit", "medical bill",
                 ]),
        Category(id: "entertainment", title: "Entertainment", symbol: "popcorn.fill", color: "purple",
                 keywords: [
                    "entertainment", "fun", "hobby", "hobbies", "movie", "movies", "cinema", "film", "theatre", "theater",
                    "pvr", "inox", "cinepolis", "bookmyshow", "concert", "music show", "live show", "event", "party",
                    "club", "pub", "bar", "beer", "alcohol", "liquor", "game", "gaming", "arcade", "bowling", "karaoke",
                    "amusement park", "theme park", "zoo", "museum", "exhibition", "comedy show", "standup", "stand-up",
                    "art supplies", "craft",
                 ]),
        Category(id: "subscriptions", title: "Subscriptions", symbol: "arrow.triangle.2.circlepath", color: "teal",
                 keywords: [
                    "subscription", "subscriptions", "membership", "memberships", "plan", "renewal", "prime",
                    "amazon prime", "netflix", "hotstar", "disney", "sonyliv", "zee5", "spotify", "apple music",
                    "youtube premium", "youtube music", "icloud", "google one", "google storage", "dropbox", "chatgpt",
                    "openai", "claude", "anthropic", "gemini", "adobe", "microsoft 365", "office 365", "notion", "canva",
                    "medium", "substack", "audible", "kindle unlimited", "apple tv", "apple arcade", "playstation plus",
                    "xbox game pass", "newspaper", "magazine", "cloud storage", "ott",
                 ]),
        Category(id: "education", title: "Education", symbol: "book.fill", color: "blue",
                 keywords: [
                    "education", "study", "learning", "course", "courses", "class", "classes", "tuition", "coaching",
                    "tutor", "training", "workshop", "bootcamp", "udemy", "coursera", "edx", "skillshare", "unacademy",
                    "byju", "byjus", "vedantu", "physics wallah", "exam", "exam fee", "test series", "admission",
                    "college fee", "school fee", "university", "semester fee", "book", "books", "textbook", "novel",
                    "stationery", "notebook", "pen", "pencil", "print", "printing", "xerox", "photocopy", "library",
                    "certification", "degree",
                 ]),
        Category(id: "personal", title: "Personal care", symbol: "scissors", color: "pink",
                 keywords: [
                    "personal care", "beauty", "hygiene", "salon", "barber", "haircut", "hair cut", "shave", "beard",
                    "spa", "massage", "facial", "cleanup", "makeup", "cosmetics", "cosmetic", "skincare", "skin care",
                    "cream", "lotion", "shampoo", "soap", "toiletries", "deodorant", "perfume", "grooming", "waxing",
                    "threading", "manicure", "pedicure", "laundry", "dry clean", "dry cleaning", "ironing", "tailor",
                    "stitching", "alteration", "urban company", "urbanclap", "sanitary",
                 ]),
        Category(id: "home", title: "Home", symbol: "sofa.fill", color: "brown",
                 keywords: [
                    "home", "house", "household", "household items", "home supplies", "furniture", "sofa", "bed",
                    "mattress", "table", "chair", "decor", "decoration", "curtain", "carpet", "rug", "lamp", "light",
                    "bulb", "fan", "ac", "air conditioner", "refrigerator", "fridge", "washing machine", "microwave",
                    "oven", "mixer", "grinder", "cookware", "utensil", "utensils", "kitchenware", "bathroom", "plumbing",
                    "plumber", "electrician", "carpenter", "painter", "repair", "repairs", "renovation", "paint",
                    "hardware", "tools", "cleaning", "housekeeping", "maid", "cook", "servant", "pest control",
                    "water purifier", "ro", "wakefit", "sleepwell", "kurlon", "godrej", "voltas", "whirlpool",
                    "havells", "crompton", "bajaj", "ikea", "pepperfry", "urban ladder", "house help",
                    "domestic help", "domestic worker",
                 ]),
        Category(id: "pets", title: "Pets", symbol: "pawprint.fill", color: "brown",
                 keywords: [
                    "pet", "pets", "dog", "cat", "puppy", "kitten", "pet food", "dog food", "cat food", "vet",
                    "veterinary", "pet grooming", "boarding", "pet boarding", "litter", "leash", "collar", "aquarium",
                    "fish tank", "bird food", "pedigree", "whiskas", "drools",
                 ]),
        Category(id: "gifts", title: "Gifts & giving", symbol: "gift.fill", color: "red",
                 keywords: [
                    "gift", "gifts", "present", "donation", "donate", "charity", "ngo", "temple", "pooja", "puja",
                    "festival", "diwali", "holi", "birthday", "anniversary", "wedding", "marriage", "function",
                    "ceremony", "celebration", "tip", "tips", "baksheesh", "fundraiser", "crowdfunding",
                    "gift card",
                 ]),
        Category(id: "kids", title: "Kids", symbol: "figure.and.child.holdinghands", color: "mint",
                 keywords: [
                    "kid", "kids", "child", "children", "baby", "infant", "toddler", "daycare", "creche", "nanny",
                    "babysitter", "toy", "toys", "diaper", "diapers", "pampers", "baby food", "formula", "stroller",
                    "pram", "cradle", "kids clothes", "uniform", "hopscotch", "mothercare",
                 ]),
        fallback,
    ]

    static let defaultAccounts = ["Bank", "Credit card", "UPI", "Cash"]
}

enum SymbolCatalog {
    static let all = [
        "folder.fill", "house.fill", "sofa.fill", "building.2.fill", "airplane", "car.fill", "bus.fill", "tram.fill", "bicycle",
        "fuelpump.fill", "cart.fill", "bag.fill", "gift.fill", "fork.knife", "cup.and.saucer.fill", "wineglass.fill", "birthday.cake.fill",
        "figure.badminton", "figure.run", "dumbbell.fill", "soccerball", "cross.case.fill", "pills.fill", "heart.fill", "pawprint.fill",
        "bolt.fill", "wifi", "iphone", "tv.fill", "popcorn.fill", "gamecontroller.fill", "music.note", "headphones",
        "book.fill", "graduationcap.fill", "briefcase.fill", "laptopcomputer", "creditcard.fill", "banknote.fill", "indianrupeesign", "chart.line.uptrend.xyaxis",
        "arrow.triangle.2.circlepath", "scissors", "wrench.and.screwdriver.fill", "leaf.fill", "sun.max.fill", "star.fill", "camera.fill", "doc.plaintext",
        "figure.and.child.holdinghands", "teddybear.fill",
    ]
}
