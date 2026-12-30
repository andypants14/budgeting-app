import SwiftUI

@main
struct BudgetApp: App {
    var body: some Scene {
        WindowGroup {
            WebScreens()
                .ignoresSafeArea()
                .background(Color(.systemGroupedBackground))
        }
    }
}

private struct WebScreens: UIViewRepresentable {
    /// Made here, not in BudgetApp: a web view created before the app has finished launching crashes on the first tap.
    func makeCoordinator() -> ScreenHost { ScreenHost() }
    func makeUIView(context: Context) -> UIView { context.coordinator.webView }
    func updateUIView(_ view: UIView, context: Context) {}
}
