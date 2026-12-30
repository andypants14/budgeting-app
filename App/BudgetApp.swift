import SwiftUI

@main
struct BudgetApp: App {
    @State private var host = ScreenHost()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            WebScreens(host: host)
                .ignoresSafeArea()
                .background(Color(.systemGroupedBackground))
                .onChange(of: scenePhase, initial: true) { _, phase in
                    if phase == .active { Task { await host.becameActive() } }
                }
        }
    }
}

private struct WebScreens: UIViewRepresentable {
    let host: ScreenHost
    func makeUIView(context: Context) -> UIView { host.webView }
    func updateUIView(_ view: UIView, context: Context) {}
}
