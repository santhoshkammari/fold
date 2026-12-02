import SwiftUI

@main
struct FoldApp: App {
    @State private var store = FoldStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
        }
    }
}
