import SwiftUI

extension Color {
    static let foldBG = Color(red: 0.122, green: 0.133, blue: 0.141)
    static let foldCard = Color(red: 0.17, green: 0.18, blue: 0.19)
    static let foldBar = Color(red: 0.24, green: 0.25, blue: 0.26)
    static let foldGreen = Color(red: 0.31, green: 0.66, blue: 0.54)
    static let foldOrange = Color(red: 0.88, green: 0.39, blue: 0.17)
    static let foldMuted = Color(white: 0.62)
}

struct BucketPalette {
    let top: Color
    let bottom: Color

    static let all: [BucketPalette] = [
        .init(top: Color(red: 0.55, green: 0.12, blue: 0.22), bottom: Color(red: 0.78, green: 0.38, blue: 0.48)),
        .init(top: Color(red: 0.18, green: 0.58, blue: 0.48), bottom: Color(red: 0.86, green: 0.40, blue: 0.16)),
        .init(top: Color(red: 0.16, green: 0.30, blue: 0.62), bottom: Color(red: 0.42, green: 0.62, blue: 0.90)),
        .init(top: Color(red: 0.38, green: 0.20, blue: 0.58), bottom: Color(red: 0.72, green: 0.45, blue: 0.82)),
        .init(top: Color(red: 0.70, green: 0.42, blue: 0.08), bottom: Color(red: 0.92, green: 0.72, blue: 0.30)),
        .init(top: Color(red: 0.10, green: 0.45, blue: 0.30), bottom: Color(red: 0.45, green: 0.78, blue: 0.55)),
    ]

    static func forName(_ name: String) -> BucketPalette {
        let sum = name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return all[sum % all.count]
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [top, bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct CircleIconButton: View {
    let symbol: String
    var fill: Color = Color.white.opacity(0.18)
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(fill, in: Circle())
        }
    }
}

struct Chip: View {
    let text: String
    var symbol: String?
    var filled = false

    var body: some View {
        HStack(spacing: 6) {
            if let symbol { Image(systemName: symbol) }
            Text(text).fontWeight(.semibold)
        }
        .font(.subheadline)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .foregroundStyle(.white)
        .background(filled ? Color.foldOrange : .clear, in: Capsule())
        .overlay(Capsule().stroke(filled ? .clear : Color.white.opacity(0.8), lineWidth: 1))
    }
}

extension Decimal {
    var inr: String {
        formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")))
    }
}
