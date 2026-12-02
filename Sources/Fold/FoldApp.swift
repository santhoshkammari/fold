import SwiftUI

@main
struct FoldApp: App {
    @State private var store = FoldStore()
    @AppStorage("appearance") private var appearance = Appearance.system.rawValue

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(Appearance(rawValue: appearance)?.scheme)
        }
    }
}
