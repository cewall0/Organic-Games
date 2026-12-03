//
//  OrganicGamesUITests.swift
//  Organic GamesUITests
//
//  Taps through the Plus upsells the way a free student would and saves a screenshot at each step.
//  Run in Xcode with ⌘U, or from Terminal (screenshots go to SHOT_DIR):
//    TEST_RUNNER_SHOT_DIR=~/Downloads/shots xcodebuild test -scheme "Organic Games" \
//      -destination 'platform=iOS Simulator,name=iPhone 17'
//
//  Launch arguments used (DEBUG builds only, see PlusStore and GameChoiceView):
//    -upsellDemo       show the upsells even where StoreKit can't confirm Plus is on sale
//    -openPaywall      open the paywall on launch
//    -<key> <value>    pins a saved setting for this run (e.g. a game's free round as unused)
//

import XCTest

final class OrganicGamesUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: Helpers

    /// A fresh launch as a free student, with every free round we test still unused and no rating prompt due.
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-upsellDemo",
                               "-freeRounds.ms-patterns", "0",
                               "-freeRounds.fischer-rs", "0",
                               "-completedGames", "1"] + extra
        app.launch()
        // The WallaceWay Software splash shows for ~2 s, then cross-fades into the home page
        Thread.sleep(forTimeInterval: 3.5)
        return app
    }

    /// Saves the screen to the test report, and to SHOT_DIR as a PNG when it's set.
    private func shot(_ app: XCUIApplication, _ name: String) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["SHOT_DIR"], !dir.isEmpty {
            let folder = URL(fileURLWithPath: (dir as NSString).expandingTildeInPath)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? screenshot.pngRepresentation.write(to: folder.appendingPathComponent("\(name).png"))
        }
    }

    private func button(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication, tries: Int = 6) {
        var n = 0
        while !element.isHittable && n < tries { app.swipeUp(); n += 1 }
    }

    // MARK: Tests

    /// The paywall from top to bottom: yearly first with the per-month line, the game list, Redeem a Code.
    func test1_PaywallTopToBottom() {
        let app = launch(["-openPaywall"])
        XCTAssertTrue(app.staticTexts["Organic Games Plus"].waitForExistence(timeout: 10))
        // Plans come from the App Store; give them a moment
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Best value'")).firstMatch
            .waitForExistence(timeout: 20), "the yearly plan should show its Best value line")
        shot(app, "01 Paywall, top")

        let list = button(app, containing: "Plus games")
        scrollTo(list, in: app)
        list.tap()
        app.swipeUp()
        shot(app, "02 Paywall, all Plus games opened")

        let redeem = app.buttons["Redeem a Code"]
        scrollTo(redeem, in: app)
        XCTAssertTrue(redeem.exists)
        XCTAssertTrue(app.buttons["Restore Purchases"].exists)
        shot(app, "03 Paywall, bottom")
    }

    /// The new home card opens the paywall.
    func test2_HomeCardOpensPaywall() {
        let app = launch()
        let card = button(app, containing: "Organic Games Plus")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "home card missing")
        scrollTo(card, in: app)
        shot(app, "04 Home, Plus card")
        card.tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))
        shot(app, "05 Home card, paywall")
    }

    /// A whole free round of Name That Pattern, then the end-of-round pitch and the paywall that speaks to the score.
    func test3_FreeRoundThenPaywall() {
        let app = launch()
        let topic = button(app, containing: "Spectroscopy")
        XCTAssertTrue(topic.waitForExistence(timeout: 10))
        topic.tap()
        button(app, containing: "Name That Pattern").tap()

        for _ in 0..<10 {
            let choice = app.buttons["Cl"]
            XCTAssertTrue(choice.waitForExistence(timeout: 10))
            choice.tap()
            let next = app.buttons["Next"].exists ? app.buttons["Next"] : app.buttons["Finish round"]
            XCTAssertTrue(next.waitForExistence(timeout: 5))
            next.tap()
        }

        let plans = app.buttons["See Plus plans"]
        XCTAssertTrue(plans.waitForExistence(timeout: 10), "free round summary should offer Plus")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'That was your free round'"))
            .firstMatch.exists)
        shot(app, "06 Free round over, pitch")

        plans.tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))
        shot(app, "07 Paywall after the free round")
    }

    /// The free R and S game ends (30 s timer) and offers the free round of Fischer R and S, which opens.
    func test4_FreeGameCrossSell() {
        let app = launch()
        let topic = button(app, containing: "Stereochemistry")
        XCTAssertTrue(topic.waitForExistence(timeout: 10))
        topic.tap()
        button(app, containing: "R & S Stereochemistry").tap()

        let timesUp = app.alerts.buttons["View Incorrect Guesses"]
        XCTAssertTrue(timesUp.waitForExistence(timeout: 60), "the timed round should end")
        timesUp.tap()

        let crossSell = button(app, containing: "Try a free round of Fischer R and S")
        XCTAssertTrue(crossSell.waitForExistence(timeout: 10), "results should invite a free Plus round")
        scrollTo(crossSell, in: app, tries: 2)
        shot(app, "08 R and S results, cross-sell")

        crossSell.tap()
        XCTAssertTrue(app.navigationBars.staticTexts["Fischer R and S"].waitForExistence(timeout: 10)
                      || app.staticTexts["Fischer R and S"].waitForExistence(timeout: 2))
        shot(app, "09 Fischer R and S free round")
    }
}
