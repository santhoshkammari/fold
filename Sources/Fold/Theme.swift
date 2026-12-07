import SwiftUI

extension Color {
    static let foldBG = Color(.systemBackground)
    static let foldCard = Color(.secondarySystemBackground)
    static let foldBar = Color(.tertiarySystemFill)
    static let foldGreen = Color(red: 0.31, green: 0.66, blue: 0.54)
    static let foldOrange = Color(red: 0.88, green: 0.39, blue: 0.17)
    static let foldMuted = Color.secondary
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
    var tint: Color?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(tint).interactive(), in: .circle)
    }
}

struct PressableRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

struct Chip: View {
    let text: String
    var symbol: String?
    var filled = false

    var body: some View {
        HStack(spacing: 8) {
            if let symbol { Image(systemName: symbol) }
            Text(text).fontWeight(.semibold)
        }
        .font(.subheadline)
        .padding(.horizontal, 18).padding(.vertical, 12)
        .foregroundStyle(.primary)
        .glassEffect(.regular.tint(filled ? Color.foldOrange.opacity(0.7) : nil).interactive(), in: .capsule)
    }
}

extension Decimal {
    var doubleValue: Double { NSDecimalNumber(decimal: self).doubleValue }

    var inr: String {
        formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")))
    }
}

extension Double {
    var inr: String {
        formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")))
    }

    var inrCompact: String {
        formatted(.currency(code: "INR").locale(Locale(identifier: "en_IN")).notation(.compactName))
    }
}

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
