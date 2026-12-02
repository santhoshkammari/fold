import SwiftUI

struct RootView: View {
    @Environment(FoldStore.self) private var store
    @State private var form: FormRequest?

    struct FormRequest: Identifiable {
        let id = UUID()
        var scan = false
    }

    var body: some View {
        TabView {
            Tab("Buckets", systemImage: "folder.fill") {
                BucketsView(onAdd: { form = FormRequest(scan: $0) })
            }
            Tab("Activity", systemImage: "chart.line.uptrend.xyaxis") { ActivityView() }
            Tab("Charts", systemImage: "chart.pie.fill") { ChartsView() }
            Tab("Account", systemImage: "person.crop.circle.fill") { AccountView() }
        }
        .tint(.foldGreen)
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(item: $form) { ExpenseFormView(expense: nil, defaultBucketID: store.activeBucketID, startWithScan: $0.scan) }
        .preferredColorScheme(.dark)
    }
}

struct AddButtons: View {
    let onAdd: (Bool) -> Void

    var body: some View {
        GlassEffectContainer(spacing: 16) {
            VStack(alignment: .trailing, spacing: 16) {
                Button { onAdd(true) } label: {
                    Label("Scan receipt", systemImage: "camera.viewfinder")
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                }
                .buttonStyle(.glass)
                Button { onAdd(false) } label: {
                    Label("Add expense", systemImage: "doc.text.fill")
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                }
                .buttonStyle(.glassProminent)
                .tint(.foldGreen)
            }
        }
    }
}
