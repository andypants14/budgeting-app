import UIKit
import WebKit
import WidgetKit

/// Shows the screens, which are a web page stored on the phone, and does what they can't do themselves.
/// The page is cut off from the internet, so even a bad update can't send the budget anywhere.
@MainActor
final class ScreenHost: NSObject {
    /// Raise this when the messages below change in a way older installs can't handle.
    static let bridgeVersion = 1

    let webView: WKWebView
    private let library: ScreenLibrary
    private let budget = BudgetFile(folder: .applicationSupportDirectory)
    private var showing: ScreenPackage?
    private var isReady = false
    private var allowsLoad = false
    private var lastCheck = Date.distantPast
    private var watchdog: Task<Void, Never>?

    override init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-reset") {
            try? FileManager.default.removeItem(at: .applicationSupportDirectory)
            UserDefaults.standard.removeObject(forKey: "badScreenVersion")
        }
        #endif
        let url = Bundle.main.url(forResource: "screens", withExtension: "json")!
        var bundled = try! JSONDecoder().decode(ScreenPackage.self, from: Data(contentsOf: url))
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-outdated") { bundled.version = 1 }
        #endif
        library = ScreenLibrary(folder: .applicationSupportDirectory.appending(path: "screens"), bundled: bundled)

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        configuration.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "budget")
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        #if DEBUG
        if let test = ProcessInfo.processInfo.environment["TEST_SCREENS"], let html = test.removingPercentEncoding {
            try? library.add(ScreenPackage(version: .max, needs: 1, html: html))
        }
        #endif
        NotificationCenter.default.addObserver(
            self, selector: #selector(becameActive), name: UIApplication.didBecomeActiveNotification, object: nil)
        Task { await start() }
    }

    private func start() async {
        // Blocks every request the page could make. Without the block, nothing is shown.
        let rules = #"[{"trigger":{"url-filter":".*"},"action":{"type":"block"}}]"#
        guard let list = try? await WKContentRuleListStore.default()
            .compileContentRuleList(forIdentifier: "offline", encodedContentRuleList: rules) else { return }
        webView.configuration.userContentController.add(list)
        show(library.best())
        becameActive() // The notification may have come before this object existed.
    }

    private func show(_ package: ScreenPackage) {
        showing = package
        isReady = false
        allowsLoad = true
        budget.backUp(before: package.version)
        let policy = "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:"
        let html = package.html.replacingOccurrences(
            of: "<head>", with: "<head><meta http-equiv=\"Content-Security-Policy\" content=\"\(policy)\">")
        webView.loadHTMLString(html, baseURL: nil)

        watchdog?.cancel()
        watchdog = Task { [weak self] in
            // Time in the background doesn't count, because the page may be paused there.
            var seconds = 0
            while seconds < 8 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self, !self.isReady else { return }
                if UIApplication.shared.applicationState == .active { seconds += 1 }
            }
            self?.fallBack()
        }
    }

    /// Goes back to the previous version when a new one doesn't start.
    private func fallBack() {
        guard let showing, library.markBroken(showing) else { return }
        show(library.best())
    }

    @objc private func becameActive() {
        guard Date.now.timeIntervalSince(lastCheck) > 60 else { return }
        Task { _ = await checkForUpdate() }
    }

    private func checkForUpdate() async -> String {
        lastCheck = .now
        guard let latest = try? await ScreenDownload.latest() else { return "failed" }
        if latest.needs > Self.bridgeVersion { return "needsInstall" }
        do {
            if library.isWanted(latest) { try library.add(latest) }
        } catch {
            return "failed"
        }
        guard let showing, library.best().version > showing.version else { return "current" }
        if isReady { _ = try? await webView.evaluateJavaScript("window.budgetUpdateReady?.(); null") }
        return "ready"
    }

    private func reply(to message: [String: Any]) async throws -> Any? {
        switch message["op"] as? String {
        case "load":
            var answer: [String: Any] = ["version": showing?.version ?? 0, "widgetWorks": WidgetStore.isReachable]
            if let data = try budget.load() { answer["data"] = data }
            return answer
        case "save":
            guard let data = message["data"] as? String else { throw CocoaError(.coderInvalidValue) }
            try budget.save(data)
            var text: WidgetText?
            if let widget = message["widget"] as? [String: Any] {
                text = try JSONDecoder().decode(WidgetText.self, from: JSONSerialization.data(withJSONObject: widget))
            }
            let saved = WidgetStore.save(text)
            WidgetCenter.shared.reloadAllTimelines()
            return ["widgetWorks": saved]
        case "ready":
            isReady = true
            if let showing {
                library.markWorking(showing)
                if library.best().version > showing.version {
                    _ = try? await webView.evaluateJavaScript("window.budgetUpdateReady?.(); null")
                }
            }
            return nil
        case "checkForUpdate":
            return ["status": await checkForUpdate()]
        case "applyUpdate":
            show(library.best())
            return nil
        case "ask":
            UIPasteboard.general.string = message["text"] as? String
            // The project's chat. Only its owner can open it.
            await UIApplication.shared.open(URL(string: "https://claude.ai/code/project/chan_011uB9VqA34JsXjiYx4iVCgG")!)
            return nil
        default:
            throw CocoaError(.featureUnsupported)
        }
    }
}

extension ScreenHost: WKScriptMessageHandlerWithReply {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage)
        async -> (Any?, String?) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any] else { return (nil, "refused") }
        do { return (try await reply(to: body) ?? NSNull(), nil) } catch { return (nil, error.localizedDescription) }
    }
}

extension ScreenHost: WKNavigationDelegate {
    /// Only the app itself may load a page; links and redirects go nowhere.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        defer { allowsLoad = false }
        return allowsLoad && action.request.url?.absoluteString == "about:blank" ? .allow : .cancel
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if let showing { show(showing) }
    }
}
