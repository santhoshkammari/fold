import SwiftUI

struct ActivityView: View {
    @Environment(FoldStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Activity").font(.largeTitle.bold())
                    ForEach(store.activity) { entry in
                        HStack(spacing: 14) {
                            Image(systemName: "clock.arrow.circlepath").font(.title3)
                                .frame(width: 44, height: 44).background(Color.foldCard, in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(entry.text)
                                Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption).foregroundStyle(Color.foldMuted)
                            }
                        }
                        .transition(.opacity.combined(with: .offset(y: -8)))
                    }
                    if store.activity.isEmpty {
                        Text("No activity yet").foregroundStyle(Color.foldMuted).frame(maxWidth: .infinity).padding(.top, 60)
                    }
                    Color.clear.frame(height: 100)
                }
                .animation(.snappy, value: store.activity.count)
                .padding(20)
            }
            .background(Color.foldBG)
        }
    }
}
