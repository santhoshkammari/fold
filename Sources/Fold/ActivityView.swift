import SwiftUI

struct ActivityView: View {
    @Environment(FoldStore.self) private var store

    var body: some View {
        NavigationStack {
            List(store.activity) { entry in
                VStack(alignment: .leading) {
                    Text(entry.text)
                    Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .overlay { if store.activity.isEmpty { ContentUnavailableView("No activity yet", systemImage: "clock") } }
            .navigationTitle("Activity")
        }
    }
}
