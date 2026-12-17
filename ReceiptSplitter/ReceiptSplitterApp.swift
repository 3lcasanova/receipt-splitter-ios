import SwiftUI

@main
struct ReceiptSplitterApp: App {
    @StateObject private var store = ReceiptStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: ReceiptStore

    var body: some View {
        NavigationStack(path: $store.path) {
            StartView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .people:
                        PeopleView()
                    case .items:
                        ItemsView()
                    case .totals:
                        TotalsView()
                    }
                }
        }
    }
}
