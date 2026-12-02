import SwiftUI

struct RootView: View {
    @Environment(FoldStore.self) private var store
    @State private var showingAdd = false

    var body: some View {
        TabView {
            BucketsView().tabItem { Label("Buckets", systemImage: "folder.fill") }
            ActivityView().tabItem { Label("Activity", systemImage: "list.bullet.rectangle") }
            ChartsView().tabItem { Label("Charts", systemImage: "chart.pie.fill") }
            AccountView().tabItem { Label("Account", systemImage: "person.crop.circle") }
        }
        .tint(.green)
        .overlay(alignment: .bottomTrailing) {
            Button { showingAdd = true } label: {
                Label("Add expense", systemImage: "plus.rectangle.on.rectangle")
                    .font(.headline)
                    .padding(.horizontal, 18).padding(.vertical, 14)
                    .background(.green, in: Capsule())
                    .foregroundStyle(.white)
            }
            .padding(.trailing, 16).padding(.bottom, 70)
        }
        .sheet(isPresented: $showingAdd) { ExpenseFormView(expense: nil, defaultBucket: nil) }
    }
}
