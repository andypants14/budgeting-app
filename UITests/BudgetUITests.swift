import XCTest

final class BudgetUITests: XCTestCase {
    @MainActor
    func testSetLimitThenSpend() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-reset"]
        app.launch()

        app.buttons["Set limit"].tap()
        type("2000", in: app)
        XCTAssertTrue(left("$2,000.00", in: app))

        app.buttons["Add purchase"].tap()
        type("45.50", in: app)
        XCTAssertTrue(left("$1,954.50", in: app))
        shoot(app, "1-home")

        app.buttons["Options"].tap()
        app.buttons["Lock screen widget"].tap()
        let preview = app.descendants(matching: .any)["widgetPreview"]
        XCTAssertTrue(preview.waitForExistence(timeout: 10))
        XCTAssertTrue(preview.label.contains("$1,954.50"), "the shared folder has the wrong amount: \(preview.label)")
        shoot(app, "2-widget")
        app.buttons["Done"].tap()

        // Everything is still there after the app is closed and opened again.
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(left("$1,954.50", in: app))
    }

    @MainActor
    private func type(_ amount: String, in app: XCUIApplication) {
        let field = app.textFields["amount"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(amount)
        app.buttons["Save"].tap()
    }

    @MainActor
    private func left(_ amount: String, in app: XCUIApplication) -> Bool {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'amountLeft' AND label == %@", amount))
            .firstMatch.waitForExistence(timeout: 15)
    }

    @MainActor
    private func shoot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
