import XCTest

/// The "+" beside each project heading in the one card: it opens that project's "new task" field.
@MainActor
func addButtons(in app: XCUIApplication) -> XCUIElementQuery {
    app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add task to'"))
}

/// Adding tasks on the phone: the end of the list must rest above the keyboard, the same
/// distance every time: after each new task, and when a project's "+" is tapped on a long list.
@MainActor
final class AddTaskKeyboardTests: XCTestCase {
    private var app: XCUIApplication { XCUIApplication() }

    private var field: XCUIElement {
        app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
    }

    private func gap() -> CGFloat {
        app.keyboards.firstMatch.frame.minY - field.frame.maxY
    }

    /// Run after the test below has left a long list behind (the simulator keeps the app's
    /// data), in a freshly booted simulator: typing in a test can leave the simulator without
    /// its software keyboard.
    func testFirstTapOnALongListLeavesTheSameGap() throws {
        app.launch()
        XCTAssertTrue(addButtons(in: app).firstMatch.waitForExistence(timeout: 15))
        sleep(3)   // the launch animation
        // The first project, which the test below has made long: its field opens under its tasks.
        addButtons(in: app).firstMatch.tap()
        // Where the field's lower edge is while the keyboard comes up: it should move once,
        // not in two steps.
        var path: [Int] = []
        for _ in 0 ..< 14 { path.append(Int(field.frame.maxY.rounded())) }
        print("FIELDPATH \(path)")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "The software keyboard did not come up")
        sleep(2)
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let first = gap()
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/wt-first.png"))
        print("FIRSTGAP \(first) keyboard \(app.keyboards.firstMatch.frame) field \(field.frame)")
        // The gap the test below keeps while adding (iPhone 17 Pro, Sections screen; it was 74
        // with the old Cards layout).
        XCTAssertEqual(first, 58, accuracy: 2, "The gap right after tapping a project's +")
    }

    func testFieldStaysTheSameDistanceAboveTheKeyboard() throws {
        app.launch()

        let add = addButtons(in: app).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        add.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "The software keyboard did not come up")

        // A list long enough to reach under the keyboard.
        var gaps: [CGFloat] = []
        for number in 1 ... 8 {
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.typeText("Task \(number)\n")
            sleep(1)   // the list settles
            gaps.append(gap())
        }

        print("GAPS \(gaps)")
        for value in gaps {
            XCTAssertGreaterThan(value, 0, "The field went under the keyboard: \(gaps)")
        }
        XCTAssertLessThanOrEqual((gaps.max() ?? 0) - (gaps.min() ?? 0), 2, "The gap changes while adding: \(gaps)")
    }
}

@MainActor
final class ScrollTests: XCTestCase {
    /// A list longer than the screen moves when it is dragged.
    func testListScrollsWhenDragged() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(addButtons(in: app).firstMatch.waitForExistence(timeout: 15))
        sleep(3)   // the launch animation
        let first = app.staticTexts.element(boundBy: 0)
        let before = first.frame.minY
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
        sleep(1)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/wt-scroll.png"))
        print("SCROLL before \(before) after \(first.frame.minY) label \(first.label)")
        XCTAssertNotEqual(before, first.frame.minY, accuracy: 20, "The list did not move")
    }
}
