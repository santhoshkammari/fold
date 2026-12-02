import SwiftUI

struct AccountView: View {
    @Environment(FoldStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Account").font(.largeTitle.bold())
                    stat("Buckets", "\(store.buckets.count)", "folder.fill")
                    stat("Expenses", "\(store.expenses.count)", "doc.text.fill")
                    stat("Total spent", store.grandTotal.inr, "indianrupeesign")
                }
                .padding(20)
            }
            .background(Color.foldBG)
        }
    }

    private func stat(_ label: String, _ value: String, _ symbol: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.title3).frame(width: 44, height: 44).background(Color.foldCard, in: Circle())
            Text(label)
            Spacer()
            Text(value).foregroundStyle(Color.foldOrange).fontWeight(.semibold)
        }
    }
}
