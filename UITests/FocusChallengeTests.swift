import XCTest

/// Ending focus on the phone goes through the challenge; "Keep focusing" leaves focus on.
/// The first start on a phone asks for Screen Time access; refused, focus starts at once.
@MainActor
final class FocusChallengeTests: XCTestCase {
    func testEndFocusShowsTheChallengeAndKeepFocusingKeepsFocus() throws {
        let app = XCUIApplication()
        app.launch()

        let start = app.buttons["Start focus"]
        XCTAssertTrue(start.waitForExistence(timeout: 15))
        sleep(3)   // the launch animation
        // The lock button is the whole circle, a full tap target.
        let lock = app.buttons["Locked apps"]
        XCTAssertTrue(lock.exists)
        XCTAssertGreaterThanOrEqual(lock.frame.width, 44)
        XCTAssertGreaterThanOrEqual(lock.frame.height, 44)
        start.tap()
        // The explanation before the first focus after installing.
        if app.alerts.buttons["Continue"].waitForExistence(timeout: 3) { app.alerts.buttons["Continue"].tap() }
        // The system's Screen Time prompt, only on the first start after installing.
        let dontAllow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons
            .matching(NSPredicate(format: "label BEGINSWITH 'Don' AND label ENDSWITH 'Allow'")).firstMatch
        if dontAllow.waitForExistence(timeout: 5) { dontAllow.tap() }

        let end = app.buttons["End focus"]
        XCTAssertTrue(end.waitForExistence(timeout: 15), "Focus did not start")
        end.tap()

        XCTAssertTrue(app.staticTexts["Connect 1 to 6"].waitForExistence(timeout: 5), "No challenge")
        XCTAssertTrue(app.buttons["Keep focusing"].exists)
        for number in 1 ... 6 { XCTAssertTrue(app.buttons["\(number)"].exists, "No circle \(number)") }
        // A tap is a lifted finger: the circle does not stay connected.
        app.buttons["1"].tap()
        XCTAssertEqual(app.buttons["1"].value as? String ?? "", "")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/wt-challenge.png"))
        app.buttons["Keep focusing"].tap()

        XCTAssertTrue(end.waitForExistence(timeout: 5), "Focus did not stay on")
        XCTAssertFalse(app.staticTexts["Connect 1 to 6"].exists)
        // Leaves focus off for the other tests: a stroke through six points cannot be drawn
        // from a test (a tap on a circle is a lifted finger and starts over).
        app.terminate()
        app.launchArguments = ["-endFocus"]
        app.launch()
        XCTAssertTrue(start.waitForExistence(timeout: 15), "Focus did not end")
    }
}
