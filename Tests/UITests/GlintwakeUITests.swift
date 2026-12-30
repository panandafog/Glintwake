import XCTest

@MainActor
final class GlintwakeUITests: XCTestCase {
    func testPrivacyAndSupportAreAccessibleInRussian() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
        XCTAssertTrue(app.buttons["help"].waitForExistence(timeout: 10))
        app.buttons["help"].tap()
        let privacy = app.buttons["privacy"]
        for _ in 0..<5 {
            if privacy.isHittable { break }
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(privacy.isHittable)
        privacy.tap()
        let policy = app.descendants(matching: .any).matching(identifier: "privacy-policy-link").firstMatch
        XCTAssertTrue(policy.waitForExistence(timeout: 5))
        XCTAssertEqual(policy.label, "Полная политика конфиденциальности")
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "support-link").firstMatch.exists)
        // Do not open a browser or send mail during the test.
    }

    func testScreenshotFixtureDoesNotOverwriteProgress() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 10))
        app.buttons["direction-2"].tap()
        XCTAssertTrue(app.buttons["undo"].isEnabled)
        app.terminate()
        app.launchArguments = ["--screenshot-scene=planning", "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "screen.planning").firstMatch.waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments = ["--ui-testing", "--keep-test-session", "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.buttons["undo"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["undo"].isEnabled)
        app.buttons["undo"].tap()
        XCTAssertFalse(app.buttons["undo"].isEnabled)
    }

    private func boardState(_ app: XCUIApplication, visibleCells: Int = 49) -> [String] {
        // Compare all semantic cells, independently of decorative SF Symbols and
        // the accessibility traversal order of the animated traveller overlay.
        let cells = app.descendants(matching: .any).matching(identifier: "board")
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Row "))
            .allElementsBoundByIndex.map(\.label).sorted()
        XCTAssertEqual(cells.count, visibleCells)
        return cells
    }

    func testAppearancePreservesMovesAndPersistsIndependently() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 10))
        app.buttons["direction-2"].tap()
        app.buttons["hint"].tap()
        let original = boardState(app)
        app.buttons["appearance"].tap()
        XCTAssertTrue(app.buttons["style-classic"].isSelected)
        XCTAssertTrue(app.buttons["theme-mint"].isSelected)
        app.buttons["style-prism"].tap()
        app.buttons["theme-ice"].tap()
        let right = app.segmentedControls["arrow-side"].buttons["Right"]
        if !right.isHittable { app.scrollViews.firstMatch.swipeUp() }
        right.tap()
        app.buttons["appearance-done"].tap()
        XCTAssertTrue(app.staticTexts["guidance"].label.contains("highlighted"))
        XCTAssertEqual(app.staticTexts["moves"].label, "2 moves left")
        let enlarged = boardState(app, visibleCells: 25)
        XCTAssertGreaterThan(app.buttons["direction-0"].frame.midX, app.buttons["undo"].frame.midX)

        app.terminate()
        app.launchArguments.append("--keep-test-session")
        app.launch()
        XCTAssertTrue(app.buttons["appearance"].waitForExistence(timeout: 10))
        XCTAssertEqual(boardState(app, visibleCells: 25), enlarged)
        XCTAssertGreaterThan(app.buttons["direction-0"].frame.midX, app.buttons["undo"].frame.midX)
        app.buttons["appearance"].tap()
        XCTAssertTrue(app.buttons["style-prism"].isSelected)
        XCTAssertTrue(app.buttons["theme-ice"].isSelected)
        let reset = app.buttons["appearance-reset"]
        if !reset.isHittable { app.scrollViews.firstMatch.swipeUp() }
        reset.tap()
        app.buttons["appearance-done"].tap()
        XCTAssertEqual(boardState(app), original)
        XCTAssertTrue(app.buttons["undo"].isEnabled)
    }

    func testAppearanceCombinationsInRussian() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--screenshot-scene=gameplay", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
        XCTAssertTrue(app.buttons["appearance"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["appearance"].label, "Оформление")
        for (style, theme) in [("prism", "mint"), ("orbit", "twilight"), ("blueprint", "sand"),
                               ("classic", "bloom"), ("prism", "ice"), ("orbit", "graphite")] {
            app.buttons["appearance"].tap()
            app.buttons["style-\(style)"].tap()
            let color = app.buttons["theme-\(theme)"]
            if !color.isHittable { app.scrollViews.firstMatch.swipeUp() }
            color.tap()
            XCTAssertTrue(color.isSelected)
            XCTAssertTrue(app.buttons["style-\(style)"].isSelected)
            if theme == "mint" || theme == "sand" { captureAppearance("appearance-picker-" + theme) }
            app.buttons["appearance-done"].tap()
            XCTAssertTrue(app.buttons["direction-0"].waitForExistence(timeout: 5))
            XCTAssertEqual(app.scrollViews.count, 0)
            XCTAssertTrue(app.staticTexts[style == "classic" ? "Лимит ходов: 7" : "Ещё 5 ходов"].exists)
            captureAppearance("\(style)-\(theme)")
        }
    }

    func testEnlargedBoardSwipeAndLandscapeResult() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        app.launch()
        XCTAssertTrue(app.buttons["appearance"].waitForExistence(timeout: 10))
        app.buttons["appearance"].tap()
        app.buttons["style-blueprint"].tap()
        app.buttons["theme-sand"].tap()
        app.buttons["appearance-done"].tap()
        let board = app.descendants(matching: .any)["board"].firstMatch
        let screen = app.windows.firstMatch
        if screen.frame.width >= 640 && screen.frame.height > screen.frame.width {
            // In a tall iPad window the controls belong below the full-width board.
            XCTAssertGreaterThan(app.buttons["direction-0"].frame.minY, screen.frame.height * 0.6)
        }
        let start = board.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
        let end = board.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertTrue(app.staticTexts["Ещё 2 хода"].waitForExistence(timeout: 3))

        XCUIDevice.shared.orientation = .landscapeLeft
        expectation(for: NSPredicate { _, _ in screen.frame.width > screen.frame.height }, evaluatedWith: screen)
        waitForExpectations(timeout: 5)
        for id in ["appearance", "audio-settings", "help", "direction-0", "direction-4", "hint", "undo", "restart"] {
            let element = app.buttons[id]
            XCTAssertTrue(element.isHittable && screen.frame.contains(element.frame), id)
            if id.hasPrefix("direction-") { assertDirectionSize(element.frame) }
        }
        app.buttons["direction-4"].tap()
        XCTAssertTrue(app.staticTexts["Последний ход"].waitForExistence(timeout: 3))
        captureAppearance("blueprint-landscape")
        app.buttons["direction-6"].tap()
        XCTAssertTrue(app.staticTexts["victory"].waitForExistence(timeout: 5))
        captureAppearance("blueprint-victory")
        app.buttons["undo"].tap()
        XCTAssertTrue(app.staticTexts["Последний ход"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.scrollViews.count, 0)
    }

    private func assertDirectionSize(_ frame: CGRect, file: StaticString = #filePath, line: UInt = #line) {
        // XCTest converts screen coordinates to points. A 56 pt edge can be 55.99999999999997.
        XCTAssertGreaterThanOrEqual(min(frame.width, frame.height), 56 - 0.000_001, file: file, line: line)
    }

    private func captureAppearance(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testRestartAfterExhaustionRestoresWholeBoard() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 10))
        let initial = boardState(app)
        for direction in [2, 6, 2] {
            let button = app.buttons["direction-\(direction)"]
            expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: button)
            waitForExpectations(timeout: 3)
            button.tap()
        }
        XCTAssertTrue(app.staticTexts["exhausted"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["result-action"].label, "Restart")
        app.buttons["result-action"].tap()
        XCTAssertFalse(app.buttons["undo"].isEnabled)
        XCTAssertFalse(app.staticTexts["exhausted"].exists)
        XCTAssertEqual(initial, boardState(app))
        app.terminate()
        app.launchArguments.append("--keep-test-session")
        app.launch()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["undo"].isEnabled)
        XCTAssertEqual(initial, boardState(app))
    }

    func testMoveBudgetFailureUndoAndOptimalCompletion() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 10))
        for direction in [2, 6, 2] {
            let button = app.buttons["direction-\(direction)"]
            expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: button)
            waitForExpectations(timeout: 3)
            button.tap()
        }
        XCTAssertTrue(app.staticTexts["exhausted"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["victory"].exists)
        XCTAssertFalse(app.buttons["hint"].isEnabled)
        app.terminate()
        app.launchArguments.append("--keep-test-session")
        app.launch()
        XCTAssertTrue(app.staticTexts["exhausted"].waitForExistence(timeout: 5))
        app.buttons["undo"].tap()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 3))
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["guidance"].label.contains("exceeds the limit"))
        app.buttons["undo"].tap()
        app.buttons["undo"].tap()
        for direction in [2, 4, 6] {
            let button = app.buttons["direction-\(direction)"]
            expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: button)
            waitForExpectations(timeout: 3)
            button.tap()
        }
        XCTAssertTrue(app.staticTexts["victory"].waitForExistence(timeout: 5))
        app.buttons["difficulty"].tap()
        XCTAssertTrue(app.buttons["mode-easy"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["mode-easy"].label.contains("Solved: 1"))
        app.buttons["Done"].tap()
        app.buttons["undo"].tap()
        app.buttons["direction-6"].tap()
        XCTAssertTrue(app.staticTexts["victory"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["victory"].waitForExistence(timeout: 5))
        app.buttons["difficulty"].tap()
        XCTAssertTrue(app.buttons["mode-easy"].label.contains("Solved: 1"))
    }

    func testDifficultySwitchAndSoundPreferencesPersist() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["audio-settings"].waitForExistence(timeout: 10))
        app.buttons["audio-settings"].tap()
        let ambience = app.switches["audio-ambience"]
        XCTAssertTrue(ambience.waitForExistence(timeout: 3))
        // SwiftUI exposes the entire Form row as a switch; tap its trailing control.
        ambience.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(ambience.value as? String, "0")
        XCTAssertEqual(app.switches["audio-effects"].value as? String, "1")
        app.buttons["Done"].tap()
        app.buttons["difficulty"].tap()
        app.buttons["mode-hard"].tap()
        expectation(for: NSPredicate(format: "label CONTAINS 'Hard' AND enabled == true"), evaluatedWith: app.buttons["difficulty"])
        waitForExpectations(timeout: 60)
        XCTAssertFalse(app.buttons["brake"].exists)
        let before = boardState(app)
        app.terminate()
        app.launchArguments.append("--keep-test-session")
        app.launch()
        XCTAssertTrue(app.buttons["difficulty"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["difficulty"].label.contains("Hard"))
        XCTAssertEqual(before, boardState(app))
        app.buttons["difficulty"].tap()
        for mode in ["easy", "medium", "hard"] { XCTAssertTrue(app.buttons["mode-\(mode)"].label.contains("Solved: 0")) }
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "Difficulty and counters"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.buttons["other-puzzle"].tap()
        expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: app.buttons["difficulty"])
        waitForExpectations(timeout: 60)
        XCTAssertTrue(app.buttons["difficulty"].label.contains("Hard"))
        app.buttons["audio-settings"].tap()
        XCTAssertEqual(app.switches["audio-ambience"].value as? String, "0")
        XCTAssertEqual(app.switches["audio-effects"].value as? String, "1")
    }

    func testFixedLayoutRussianLocalizationAndLandscape() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        defer { XCUIDevice.shared.orientation = .portrait }
        XCTAssertTrue(app.buttons["help"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["help"].label, "Как играть")
        XCTAssertTrue(app.staticTexts["Лимит ходов: 3"].exists)
        XCTAssertEqual(app.scrollViews.count, 0)
        let board = app.descendants(matching: .any)["board"].firstMatch
        let original = board.frame
        app.buttons["direction-2"].tap()
        let start = board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
        let end = board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertEqual(board.frame, original)
        XCTAssertTrue(app.buttons["undo"].isEnabled)
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            let screen = app.windows.firstMatch
            expectation(for: NSPredicate { _, _ in
                orientation == .portrait ? screen.frame.height > screen.frame.width : screen.frame.width > screen.frame.height
            }, evaluatedWith: screen)
            waitForExpectations(timeout: 5)
            for id in ["help", "direction-0", "direction-4", "hint", "undo", "restart"] {
                let element = app.buttons[id]
                XCTAssertTrue(element.isHittable, "Control offscreen: \(id)")
                if id.hasPrefix("direction-") { assertDirectionSize(element.frame) }
                XCTAssertTrue(screen.frame.contains(element.frame), "Clipped: \(id)")
            }
            XCTAssertTrue(screen.frame.contains(board.frame))
            XCTAssertEqual(app.scrollViews.count, 0)
            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = orientation == .portrait ? "Russian portrait" : "Russian landscape"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    func testSwipeAndSessionRestoration() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let board = app.descendants(matching: .any)["board"].firstMatch
        XCTAssertTrue(board.waitForExistence(timeout: 10))
        let start = board.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.3))
        let end = board.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.3))
        start.press(forDuration: 0.05, thenDragTo: end)
        XCTAssertTrue(app.buttons["undo"].isEnabled)
        app.terminate()
        app.launchArguments.append("--keep-test-session")
        app.launch()
        XCTAssertTrue(app.buttons["undo"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["undo"].isEnabled)
        app.buttons["undo"].tap()
        XCTAssertFalse(app.buttons["undo"].isEnabled)
    }

    func testFirstRouteUndoHintVictoryAndNext() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 10))
        app.buttons["direction-2"].tap()
        app.buttons["undo"].tap()
        XCTAssertFalse(app.buttons["undo"].isEnabled)
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["guidance"].label.contains("highlighted"))
        for direction in [2, 4, 6] {
            let button = app.buttons["direction-\(direction)"]
            let ready = NSPredicate(format: "enabled == true")
            expectation(for: ready, evaluatedWith: button)
            waitForExpectations(timeout: 3)
            button.tap()
        }
        XCTAssertTrue(app.staticTexts["victory"].waitForExistence(timeout: 5))
        app.buttons["result-action"].tap()
        XCTAssertTrue(app.buttons["direction-2"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["difficulty"].label.contains("Easy"))
        app.buttons["difficulty"].tap()
        XCTAssertTrue(app.buttons["mode-easy"].label.contains("Solved: 1"))
        app.buttons["mode-medium"].tap()
        expectation(for: NSPredicate(format: "label CONTAINS 'Medium' AND enabled == true"), evaluatedWith: app.buttons["difficulty"])
        waitForExpectations(timeout: 30)
        XCTAssertFalse(app.buttons["brake"].exists)
        app.buttons["hint"].tap()
        XCTAssertTrue(app.staticTexts["guidance"].exists)
    }
}
