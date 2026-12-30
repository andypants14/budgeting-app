import XCTest

final class BudgetUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testBudgetIsSavedOnThePhone() {
        let app = launch()
        tap("Set limit", in: app)
        type("2000", in: app)
        XCTAssertTrue(shows("$2,000.00", in: app))
        tap("Add purchase", in: app)
        type("45.50", in: app)
        XCTAssertTrue(shows("$1,954.50", in: app))
        shoot(app, "1-home")

        tap("Options", in: app)
        tap("Lock screen widget", in: app)
        XCTAssertTrue(app.webViews.staticTexts["Pick Budget, choose a size, then tap Done."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.webViews.staticTexts
            .containing(NSPredicate(format: "label CONTAINS 'see your budget'")).firstMatch.exists, "the widget's folder is missing")

        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(shows("$1,954.50", in: app))

        tap("Options", in: app)
        shoot(app, "2-options")
        tap("Start a new month", in: app)
        tap("Start new month", in: app)
        XCTAssertTrue(shows("$2,000.00", in: app))
    }

    /// A broken update must not lock the user out.
    @MainActor
    func testBrokenUpdateFallsBack() {
        let app = launch(screens: "<html><head></head><body>broken</body></html>")
        XCTAssertTrue(app.webViews.buttons["Set limit"].waitForExistence(timeout: 40))
    }

    /// A working update is used, and it can't reach the internet.
    @MainActor
    func testUpdateIsShownButKeptOffline() {
        let app = launch(screens: """
        <html><head></head><body><p id="p">updated</p><img id="i"><script>
        const native = (op) => webkit.messageHandlers.budget.postMessage({ op });
        (async () => {
          await native("load");
          let result = "offline";
          try { await fetch("https://github.com/", { mode: "no-cors" }); result = "online"; } catch {}
          try { location.href = "https://github.com/"; } catch {}
          await native("ready");
          setTimeout(() => { p.textContent = "updated and " + result; }, 3000);
        })();
        </script></body></html>
        """)
        XCTAssertTrue(app.webViews.staticTexts["updated and offline"].waitForExistence(timeout: 30))
    }

    @MainActor
    private func launch(screens: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-reset"]
        if let screens {
            app.launchEnvironment["TEST_SCREENS"] = screens.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
        }
        app.launch()
        return app
    }

    @MainActor
    private func tap(_ name: String, in app: XCUIApplication) {
        let button = app.webViews.buttons[name]
        XCTAssertTrue(button.waitForExistence(timeout: 20), "no \(name) button")
        button.tap()
    }

    @MainActor
    private func type(_ amount: String, in app: XCUIApplication) {
        let field = app.webViews.textFields.firstMatch // the amount is always the first field
        XCTAssertTrue(field.waitForExistence(timeout: 10), "no amount field. On screen: \(describe(app))")
        field.tap()
        field.typeText(amount)
        tap("Save", in: app)
    }

    /// What is on screen, for failure messages.
    @MainActor
    private func describe(_ app: XCUIApplication) -> String {
        func walk(_ item: any XCUIElementSnapshot) -> [String] {
            let own = item.label.isEmpty && item.children.count > 0 ? [] : ["\(item.elementType.rawValue) '\(item.label)' \(item.frame)"]
            return own + item.children.flatMap(walk)
        }
        do {
            return walk(try app.snapshot()).joined(separator: "; ")
        } catch {
            let image = XCUIScreen.main.screenshot().image
            let size = CGSize(width: 200, height: 200 * image.size.height / image.size.width)
            let small = UIGraphicsImageRenderer(size: size).jpegData(withCompressionQuality: 0.4) { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
            return "state \(app.state.rawValue), \(error), JPEG \(small.base64EncodedString())"
        }
    }

    @MainActor
    private func shows(_ amount: String, in app: XCUIApplication) -> Bool {
        app.webViews.staticTexts[amount].waitForExistence(timeout: 20)
    }

    @MainActor
    private func shoot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
