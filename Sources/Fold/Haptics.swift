import UIKit

/// One place for every tap, so the app feels the same everywhere.
@MainActor
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let notification = UINotificationFeedbackGenerator()
    private static let selection = UISelectionFeedbackGenerator()

    /// Opening a row, tapping a chip.
    static func tap() { light.impactOccurred(intensity: 0.8) }
    /// Deleting something.
    static func impact() { medium.impactOccurred() }
    /// Saved, imported.
    static func success() { notification.notificationOccurred(.success) }
    /// Import or export failed.
    static func warning() { notification.notificationOccurred(.warning) }
    /// Picking an option in a menu or picker.
    static func select() { selection.selectionChanged() }
}
