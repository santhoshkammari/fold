import SwiftUI

struct AccountView: View {
    @Environment(FoldStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                LabeledContent("Buckets", value: "\(store.buckets.count)")
                LabeledContent("Expenses", value: "\(store.expenses.count)")
                LabeledContent("Total spent", value: store.grandTotal.inr)
            }
            .navigationTitle("Account")
        }
    }
}
