import XCTest

/// On a real phone only (the simulator has no Screen Time): in focus a locked app shows Worktide's
/// shield, "Back to work" posts a notification, and the notification opens Worktide.
/// Needs Screen Time allowed for Worktide and `lockedApp` among the apps chosen with the lock
/// button. Adds no tasks; ends focus at the end.
@MainActor
final class ShieldOnDeviceTests: XCTestCase {
    /// An app chosen in the lock list; `LOCKED_APP` in the scheme's environment overrides it.
    private let lockedApp = ProcessInfo.processInfo.environment["LOCKED_APP"] ?? "com.spotify.client"
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func testLockedAppShowsTheShieldAndBackToWorkLeadsToWorktide() throws {
        #if targetEnvironment(simulator)
        throw XCTSkip("Screen Time locks only on a real phone")
        #else
        let app = XCUIApplication()
        // Starts out of focus, whatever the phone was in.
        app.launchArguments = ["-endFocus"]
        app.launch()
        let start = app.buttons["Start focus"]
        XCTAssertTrue(start.waitForExistence(timeout: 15))
        let lock = app.buttons["Locked apps"]
        XCTAssertTrue(lock.waitForExistence(timeout: 5))
        let chosen = lock.value as? String ?? ""
        guard chosen.hasSuffix("chosen"), chosen != "None chosen" else {
            throw XCTSkip("Lock list is \"\(chosen)\": allow Screen Time and choose apps first")
        }
        addTeardownBlock { @MainActor in
            // Ends focus, so the phone and the Mac are left as they were.
            let app = XCUIApplication()
            app.terminate()
            app.launchArguments = ["-endFocus"]
            app.launch()
            XCTAssertTrue(app.buttons["Start focus"].waitForExistence(timeout: 15), "Focus did not end")
        }

        sleep(3)   // the launch animation
        start.tap()
        // The explanation before the first focus on this phone.
        if app.alerts.buttons["Continue"].waitForExistence(timeout: 3) { app.alerts.buttons["Continue"].tap() }
        allowNotificationsIfAsked()
        XCTAssertTrue(app.buttons["End focus"].waitForExistence(timeout: 15), "Focus did not start")
        sleep(2)   // the lock is set

        // The locked app: iOS draws Worktide's shield over it.
        let locked = XCUIApplication(bundleIdentifier: lockedApp)
        locked.activate()
        let title = shieldElement(locked, "You’re in focus")
        XCTAssertTrue(title.waitForExistence(timeout: 10), "No shield over \(lockedApp): is it in the lock list?")
        XCTAssertTrue(shieldElement(locked, "Open Worktide to end it.").exists)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: NSTemporaryDirectory() + "wt-shield.png"))

        // "Back to work": the app closes and the notification arrives.
        let back = locked.buttons["Back to work"].exists ? locked.buttons["Back to work"].firstMatch : springboard.buttons["Back to work"].firstMatch
        back.tap()
        let banner = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Tap to get back to your plan'")).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: 10), "No notification: are notifications allowed for Worktide?")
        banner.tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), "The notification did not open Worktide")
        XCTAssertTrue(app.buttons["End focus"].waitForExistence(timeout: 5))
        #endif
    }

    /// The shield's texts, in the locked app or drawn by SpringBoard.
    private func shieldElement(_ app: XCUIApplication, _ text: String) -> XCUIElement {
        let inApp = app.staticTexts[text]
        return inApp.exists ? inApp : springboard.staticTexts[text]
    }

    /// iOS asks once whether Worktide may send notifications.
    private func allowNotificationsIfAsked() {
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 4) { allow.tap() }
    }
}
