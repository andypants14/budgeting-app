import XCTest

final class BudgetUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testBudgetIsSavedOnThePhone() {
        let app = launch()
        tap("Set limit", in: app)
        type("2000", in: app)
        expect("$2,000.00", in: app)
        tap("Add purchase", in: app)
        type("45.50", in: app, picture: "3-add")
        expect("$1,954.50", in: app)
        shoot(app, "1-home")

        tap("Options", in: app)
        tap("Lock screen widget", in: app)
        XCTAssertTrue(app.webViews.staticTexts["Pick Budget, choose a size, then tap Done."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.webViews.staticTexts
            .containing(NSPredicate(format: "label CONTAINS 'see your budget'")).firstMatch.exists, "the widget's folder is missing")

        app.terminate()
        app.launchArguments = []
        app.launch()
        expect("$1,954.50", in: app)

        tap("Options", in: app)
        shoot(app, "2-options")
        tap("Start a new month", in: app)
        tap("Start new month", in: app)
        expect("$2,000.00", in: app)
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

    /// Downloads the screens that are really published, as an older install would.
    @MainActor
    func testPublishedUpdateIsDownloaded() {
        let app = launch(arguments: ["-outdated"])
        tap("Set limit", in: app)
        type("2000", in: app)
        let notice = "An update is ready. Tap to use it."
        tap(notice, in: app)
        XCTAssertTrue(app.webViews.buttons[notice].waitForNonExistence(timeout: 20))
        expect("$2,000.00", in: app)
        tap("Options", in: app)
        tap("Check for updates", in: app)
        expect("You have the newest version.", in: app)
    }

    @MainActor
    private func launch(screens: String? = nil, arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-reset"] + arguments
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
    private func type(_ amount: String, in app: XCUIApplication, picture: String? = nil) {
        let field = app.webViews.textFields["Amount"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "no amount field. On screen: \(describe(app))")
        // The screen puts the cursor in the field itself, and scrolls while the keyboard slides in.
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "the keyboard didn't open")
        sleep(2)
        field.typeText(amount)
        // The page can report the last key a moment after it is typed.
        let typed = expectation(for: NSPredicate(format: "value == %@", amount), evaluatedWith: field)
        wait(for: [typed], timeout: 10)
        if let picture { shoot(app, picture) }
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
    private func expect(_ amount: String, in app: XCUIApplication) {
        XCTAssertTrue(app.webViews.staticTexts[amount].waitForExistence(timeout: 20), "no \(amount). On screen: \(describe(app))")
    }

    @MainActor
    private func shoot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
