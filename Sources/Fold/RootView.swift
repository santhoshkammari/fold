import SwiftUI

enum FoldTab: String, CaseIterable {
    case buckets = "Buckets", activity = "Activity", charts = "Charts", account = "Account"

    var symbol: String {
        switch self {
        case .buckets: "folder.fill"
        case .activity: "chart.line.uptrend.xyaxis"
        case .charts: "chart.pie.fill"
        case .account: "person.crop.circle.fill"
        }
    }
}

struct RootView: View {
    @Environment(FoldStore.self) private var store
    @State private var tab = FoldTab.buckets
    @State private var form: FormRequest?

    struct FormRequest: Identifiable {
        let id = UUID()
        var scan = false
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.foldBG.ignoresSafeArea()
            Group {
                switch tab {
                case .buckets: BucketsView()
                case .activity: ActivityView()
                case .charts: ChartsView()
                case .account: AccountView()
                }
            }
            if tab == .buckets {
                VStack(alignment: .trailing, spacing: 14) {
                    Button { form = FormRequest(scan: true) } label: {
                        Label("Scan receipt", systemImage: "camera.viewfinder")
                            .font(.title3.weight(.semibold))
                            .padding(.horizontal, 22).padding(.vertical, 16)
                            .background(.white, in: Capsule())
                            .foregroundStyle(.black)
                    }
                    Button { form = FormRequest() } label: {
                        Label("Add expense", systemImage: "doc.text.fill")
                            .font(.title3.weight(.semibold))
                            .padding(.horizontal, 22).padding(.vertical, 16)
                            .background(Color.foldGreen, in: Capsule())
                            .foregroundStyle(.white)
                    }
                }
                .padding(.trailing, 20).padding(.bottom, 12)
            }
        }
        .safeAreaInset(edge: .bottom) { TabBar(tab: $tab) }
        .sheet(item: $form) { ExpenseFormView(expense: nil, defaultBucketID: store.activeBucketID, startWithScan: $0.scan) }
        .preferredColorScheme(.dark)
    }
}

struct TabBar: View {
    @Binding var tab: FoldTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(FoldTab.allCases, id: \.self) { t in
                Button { tab = t } label: {
                    VStack(spacing: 4) {
                        Image(systemName: t.symbol).font(.system(size: 22))
                        Text(t.rawValue).font(.caption)
                    }
                    .foregroundStyle(tab == t ? .white : Color.foldMuted)
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(tab == t ? Color.black.opacity(0.45) : .clear, in: Capsule())
                }
            }
        }
        .padding(6)
        .background(Color.foldBar, in: Capsule())
        .padding(.horizontal, 14).padding(.bottom, 4)
    }
}
