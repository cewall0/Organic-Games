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
                               "-freeRounds.nmr-count", "0", "-freeRounds.nmr-shift", "0", "-freeRounds.nmr-c13", "0", "-freeRounds.nmr-dept", "0",
                               "-completedGames", "1", "-rsIntroSeen", "0"] + extra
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
        // not the home screen's "Continue, <last game>" card, which can hold the same word ("Triangle Reactions")
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND NOT (label BEGINSWITH 'Continue')", text)).firstMatch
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
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'That was this week'"))
            .firstMatch.exists)
        shot(app, "06 Free round over, pitch")

        plans.tap()
        XCTAssertTrue(app.buttons["Close"].waitForExistence(timeout: 10))
        shot(app, "07 Paywall after the free round")
    }

    // MARK: Ch. 12 NMR

    private func openNMR(_ app: XCUIApplication, _ game: String) {
        let topic = button(app, containing: "Spectroscopy")
        XCTAssertTrue(topic.waitForExistence(timeout: 10))
        topic.tap()
        let row = button(app, containing: game)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app)
        row.tap()
    }

    func test5_CountTheSignals() {
        let app = launch()
        let topic = button(app, containing: "Spectroscopy"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Count the Signals"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app)
        shot(app, "10 Spectroscopy with the NMR games")
        row.tap()
        XCTAssertTrue(app.staticTexts["How many ¹³C NMR signals?"].waitForExistence(timeout: 10)
                      || app.staticTexts["How many ¹H NMR signals?"].exists)
        shot(app, "11 Count the Signals, question")
        // Answer 2 (often wrong) to see the explanation
        if app.staticTexts["How many ¹H NMR signals?"].exists { app.buttons["2 signals"].firstMatch.tap() }
        let twos = app.buttons.matching(identifier: "2 signals")
        twos.element(boundBy: twos.count - 1).tap()
        sleep(1)
        shot(app, "12 Count the Signals, answered")
    }

    func test6_ChemicalShifts() {
        let app = launch()
        openNMR(app, "¹H Chemical Shifts")
        let tile = app.images.containing(NSPredicate(format: "label CONTAINS 'circled'")).firstMatch
        let arrow = app.otherElements["shiftArrow"].exists ? app.otherElements["shiftArrow"] : app.descendants(matching: .any)["shiftArrow"]
        let target = app.buttons.containing(NSPredicate(format: "label BEGINSWITH '3–4.3 ppm'")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 10)); XCTAssertTrue(target.exists)
        shot(app, "13 Chemical Shifts, question")
        XCTAssertTrue(arrow.exists, "the arrow handle should be there")
        arrow.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.3, thenDragTo: target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Right' OR label BEGINSWITH 'These H'")).firstMatch
            .waitForExistence(timeout: 5), "dragging the arrow onto a bar should answer")
        shot(app, "14 Chemical Shifts, dropped on 3–4.3")
    }

    func test7_DEPT() {
        let app = launch()
        openNMR(app, "DEPT")
        let ch2 = app.buttons["CH₂"]
        XCTAssertTrue(ch2.waitForExistence(timeout: 10))
        shot(app, "15 DEPT, question")
        ch2.tap()
        sleep(1)
        shot(app, "16 DEPT, answered CH₂")
    }

    /// ¹³C Chemical Shifts: four bars on a 220–0 line; dragging the arrow onto one answers
    func test9_CarbonShifts() {
        let app = launch()
        openNMR(app, "¹³C Chemical Shifts")
        let arrow = app.descendants(matching: .any)["shiftArrow"]
        let target = app.buttons.containing(NSPredicate(format: "label BEGINSWITH 'over 150 ppm'")).firstMatch
        XCTAssertTrue(arrow.waitForExistence(timeout: 10)); XCTAssertTrue(target.exists)
        XCTAssertEqual(app.buttons.containing(NSPredicate(format: "label ENDSWITH 'ppm bar'")).count, 4, "four ¹³C bars")
        shot(app, "18 Carbon Shifts, question")
        arrow.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.3, thenDragTo: target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Right' OR label BEGINSWITH 'This carbon'")).firstMatch
            .waitForExistence(timeout: 5), "dragging the arrow onto a bar should answer")
        shot(app, "19 Carbon Shifts, dropped on over 150")
    }

    /// Which Mechanism?: after the mechanism, six clue buttons, with strong and weak nucleophile/base separate
    func test10_MechanismClues() {
        let app = launch(["-freeRounds.mechanism", "0"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let game = button(app, containing: "Which Mechanism?"); XCTAssertTrue(game.waitForExistence(timeout: 5)); scrollTo(game, in: app); game.tap()
        let e1 = app.buttons["E1"]; XCTAssertTrue(e1.waitForExistence(timeout: 10)); e1.tap()
        let weak = button(app, containing: "Weak nucleophile or base")
        XCTAssertTrue(weak.waitForExistence(timeout: 5), "weak base should be its own clue")
        XCTAssertTrue(button(app, containing: "Strong nucleophile or base").exists)
        shot(app, "20 Which Mechanism, clue buttons")
        weak.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Also deciding' OR label BEGINSWITH 'Deciding clues'")).firstMatch
            .waitForExistence(timeout: 5), "the other deciding clues should be listed")
        shot(app, "21 Which Mechanism, clue answered")
    }

    /// Leaving partway doesn't save the free round: one answer, back out, and the game is locked on return
    func test11_LeavingEarlyUsesFreeRound() {
        let app = launch(["-clearFreeRound", "mechanism"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let game = button(app, containing: "Which Mechanism?"); XCTAssertTrue(game.waitForExistence(timeout: 5)); scrollTo(game, in: app); game.tap()
        let e1 = app.buttons["E1"]; XCTAssertTrue(e1.waitForExistence(timeout: 10), "a fresh free round should start"); e1.tap()
        XCTAssertTrue(app.staticTexts["Which clue decided it?"].waitForExistence(timeout: 5), "the answer should register")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(game.waitForExistence(timeout: 5)); game.tap()
        let back = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Your next free round:'")).firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 10), "one answer should use the week's free round")
        shot(app, "22 Left early, locked")
    }

    /// A Plus game whose free round was used: locked, and it says when the free round comes back
    func test8_LockedSaysWhenFreeRoundReturns() {
        let app = launch(["-freeRounds.ir-spectra", "1"])
        openNMR(app, "Name That Spectrum")
        let back = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Your next free round:'")).firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 10), "a locked game should say when its free round returns")
        shot(app, "17 Locked game, next free round date")
    }

    // MARK: App Store screenshots

    /// Raw screens for the App Store listing, as a subscriber (no ads, no locks). Runs only when asked:
    /// TEST_RUNNER_SHOT_SET=appstore TEST_RUNNER_SHOT_DIR=... xcodebuild test -only-testing:.../testZ_AppStoreScreens
    func testZ_AppStoreScreens() throws {
        guard ProcessInfo.processInfo.environment["SHOT_SET"] == "appstore" else { throw XCTSkip("App Store screenshots only on request") }
        let app = XCUIApplication()
        app.launchArguments = ["-plusDemo", "-completedGames", "1", "-firstItem", ProcessInfo.processInfo.environment["FIRST_ITEM"] ?? ""]
        app.launch()
        Thread.sleep(forTimeInterval: 3.5)
        shot(app, "as1 home")
        func open(_ topic: String, _ game: String, _ name: String, ready: XCUIElement) {
            let t = button(app, containing: topic); XCTAssertTrue(t.waitForExistence(timeout: 10)); t.tap()
            let g = button(app, containing: game); XCTAssertTrue(g.waitForExistence(timeout: 5)); scrollTo(g, in: app); g.tap()
            _ = ready.waitForExistence(timeout: 10)
            Thread.sleep(forTimeInterval: 1)
            shot(app, name)
            app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6)   // back to the topic
            app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6)   // back home
        }
        // ¹H Chemical Shifts, just after a right answer (butanal's aldehyde H on the 9–10 bar; the round moves on after 1.2 s)
        do {
            let t = button(app, containing: "Spectroscopy"); XCTAssertTrue(t.waitForExistence(timeout: 10)); t.tap()
            let g = button(app, containing: "¹H Chemical Shifts"); scrollTo(g, in: app); g.tap()
            let bar = app.buttons.containing(NSPredicate(format: "label BEGINSWITH '9–10 ppm'")).firstMatch
            XCTAssertTrue(bar.waitForExistence(timeout: 10)); Thread.sleep(forTimeInterval: 0.8)
            bar.tap(); Thread.sleep(forTimeInterval: 0.45)
            shot(app, "as2 chemical shifts")
            app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6)
            app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6)
        }
        open("Spectroscopy", "Count the Signals", "as3 count the signals", ready: app.buttons["2 signals"])
        open("Spectroscopy", "DEPT", "as4 dept", ready: app.buttons["CH₂"])
        open("Reactions", "Which Mechanism?", "as5 which mechanism", ready: app.staticTexts["1 of 10"])
        open("Stereochemistry", "Chiral or Achiral?", "as6 chiral", ready: app.buttons["Chiral"])
        open("Spectroscopy", "Name That Spectrum", "as7 ir", ready: app.staticTexts["1 of 10"])
    }

    /// The free R and S game ends (30 s timer) and offers the free round of Fischer R and S, which opens.
    /// Build the Product (Br₂): drag Br down on the methyl carbon and down on the other carbon (cis, wrong face),
    /// get the syn/anti hint, then fix it by tapping and get it right
    func test12_BuildTheProduct() {
        let app = launch(["-freeRounds.build-alkene", "0", "-firstItem", "r08"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Build the Product"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app)
        shot(app, "30 Reactions with Build the Product")
        row.tap()
        let br = app.buttons["bromine"]
        XCTAssertTrue(br.waitForExistence(timeout: 10))
        shot(app, "31 Build, Br2 question")
        let c1Down = app.buttons["methyl carbon, down: empty"]
        let c2Down = app.buttons["other carbon, down: empty"]
        br.press(forDuration: 0.2, thenDragTo: c1Down)
        XCTAssertTrue(app.buttons["methyl carbon, down: bromine"].waitForExistence(timeout: 3), "dragging Br onto a spot should place it")
        br.press(forDuration: 0.2, thenDragTo: c2Down)
        XCTAssertTrue(app.buttons["other carbon, down: bromine"].waitForExistence(timeout: 3))
        shot(app, "32 Build, two Br placed (cis)")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'syn (same side)'")).firstMatch
            .waitForExistence(timeout: 3), "cis Br's should get the syn/anti hint")
        shot(app, "33 Build, syn-anti hint")
        app.buttons["Try again"].tap()
        app.buttons["other carbon, down: bromine"].tap()      // take it off
        br.tap()                                              // select, then tap a spot
        app.buttons["other carbon, up: empty"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "34 Build, correct on try 2")
        app.swipeUp()
        shot(app, "35 Build, book drawing")
    }

    /// Build the Product (CHCl₃, NaOH): an epoxide on the bridge spot is the wrong piece; Show answer draws CCl₂
    func test13_BuildBridgeShowAnswer() {
        let app = launch(["-freeRounds.build-alkene", "0", "-firstItem", "r14"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Build the Product"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app); row.tap()
        let epoxide = app.buttons["epoxide oxygen, epoxide"]
        XCTAssertTrue(epoxide.waitForExistence(timeout: 10))
        epoxide.press(forDuration: 0.2, thenDragTo: app.buttons["bridge below the two carbons: empty"])
        XCTAssertTrue(app.buttons["bridge below the two carbons: epoxide oxygen"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["methyl carbon, down: empty"].exists, "a bridge takes the down spots")
        shot(app, "36 Build, epoxide placed")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'what the reagents add'")).firstMatch
            .waitForExistence(timeout: 3))
        app.buttons["Show answer"].tap()
        sleep(1)
        shot(app, "37 Build, answer CCl2")
    }

    /// Build the Product (hot KMnO₄): cut and two =O makes the aldehyde, so the hint asks aldehyde or acid;
    /// OH on the extra spot makes the acid
    func test14_BuildCleavage() {
        let app = launch(["-freeRounds.build-alkene", "0", "-firstItem", "r18"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Build the Product"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app); row.tap()
        let cut = app.buttons["cut the double bond, C=C bond"]
        XCTAssertTrue(cut.waitForExistence(timeout: 10))
        shot(app, "38 Build, hot KMnO4 question")
        cut.press(forDuration: 0.2, thenDragTo: app.buttons["bond between the two carbons: empty"])
        XCTAssertTrue(app.buttons["bond between the two carbons: cut the double bond"].waitForExistence(timeout: 3), "the cut should open the ring")
        let oxo = app.buttons["double-bonded O"]
        oxo.press(forDuration: 0.2, thenDragTo: app.buttons["methyl carbon, double bond: empty"])
        oxo.press(forDuration: 0.2, thenDragTo: app.buttons["other carbon, double bond: empty"])
        XCTAssertTrue(app.buttons["other carbon, double bond: double-bonded O"].waitForExistence(timeout: 3))
        shot(app, "39 Build, ring cut, aldehyde")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'aldehyde or go on'")).firstMatch
            .waitForExistence(timeout: 3), "aldehyde for hot KMnO4 should get the aldehyde/acid hint")
        shot(app, "40 Build, aldehyde or acid hint")
        app.buttons["Try again"].tap()
        app.buttons["O H"].press(forDuration: 0.2, thenDragTo: app.buttons["other carbon, extra spot: empty"])
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "41 Build, acid correct")
    }

    private func openAlkynes(_ app: XCUIApplication) {
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Build the Product: Alkynes"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app); row.tap()
    }

    /// Alkynes (HgSO₄ hydration): the enol gets the tautomer hint; the ketone (single bond, =O on the left carbon) is right
    func test15_AlkyneEnol() {
        let app = launch(["-freeRounds.build-alkyne", "0", "-firstItem", "r26"])
        openAlkynes(app)
        let double = app.buttons["double bond"]
        XCTAssertTrue(double.waitForExistence(timeout: 10))
        shot(app, "42 Alkynes, hydration question")
        double.tap()
        app.buttons["O H"].press(forDuration: 0.2, thenDragTo: app.buttons["left carbon, down: empty"])
        XCTAssertTrue(app.buttons["left carbon, down: O H"].waitForExistence(timeout: 3))
        shot(app, "43 Alkynes, enol built")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'tautomerize'")).firstMatch
            .waitForExistence(timeout: 3), "the enol should get the tautomer hint")
        shot(app, "44 Alkynes, enol hint")
        app.buttons["Try again"].tap()
        app.buttons["single bond"].tap()
        app.buttons["double-bonded O"].press(forDuration: 0.2, thenDragTo: app.buttons["left carbon, up: empty"])
        shot(app, "45 Alkynes, ketone built")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "46 Alkynes, ketone correct")
    }

    /// Alkynes (Na, NH₃): cis gets the cis/trans hint; flipping the CH₃ down (trans) is right
    func test16_AlkyneTrans() {
        let app = launch(["-freeRounds.build-alkyne", "0", "-firstItem", "r31", "-methylUp"])
        openAlkynes(app)
        let double = app.buttons["double bond"]
        XCTAssertTrue(double.waitForExistence(timeout: 10))
        double.tap()
        XCTAssertTrue(app.buttons["CH₃ up"].waitForExistence(timeout: 3))
        shot(app, "47 Alkynes, cis alkene")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'cis or trans'")).firstMatch
            .waitForExistence(timeout: 3), "cis for Na/NH3 should get the cis/trans hint")
        shot(app, "48 Alkynes, cis-trans hint")
        app.buttons["Try again"].tap()
        app.buttons["CH₃ up"].tap()
        XCTAssertTrue(app.buttons["CH₃ down"].waitForExistence(timeout: 3))
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "49 Alkynes, trans correct")
    }

    /// Alkynes: leaving the triple bond for ozonolysis gets the "breaks the bond" hint; Show answer draws two acids.
    /// Then the sodium acetylide answer (C:⁻ Na⁺).
    func test17_AlkyneCutAndAcetylide() {
        var app = launch(["-freeRounds.build-alkyne", "0", "-firstItem", "r34"])
        openAlkynes(app)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'breaks the bond'")).firstMatch
            .waitForExistence(timeout: 3))
        app.buttons["Show answer"].tap(); sleep(1)
        shot(app, "50 Alkynes, ozonolysis answer")
        app.terminate()
        app = launch(["-freeRounds.build-alkyne", "0", "-firstItem", "r35a"])
        openAlkynes(app)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        app.buttons["Check"].tap()
        app.buttons["Show answer"].tap(); sleep(1)
        shot(app, "51 Alkynes, sodium acetylide answer")
    }

    func test4_FreeGameCrossSell() {
        let app = launch()
        let topic = button(app, containing: "Stereochemistry")
        XCTAssertTrue(topic.waitForExistence(timeout: 10))
        topic.tap()
        button(app, containing: "R & S Stereochemistry").tap()

        // First game: the how-to-play card, then Let's begin starts the countdown
        let begin = app.buttons["Let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10), "the first R and S game should explain how to play")
        shot(app, "07a R and S how to play")
        begin.tap()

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

    /// Side-Chain Classes: Tyr answered "Polar" shows the aromatic answer and the other-texts note
    func test18_SideChainClasses() {
        let app = launch(["-freeRounds.aa-classes", "0", "-firstItem", "Tyr"])
        let topic = button(app, containing: "Biochemistry"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Side-Chain Classes"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app)
        shot(app, "52 Biochemistry topic")
        row.tap()
        let polar = app.buttons["Polar, no charge"]
        XCTAssertTrue(polar.waitForExistence(timeout: 10))
        shot(app, "53 Side-chain question")
        polar.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'some texts list Tyr as polar'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "54 Side-chain miss explained")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["2 of 10"].waitForExistence(timeout: 3))
        shot(app, "55 Side-chain question 2")
    }

    /// Look-Alikes: Lys's code answered "L" shows K and the clue
    func test19_LookAlikes() {
        let app = launch(["-freeRounds.aa-lookalikes", "0", "-firstItem", "code-Lys"])
        let topic = button(app, containing: "Biochemistry"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Look-Alikes"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app); row.tap()
        let l = app.buttons["L"]
        XCTAssertTrue(l.waitForExistence(timeout: 10))
        shot(app, "56 Look-Alikes code question")
        l.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'just before L'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "57 Look-Alikes code miss")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["2 of 10"].waitForExistence(timeout: 3))
        shot(app, "58 Look-Alikes question 2")
    }

    /// Charge at pH 7: Glu answered −2 gets the backbone reminder and −1
    func test20_ChargeAtPH7() {
        let app = launch(["-freeRounds.aa-charge", "0", "-firstItem", "Glu"])
        let topic = button(app, containing: "Biochemistry"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Charge at pH 7"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app)
        shot(app, "59 Biochemistry topic")
        row.tap()
        let m2 = app.buttons["minus 2"]
        XCTAssertTrue(m2.waitForExistence(timeout: 10))
        shot(app, "60 Charge question")
        m2.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Remember the backbone'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "61 Charge miss explained")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["2 of 10"].waitForExistence(timeout: 3))
    }

    /// ¹H Splitting: 2-chloropropane's CH answered "Sextet" shows septet and 6 + 1 = 7
    func test21_Splitting() {
        let app = launch(["-freeRounds.nmr-split", "0", "-firstItem", "p33"])
        let topic = button(app, containing: "Spectroscopy"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "¹H Splitting"); XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app); row.tap()
        let sextet = app.buttons["Sextet"]
        XCTAssertTrue(sextet.waitForExistence(timeout: 10))
        shot(app, "62 Splitting question")
        sextet.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS '6 + 1 = 7'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "63 Splitting miss explained")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["2 of 10"].waitForExistence(timeout: 3))
        shot(app, "64 Splitting question 2")
    }

    private func openCarbonyls(_ app: XCUIApplication, _ first: String) {
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Build the Product: Carbonyls")
        var n = 0
        while !(row.exists && row.isHittable) && n < 8 { app.swipeUp(); n += 1 }
        XCTAssertTrue(row.waitForExistence(timeout: 5)); row.tap()
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10), "question for \(first)")
    }

    /// Carbonyls: an ester with CH₃MgBr. Leaving the OEt on gets the leaving-group hint; swapping it for a second CH₃ is right.
    /// Then the acetal: the hemiacetal gets its own hint. Then NaOH: leaving the OH gets the base hint. Then the imine answer.
    func test22_CarbonylBuild() {
        var app = launch(["-freeRounds.build-carbonyl", "0", "-firstItem", "co-u"])
        openCarbonyls(app, "co-u")
        shot(app, "65 Carbonyls, ester + Grignard question")
        app.buttons["two single bonds"].tap()
        app.buttons["O H"].press(forDuration: 0.2, thenDragTo: app.buttons["top spot: empty"])
        app.buttons["C H 3"].press(forDuration: 0.2, thenDragTo: app.buttons["bottom spot: empty"])
        XCTAssertTrue(app.buttons["bottom spot: C H 3"].waitForExistence(timeout: 3))
        shot(app, "66 Carbonyls, OEt left on")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'leaving group'")).firstMatch
            .waitForExistence(timeout: 3), "the OEt left on should get the leaving-group hint")
        shot(app, "67 Carbonyls, leaving-group hint")
        app.buttons["Try again"].tap()
        app.buttons["C H 3"].press(forDuration: 0.2, thenDragTo: app.buttons["right spot: O ethyl"])
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "68 Carbonyls, 3° alcohol correct")
        app.terminate()

        app = launch(["-freeRounds.build-carbonyl", "0", "-firstItem", "co-c"])
        openCarbonyls(app, "co-c")
        app.buttons["two single bonds"].tap()
        app.buttons["O H"].press(forDuration: 0.2, thenDragTo: app.buttons["top spot: empty"])
        app.buttons["O R prime"].press(forDuration: 0.2, thenDragTo: app.buttons["bottom spot: empty"])
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'hemiacetal'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "69 Carbonyls, hemiacetal hint")
        app.buttons["Show answer"].tap(); sleep(1)
        shot(app, "70 Carbonyls, acetal answer")
        app.terminate()

        app = launch(["-freeRounds.build-carbonyl", "0", "-firstItem", "co-f"])
        openCarbonyls(app, "co-f")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'NaOH is a base'")).firstMatch
            .waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["O minus, N A plus"].press(forDuration: 0.2, thenDragTo: app.buttons["right spot: O H"])
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct!'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "71 Carbonyls, carboxylate salt correct")
        app.terminate()

        app = launch(["-freeRounds.build-carbonyl", "0", "-firstItem", "co-a1"])
        openCarbonyls(app, "co-a1")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'starting material'")).firstMatch
            .waitForExistence(timeout: 3))
        app.buttons["Show answer"].tap(); sleep(1)
        shot(app, "72 Carbonyls, imine answer")
        app.terminate()

        // NaBH₄ + ester: two single bonds with OH gets the "too weak" hint; No reaction is right
        app = launch(["-freeRounds.build-carbonyl", "0", "-firstItem", "co-nr-ester"])
        openCarbonyls(app, "co-nr-ester")
        shot(app, "73 Carbonyls, NaBH4 + ester question")
        app.buttons["two single bonds"].tap()
        app.buttons["O H"].press(forDuration: 0.2, thenDragTo: app.buttons["top spot: empty"])
        app.buttons["H"].press(forDuration: 0.2, thenDragTo: app.buttons["bottom spot: empty"])
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'too weak'")).firstMatch
            .waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["No reaction"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "74 Carbonyls, no reaction correct")
        app.terminate()

        // NaBH₄ + ketone: No reaction is wrong
        app = launch(["-freeRounds.build-carbonyl", "0", "-firstItem", "co-k1"])
        openCarbonyls(app, "co-k1")
        app.buttons["No reaction"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'does react'")).firstMatch
            .waitForExistence(timeout: 3))
        shot(app, "75 Carbonyls, ketone does react")
    }

    /// Carbonyl reagents: NaBH₄ on an ester gets "too weak"; LiAlH₄ is right. Then a Grignard without H₃O⁺ gets the workup hint.
    func test23_CarbonylReagents() {
        var app = launch(["-freeRounds.reagents-carbonyl", "0", "-firstItem", "co-m"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        func open() {
            let build = button(app, containing: "Build the Product: Carbonyls")
            var n = 0
            while !(build.exists && build.isHittable) && n < 8 { app.swipeUp(); n += 1 }
            app.swipeUp()
            let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Name the Reagents'")).allElementsBoundByIndex
            let below = rows.filter { $0.isHittable && $0.frame.minY > build.frame.minY }
            XCTAssertFalse(below.isEmpty, "the Ch. 17 Name the Reagents row")
            below.min { $0.frame.minY < $1.frame.minY }?.tap()
            XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        }
        open()
        shot(app, "76 Carbonyl reagents question")
        app.buttons["N a B H 4"].tap()
        shot(app, "77 Carbonyl reagents NaBH4 picked")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'too weak'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "78 Carbonyl reagents too weak")
        app.buttons["Try again"].tap()
        app.buttons["L i A l H 4"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "79 Carbonyl reagents correct")
        app.terminate()

        app = launch(["-freeRounds.reagents-carbonyl", "0", "-firstItem", "co-u"])
        let topic2 = button(app, containing: "Reactions"); XCTAssertTrue(topic2.waitForExistence(timeout: 10)); topic2.tap()
        open()
        app.buttons["C H 3 M g B r"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'O⁻ into OH'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["C H 3 M g B r"].tap()
        app.buttons["H 3 O plus"].tap()
        shot(app, "80 Carbonyl reagents two steps")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "81 Carbonyl reagents Grignard correct")
    }

    /// Ch. 17 Reaction Tiles: the pile opens with text and drawing tiles
    func test24_CarbonylTiles() {
        let app = launch(["-freeRounds.rxn-tiles-ch17", "0"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let build = button(app, containing: "Build the Product: Carbonyls")
        var n = 0
        while !(build.exists && build.isHittable) && n < 8 { app.swipeUp(); n += 1 }
        app.swipeUp()
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Reaction Tiles'")).allElementsBoundByIndex
        let below = rows.filter { $0.isHittable && $0.frame.minY > build.frame.minY }
        XCTAssertFalse(below.isEmpty, "the Ch. 17 Reaction Tiles row")
        below.min { $0.frame.minY < $1.frame.minY }?.tap()
        XCTAssertTrue(app.buttons["Scramble Remaining Tiles"].waitForExistence(timeout: 10))
        sleep(1)
        shot(app, "82 Carbonyl reaction tiles")
    }

    /// Ch. 14 Reaction Tiles: the pile opens with text and drawing tiles
    func test28_AlcoholTiles() {
        let app = launch(["-freeRounds.rxn-tiles-ch14", "0"])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let build = button(app, containing: "Build the Product: Alcohols")
        var n = 0
        while !(build.exists && build.isHittable) && n < 8 { app.swipeUp(); n += 1 }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Reaction Tiles'")).allElementsBoundByIndex
        let below = rows.filter { $0.isHittable && $0.frame.minY > build.frame.minY }
        XCTAssertFalse(below.isEmpty, "the Ch. 14 Reaction Tiles row")
        below.min { $0.frame.minY < $1.frame.minY }?.tap()
        XCTAssertTrue(app.buttons["Scramble Remaining Tiles"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'alcohol' OR label CONTAINS 'acid' OR label CONTAINS 'alkoxide' OR label CONTAINS 'thiol' OR label CONTAINS 'diol' OR label CONTAINS 'pinacol' OR label CONTAINS 'halide' OR label CONTAINS 'chloride' OR label CONTAINS 'disulfide'")).firstMatch.exists
                      || app.buttons.containing(NSPredicate(format: "label CONTAINS '+'")).firstMatch.exists)
        sleep(1)
        shot(app, "9a Alcohol reaction tiles")
    }

    /// Opens the first row named `game` below a section title (Ch. 13 unless given)
    private func openCh13(_ app: XCUIApplication, _ game: String, section: String = "Ch. 13 Alcohol Synthesis") {
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let header = app.staticTexts[section]
        var n = 0
        while !(header.exists && header.isHittable) && n < 8 { app.swipeUp(); n += 1 }
        // nudge the section up only if its header sits low on screen; a nudge from near the top scrolls it away
        if header.exists && header.frame.minY > app.frame.height * 0.5 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
        }
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", game)).allElementsBoundByIndex
        let below = rows.filter { $0.isHittable && $0.frame.minY > header.frame.minY }
        XCTAssertFalse(below.isEmpty, "the \(section) \(game) row")
        below.min { $0.frame.minY < $1.frame.minY }?.tap()
    }

    /// Ch. 13 reagents: NaBH₄ on an ester gets "too weak", LiAlH₄ is right. OsO₄ for the trans glycol gets the cis
    /// hint; RCO₃H then H₃O⁺ is right.
    func test29_Ch13Reagents() {
        var app = launch(["-freeRounds.reagents-ch13", "0", "-firstItem", "c13-jj"])
        openCh13(app, "Name the Reagents")
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        shot(app, "9b Ch13 reagents, ester")
        app.buttons["N a B H 4"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'too weak'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["L i A l H 4"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        app.terminate()

        app = launch(["-freeRounds.reagents-ch13", "0", "-firstItem", "c13-h"])
        openCh13(app, "Name the Reagents")
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        app.buttons["O s O 4"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'cis glycol'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "9c Ch13 reagents, cis hint")
        app.buttons["Try again"].tap()
        app.buttons["R C O 3 H, a peroxyacid"].tap(); app.buttons["H 3 O plus, acid and water"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "9d Ch13 reagents, trans glycol correct")
    }

    /// Ch. 13 Reaction Tiles: the pile opens
    func test30_Ch13Tiles() {
        let app = launch(["-freeRounds.rxn-tiles-ch13", "0"])
        openCh13(app, "Reaction Tiles")
        XCTAssertTrue(app.buttons["Scramble Remaining Tiles"].waitForExistence(timeout: 10))
        sleep(1)
        shot(app, "9e Ch13 reaction tiles")
    }

    /// Ch. 21 reagents: NH₃ on a plain aryl bromide gets the benzyne hint, NaNH₂ is right. KMnO₄ alone on the side
    /// chains gets "what's next", then KMnO₄ + H⁺ is right.
    func test31_Ch21Reagents() {
        let sec = "Ch. 21 Aromatic Compound Reactions"
        var app = launch(["-freeRounds.reagents-ch21", "0", "-firstItem", "c21-r"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        shot(app, "9f Ch21 reagents, benzyne")
        app.buttons["N H 3, heat, pressure"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'benzyne'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "9g Ch21 reagents, benzyne hint")
        app.buttons["Try again"].tap()
        app.buttons["N a N H 2 in N H 3"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        app.terminate()

        app = launch(["-freeRounds.reagents-ch21", "0", "-firstItem", "c21-y"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        app.buttons["K M n O 4"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'What step comes next'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["K M n O 4"].tap(); app.buttons["H 3 O plus, acid"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "9h Ch21 reagents, side chain correct")
    }

    /// Ch. 21 Reaction Tiles: the pile opens
    func test32_Ch21Tiles() {
        let app = launch(["-freeRounds.rxn-tiles-ch21", "0"])
        openCh13(app, "Reaction Tiles", section: "Ch. 21 Aromatic Compound Reactions")
        XCTAssertTrue(app.buttons["Scramble Remaining Tiles"].waitForExistence(timeout: 10))
        sleep(1)
        shot(app, "9i Ch21 reaction tiles")
    }

    /// Ch. 18 Find the New Bond: a wrong bond gets the hint, the right one shows what it was made from; Robinson needs both bonds
    func test33_NewBond() {
        func open(_ app: XCUIApplication) {
            let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
            let row = button(app, containing: "Find the New Bond")
            var n = 0
            while !(row.exists && row.isHittable) && n < 10 { app.swipeUp(); n += 1 }
            row.tap()
        }
        var app = launch(["-freeRounds.new-bond-ch18", "0", "-firstItem", "nb-claisen"])
        open(app)
        let product = app.otherElements["product"]
        XCTAssertTrue(app.descendants(matching: .any)["bond-4"].waitForExistence(timeout: 10))
        shot(app, "9j New bond, Claisen")
        app.descendants(matching: .any)["bond-2"].tap()
        XCTAssertTrue(app.staticTexts["Not that one"].waitForExistence(timeout: 3))
        shot(app, "9k New bond, wrong")
        app.buttons["Try again"].tap()
        app.descendants(matching: .any)["bond-4"].tap()
        XCTAssertTrue(app.staticTexts["Correct, after a miss"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Made from"].exists)
        shot(app, "9l New bond, Claisen found")
        _ = product
        app.terminate()

        app = launch(["-freeRounds.new-bond-ch18", "0", "-firstItem", "nb-robinson"])
        open(app)
        XCTAssertTrue(app.descendants(matching: .any)["bond-6"].waitForExistence(timeout: 10))
        app.descendants(matching: .any)["bond-6"].tap()
        XCTAssertTrue(app.staticTexts["One found. Tap the other new bond."].waitForExistence(timeout: 3))
        shot(app, "9m New bond, Robinson one found")
        app.descendants(matching: .any)["bond-10"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "9n New bond, Robinson both")
        let mech = app.buttons["See the mechanism"]
        var n = 0
        while !(mech.exists && mech.isHittable) && n < 5 { app.swipeUp(); n += 1 }
        mech.tap()
        XCTAssertTrue(app.images["mechanism"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "9o New bond, Robinson mechanism")
        app.buttons["Done"].tap()
        app.terminate()

        app = launch(["-freeRounds.new-bond-ch18", "0", "-firstItem", "nb-jasmine"])
        open(app)
        XCTAssertTrue(app.descendants(matching: .any)["bond-7"].waitForExistence(timeout: 10))
        app.descendants(matching: .any)["bond-7"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "9p New bond, jasmine made from")
        app.buttons["See the mechanism"].tap()
        XCTAssertTrue(app.images["mechanism"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "9q New bond, crossed aldol mechanism")
    }

    /// Acetoacetic and malonic: answer, "Made from", and the mechanism sheet (scrolled)
    func test34_NewBondSynthesisMechanisms() {
        for (id, label) in [("nb-acetoacetic", "acetoacetic"), ("nb-malonic", "malonic"), ("nb-michael-cn", "michael-cn")] {
            let bond = id == "nb-michael-cn" ? "bond-2" : "bond-3"
            let app = launch(["-freeRounds.new-bond-ch18", "0", "-firstItem", id])
            let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
            let row = button(app, containing: "Find the New Bond")
            var n = 0
            while !(row.exists && row.isHittable) && n < 10 { app.swipeUp(); n += 1 }
            row.tap()
            XCTAssertTrue(app.descendants(matching: .any)[bond].waitForExistence(timeout: 10))
            shot(app, "10 \(label) 1 question")
            app.descendants(matching: .any)[bond].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "10 \(label) 2 answer")
            app.buttons[id == "nb-michael-cn" ? "See the mechanism" : "See the steps"].tap()
            XCTAssertTrue(app.images["mechanism"].firstMatch.waitForExistence(timeout: 5))
            shot(app, "10 \(label) 3 steps")
            app.terminate()
        }
    }

    /// Ch. 19 Diels–Alder: Find the New Bonds: a wrong bond, then both new bonds, the diene + dienophile, and the "around the horn" arrows
    func test39_DielsAlder() {
        var app = launch(["-freeRounds.diels-alder-ch19", "0", "-firstItem", "nb-da-endo"])
        openReactionsGame(app, "Diels–Alder")
        XCTAssertTrue(app.descendants(matching: .any)["bond-6"].waitForExistence(timeout: 10))
        shot(app, "12a Diels-Alder, endo question")
        app.descendants(matching: .any)["bond-2"].tap()
        XCTAssertTrue(app.staticTexts["Not that one"].waitForExistence(timeout: 3))
        shot(app, "12b Diels-Alder, wrong")
        app.buttons["Try again"].tap()
        app.descendants(matching: .any)["bond-1"].tap()
        XCTAssertTrue(app.staticTexts["One found. Tap the other new bond."].waitForExistence(timeout: 3))
        app.descendants(matching: .any)["bond-6"].tap()
        XCTAssertTrue(app.staticTexts["Correct, after a miss"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Made from"].exists)
        shot(app, "12c Diels-Alder, endo made from")
        let mech = app.buttons["See the mechanism"]
        var n = 0
        while !(mech.exists && mech.isHittable) && n < 5 { app.swipeUp(); n += 1 }
        mech.tap()
        XCTAssertTrue(app.images["mechanism"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "12d Diels-Alder, around the horn")
        app.terminate()

        for (id, a, b) in [("nb-da-11a", 1, 6), ("nb-da-9b", 2, 4), ("nb-da-10b", 1, 4), ("nb-da-11b", 1, 5)] {
            app = launch(["-freeRounds.diels-alder-ch19", "0", "-firstItem", id])
            openReactionsGame(app, "Diels–Alder")
            XCTAssertTrue(app.descendants(matching: .any)["bond-\(a)"].waitForExistence(timeout: 10))
            app.descendants(matching: .any)["bond-\(a)"].tap()
            app.descendants(matching: .any)["bond-\(b)"].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "12e Diels-Alder, \(id)")
            app.terminate()
        }
    }

    /// Ch. 19 Diels–Alder: Pick the Product: a wrong pick, "See why", and a right pick for each rule
    func test40_DielsAlderPick() {
        var app = launch(["-freeRounds.da-pick-ch19", "0", "-firstItem", "dap-endo", "-rightFirst"])
        openReactionsGame(app, "Pick the Product")
        XCTAssertTrue(app.buttons["nb-da-not-endo"].waitForExistence(timeout: 10))
        shot(app, "13a Pick, endo question")
        app.buttons["nb-da-not-endo"].tap()
        XCTAssertTrue(app.staticTexts["It's the other one"].waitForExistence(timeout: 3))
        shot(app, "13b Pick, endo wrong")
        let why = app.buttons["See why"]
        var n = 0
        while !(why.exists && why.isHittable) && n < 5 { app.swipeUp(); n += 1 }
        why.tap()
        XCTAssertTrue(app.images["mechanism"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "13c Pick, endo why")
        app.terminate()

        for (id, right) in [("dap-add12", "nb-da-add12"), ("dap-11a", "nb-da-11a"), ("dap-9b", "nb-da-9b"), ("dap-10a", "nb-da-10a"), ("dap-9c", "nb-da-9c")] {
            app = launch(["-freeRounds.da-pick-ch19", "0", "-firstItem", id, "-rightFirst"])
            openReactionsGame(app, "Pick the Product")
            XCTAssertTrue(app.buttons[right].waitForExistence(timeout: 10))
            shot(app, "13d Pick, \(id) question")
            app.buttons[right].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            if id == "dap-add12" {
                app.buttons["See why"].tap()
                XCTAssertTrue(app.images["mechanism"].firstMatch.waitForExistence(timeout: 5))
                shot(app, "13e Pick, 1,2 why")
            }
            app.terminate()
        }
    }

    /// Ch. 20 Aromatic, Antiaromatic, or Nonaromatic?: a wrong answer explains; a right one too
    func test41_Aromaticity() {
        var app = launch(["-freeRounds.aromaticity-ch20", "0", "-firstItem", "arom-pyrrole"])
        openTopicGame(app, "Basics", "Antiaromatic")
        XCTAssertTrue(app.buttons["Nonaromatic"].waitForExistence(timeout: 10))
        shot(app, "14a Aromatic, pyrrole")
        app.buttons["Nonaromatic"].tap()
        XCTAssertTrue(app.staticTexts["It's aromatic"].waitForExistence(timeout: 3))
        shot(app, "14b Aromatic, pyrrole wrong")
        app.terminate()
        for (id, k) in [("arom-20-4b", "Antiaromatic"), ("arom-cot", "Nonaromatic"), ("arom-cot-dianion", "Aromatic"), ("arom-20-3c", "Nonaromatic"), ("arom-20-4d", "Nonaromatic")] {
            app = launch(["-freeRounds.aromaticity-ch20", "0", "-firstItem", id])
            openTopicGame(app, "Basics", "Antiaromatic")
            XCTAssertTrue(app.buttons[k].waitForExistence(timeout: 10))
            app.buttons[k].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "14c Aromatic, \(id)")
            app.terminate()
        }
    }

    /// Ch. 8 Find the Nucleophile: a wrong site, then the right one and the answer key; metals, π bonds, lone pairs
    func test42_FindNucleophile() {
        var app = launch(["-freeRounds.find-nucleophile-ch8", "0", "-firstItem", "ne-buli"])
        openTopicGame(app, "Basics", "Find the Nucleophile")
        XCTAssertTrue(app.descendants(matching: .any)["site-3"].waitForExistence(timeout: 10))
        shot(app, "15a Nucleophile, BuLi")
        app.descendants(matching: .any)["site-0"].tap()
        XCTAssertTrue(app.staticTexts["Not that one"].waitForExistence(timeout: 3))
        shot(app, "15b Nucleophile, wrong")
        app.buttons["Try again"].tap()
        app.descendants(matching: .any)["site-3"].tap()
        XCTAssertTrue(app.staticTexts["Correct, after a miss"].waitForExistence(timeout: 3))
        shot(app, "15c Nucleophile, BuLi answer")
        app.terminate()
        for (id, site) in [("ne-thf", 5), ("ne-nacc", 3), ("ne-alh4-ion", 0), ("ne-benzene", 2), ("ne-bumgbr", 13), ("ne-kotbu", 8)] {
            app = launch(["-freeRounds.find-nucleophile-ch8", "0", "-firstItem", id])
            openTopicGame(app, "Basics", "Find the Nucleophile")
            XCTAssertTrue(app.descendants(matching: .any)["site-\(site)"].waitForExistence(timeout: 10))
            shot(app, "15d Nucleophile, \(id) question")
            app.descendants(matching: .any)["site-\(site)"].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "15e Nucleophile, \(id) answer")
            app.terminate()
        }
    }

    /// Ch. 8 Find the Electrophile: a wrong site, then the right one; then every molecule's answer
    func test43_FindElectrophile() {
        var app = launch(["-freeRounds.find-electrophile-ch8", "0", "-firstItem", "el-acetone"])
        openTopicGame(app, "Basics", "Find the Electrophile")
        XCTAssertTrue(app.descendants(matching: .any)["site-8"].waitForExistence(timeout: 10))
        shot(app, "16a Electrophile, acetone")
        app.descendants(matching: .any)["site-3"].tap()
        XCTAssertTrue(app.staticTexts["Not that one"].waitForExistence(timeout: 3))
        shot(app, "16b Electrophile, wrong")
        app.buttons["Try again"].tap()
        app.descendants(matching: .any)["site-8"].tap()
        XCTAssertTrue(app.staticTexts["Correct, after a miss"].waitForExistence(timeout: 3))
        shot(app, "16c Electrophile, acetone answer")
        app.terminate()
        for (id, site) in [("el-tbu-cation", 8), ("el-hcl", 1), ("el-h2so4", 12), ("el-alcl3", 7), ("el-ch3br", 2), ("el-propanol", 5),
                           ("el-co2", 3), ("el-borane", 13), ("el-epoxide", 5), ("el-mesylate", 19), ("el-ester", 9), ("el-febr3", 7), ("el-iodide", 10)] {
            app = launch(["-freeRounds.find-electrophile-ch8", "0", "-firstItem", id])
            openTopicGame(app, "Basics", "Find the Electrophile")
            XCTAssertTrue(app.descendants(matching: .any)["site-\(site)"].waitForExistence(timeout: 10))
            shot(app, "16d Electrophile, \(id) question")
            app.descendants(matching: .any)["site-\(site)"].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "16e Electrophile, \(id) answer")
            app.terminate()
        }
    }

    /// Ch. 8 Draw the Arrow: a wrong start, then start and end; then every pair
    func test44_DrawArrow() {
        var app = launch(["-freeRounds.draw-arrow-ch8", "0", "-firstItem", "ar-grignard-acetone"])
        openTopicGame(app, "Basics", "Draw the Arrow")
        XCTAssertTrue(app.descendants(matching: .any)["site-12"].waitForExistence(timeout: 10))
        shot(app, "17a Arrow, Grignard")
        app.descendants(matching: .any)["site-12"].tap()   // the right molecule first: a nudge, not a miss
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "That's the right molecule")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "17a2 Arrow, right molecule first")
        app.descendants(matching: .any)["site-8"].tap()
        XCTAssertTrue(app.staticTexts["Not that one"].waitForExistence(timeout: 3))
        shot(app, "17b Arrow, wrong start")
        app.buttons["Try again"].tap()
        app.descendants(matching: .any)["site-1"].tap()
        shot(app, "17c Arrow, start picked")
        app.descendants(matching: .any)["site-12"].tap()
        XCTAssertTrue(app.staticTexts["Correct, after a miss"].waitForExistence(timeout: 3))
        shot(app, "17d Arrow, Grignard answer")
        app.terminate()
        for (id, s, e) in [("ar-meo-methyl", 6, 7), ("ar-propynide-acetone", 6, 11), ("ar-amide-hcl", 3, 6), ("ar-alkene-bh3", 0, 8),
                           ("ar-alkene-br", 0, 5), ("ar-acetone-h2so4", 9, 16), ("ar-nacc-acetone", 3, 13), ("ar-hydride-formaldehyde", 3, 5),
                           ("ar-nh3-proton", 6, 9), ("ar-nacc-ch3br", 3, 11), ("ar-benzene-alcl3", 2, 9), ("ar-benzene-no2", 4, 8),
                           ("ar-epoxide-proton", 3, 4), ("ar-water-tbu", 6, 8)] {
            app = launch(["-freeRounds.draw-arrow-ch8", "0", "-firstItem", id])
            openTopicGame(app, "Basics", "Draw the Arrow")
            XCTAssertTrue(app.descendants(matching: .any)["site-\(s)"].waitForExistence(timeout: 10))
            shot(app, "17e Arrow, \(id) question")
            app.descendants(matching: .any)["site-\(s)"].tap()
            app.descendants(matching: .any)["site-\(e)"].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "17f Arrow, \(id) answer")
            app.terminate()
        }
    }

    /// Ch. 4 Where Does the Charge Go?: a wrong set, try again, then the right set; then every molecule
    func test45_ResonanceCharge() {
        var app = launch(["-freeRounds.resonance-charge-ch4", "0", "-firstItem", "rs-4-12"])
        openTopicGame(app, "Basics", "Where Does the Charge Go")
        XCTAssertTrue(app.descendants(matching: .any)["site-0"].waitForExistence(timeout: 10))
        shot(app, "18a Charge, phenoxide")
        for i in [0, 1, 3] { app.descendants(matching: .any)["site-\(i)"].tap() }
        shot(app, "18b Charge, picked")
        button(app, containing: "Check").tap()
        XCTAssertTrue(app.staticTexts["Not quite"].waitForExistence(timeout: 3))
        shot(app, "18c Charge, not quite")
        app.buttons["Try again"].tap()
        for i in [2, 5] { app.descendants(matching: .any)["site-\(i)"].tap() }
        button(app, containing: "Check").tap()
        XCTAssertTrue(app.staticTexts["Correct, after a miss"].waitForExistence(timeout: 3))
        shot(app, "18d Charge, phenoxide answer")
        app.terminate()
        for (id, ans) in [("rs-4-3a", [1, 3]), ("rs-4-3b", [2]), ("rs-4-4", [0, 2, 4]), ("rs-4-5", [0, 1, 2, 3, 4, 5, 6]), ("rs-4-6", [6, 4]),
                          ("rs-4-7", [0, 2, 4]), ("rs-4-8", [8, 3, 6, 4]), ("rs-4-9", [0, 3]), ("rs-4-10", [1, 2]), ("rs-4-11", [0, 1, 2, 3, 4]),
                          ("rs-4-13", [0, 3, 5]), ("rs-4-15", [0, 2, 4])] {
            app = launch(["-freeRounds.resonance-charge-ch4", "0", "-firstItem", id])
            openTopicGame(app, "Basics", "Where Does the Charge Go")
            XCTAssertTrue(app.descendants(matching: .any)["site-0"].waitForExistence(timeout: 10))
            shot(app, "18e Charge, \(id) question")
            for i in ans { app.descendants(matching: .any)["site-\(i)"].tap() }
            button(app, containing: "Check").tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "18f Charge, \(id) answer")
            app.terminate()
        }
    }

    /// Ch. 5 Which Is Stronger?: a wrong pick, then right picks across the four rules and a base pair
    func test46_AcidBase() {
        var app = launch(["-freeRounds.acid-base-ch5", "0", "-firstItem", "ab-5-5a"])
        openTopicGame(app, "Basics", "Which Is Stronger")
        XCTAssertTrue(app.descendants(matching: .any)["choice-1"].waitForExistence(timeout: 10))
        shot(app, "19a Acid, phenol pair")
        app.descendants(matching: .any)["choice-1"].tap()
        XCTAssertTrue(app.staticTexts["Not this time"].waitForExistence(timeout: 3))
        shot(app, "19b Acid, wrong")
        app.terminate()
        for (id, a) in [("ab-5-4a", 1), ("ab-ethanol-acetic", 1), ("ab-cl3-h3", 0), ("ab-5-6d", 1), ("ab-sp-sp2-sp3", 0), ("ab-5-8e", 1),
                        ("ab-5-6b", 1), ("ab-5-6c", 0), ("ab-5-5b", 1)] {
            app = launch(["-freeRounds.acid-base-ch5", "0", "-firstItem", id])
            openTopicGame(app, "Basics", "Which Is Stronger")
            XCTAssertTrue(app.descendants(matching: .any)["choice-\(a)"].waitForExistence(timeout: 10))
            shot(app, "19c Acid, \(id) question")
            app.descendants(matching: .any)["choice-\(a)"].tap()
            XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
            shot(app, "19d Acid, \(id) answer")
            app.terminate()
        }
    }

    private func openTopicGame(_ app: XCUIApplication, _ topicName: String, _ title: String) {
        let topic = button(app, containing: topicName); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: title)
        var n = 0
        while !(row.exists && row.isHittable) && n < 10 { app.swipeUp(); n += 1 }
        row.tap()
    }

    private func openReactionsGame(_ app: XCUIApplication, _ title: String) {
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: title)
        var n = 0
        while !(row.exists && row.isHittable) && n < 10 { app.swipeUp(); n += 1 }
        row.tap()
    }

    func test35_NameCondensation() {
        var app = launch(["-freeRounds.name-condensation-ch18", "0", "-firstItem", "nb-claisen"])
        openReactionsGame(app, "Name That Condensation")
        XCTAssertTrue(app.staticTexts["Which reaction made this?"].waitForExistence(timeout: 10))
        shot(app, "11a Name condensation, Claisen")
        // the wrong choices are drawn at random: tap whichever one showed up
        let wrong = ["Crossed Claisen", "Aldol", "Dieckmann", "Crossed aldol", "Michael addition"].first { app.buttons[$0].exists }!
        app.buttons[wrong].tap()
        XCTAssertTrue(app.staticTexts["It's a Claisen"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Made from"].exists)
        shot(app, "11b Name condensation, wrong")
        app.terminate()

        app = launch(["-freeRounds.name-condensation-ch18", "0", "-firstItem", "nb-robinson"])
        openReactionsGame(app, "Name That Condensation")
        XCTAssertTrue(app.buttons["Robinson annulation"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Michael addition"].exists || app.buttons["Aldol"].exists)
        app.buttons["Robinson annulation"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "11c Name condensation, Robinson right")
        XCTAssertTrue(app.buttons["See the mechanism"].exists)
    }

    func test36_DecarbBlitz() {
        var app = launch(["-freeRounds.decarb-blitz-ch18", "0", "-firstItem", "nb-dc-18-10b"])
        openReactionsGame(app, "Decarboxylation Blitz")
        XCTAssertTrue(app.staticTexts["Heat it. Does it lose CO₂?"].waitForExistence(timeout: 10))
        shot(app, "12a Decarb, alpha-keto acid")
        app.buttons["Loses CO₂"].tap()
        XCTAssertTrue(app.staticTexts["It keeps its CO₂"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.otherElements["molecule"].label.contains("carbons marked α"))
        shot(app, "12b Decarb, wrong")
        app.terminate()

        app = launch(["-freeRounds.decarb-blitz-ch18", "0", "-firstItem", "nb-dc-18-10e"])
        openReactionsGame(app, "Decarboxylation Blitz")
        XCTAssertTrue(app.buttons["Loses CO₂"].waitForExistence(timeout: 10))
        app.buttons["Loses CO₂"].tap()
        XCTAssertTrue(app.staticTexts["It keeps its CO₂"].waitForExistence(timeout: 3))
        shot(app, "12b2 Decarb, gamma keto acid")
        app.terminate()

        app = launch(["-freeRounds.decarb-blitz-ch18", "0", "-firstItem", "nb-dc-18-10a"])
        openReactionsGame(app, "Decarboxylation Blitz")
        XCTAssertTrue(app.buttons["Loses CO₂"].waitForExistence(timeout: 10))
        app.buttons["Loses CO₂"].tap()
        shot(app, "12b3 Decarb, right with letters")
        XCTAssertTrue(app.staticTexts["2 of 10"].waitForExistence(timeout: 3))
        shot(app, "12c Decarb, next question")
    }

    /// Ch. 22 reagents: the 4-step alcohol → amine (NH₃ first gets the PCC hint); NaCN on a diazonium salt gets the CuCN hint
    func test47_Ch22Reagents() {
        let sec = "Ch. 22 Amines and Nitriles"
        var app = launch(["-freeRounds.reagents-ch22", "0", "-firstItem", "c22-5b"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        shot(app, "22a Ch22 reagents, alcohol to amine")
        app.buttons["N H 3, ammonia"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'make the aldehyde'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "22b Ch22 reagents, PCC first hint")
        app.buttons["Try again"].tap()
        for r in ["P C C", "N H 3, ammonia", "L i A l H 4", "H 3 O plus"] { app.buttons[r].tap() }
        shot(app, "22c Ch22 reagents, four steps")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "22d Ch22 reagents, correct")
        app.terminate()

        app = launch(["-freeRounds.reagents-ch22", "0", "-firstItem", "c22-8cn"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        app.buttons["N a C N"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'CuCN'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "22e Ch22 reagents, Sandmeyer hint")
        app.buttons["Try again"].tap()
        app.buttons["C u C N"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
    }

    func test48_Ch22Tiles() {
        let app = launch(["-freeRounds.rxn-tiles-ch22", "0"])
        openCh13(app, "Reaction Tiles", section: "Ch. 22 Amines and Nitriles")
        XCTAssertTrue(app.buttons["Scramble Remaining Tiles"].waitForExistence(timeout: 10))
        sleep(1)
        shot(app, "22f Ch22 reaction tiles")
    }

    /// Opens Triangle Reactions (a one-game section, so scroll until its own row can be tapped)
    private var shotTaken = false
    private func openTriangle(_ app: XCUIApplication) {
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Triangle Reactions'")).firstMatch
        var n = 0
        while !(row.exists && row.isHittable) && n < 10 { app.swipeUp(velocity: .slow); n += 1 }
        XCTAssertTrue(row.isHittable, "the Triangle Reactions row")
        row.tap()
        let play = app.buttons["Play game"]
        XCTAssertTrue(play.waitForExistence(timeout: 10))
        if !shotTaken { shot(app, "23 Triangle, intro card"); shotTaken = true }
        play.tap()
    }

    /// Triangle Reactions: the Grignard on 15.5's epoxide (a wrong tap at the more substituted carbon gets the strong-criminal hint),
    /// then the acid + methanol on the same epoxide (right at the more substituted carbon)
    func test49_Triangle() {
        var app = launch(["-freeRounds.triangle-reactions", "0", "-firstItem", "tr-15-5d"])
        openTriangle(app)
        XCTAssertTrue(app.descendants(matching: .any)["site-0"].waitForExistence(timeout: 10))
        shot(app, "23a Triangle, Grignard on an epoxide")
        app.descendants(matching: .any)["site-0"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'strong criminal'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "23b Triangle, wrong carbon hint")
        app.terminate()

        app = launch(["-freeRounds.triangle-reactions", "0", "-firstItem", "tr-15-5b"])
        openTriangle(app)
        XCTAssertTrue(app.descendants(matching: .any)["site-0"].waitForExistence(timeout: 10))
        app.descendants(matching: .any)["site-0"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "23c Triangle, acid and methanol right")
        app.terminate()

        app = launch(["-freeRounds.triangle-reactions", "0", "-firstItem", "tr-11-5c"])
        openTriangle(app)
        XCTAssertTrue(app.descendants(matching: .any)["site-0"].waitForExistence(timeout: 10))
        shot(app, "23d Triangle, bromonium to tap")
        app.descendants(matching: .any)["site-0"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "23e Triangle, bromohydrin right")
        app.terminate()

        app = launch(["-freeRounds.triangle-reactions", "0", "-firstItem", "tr-15-11b"])
        openTriangle(app)
        XCTAssertTrue(app.descendants(matching: .any)["site-0"].waitForExistence(timeout: 10))
        shot(app, "23f Triangle, mercurinium to tap")
    }

    /// Ch. 16 reagents: PCC on a 1° alcohol stops at the aldehyde (hint), chromic acid is right; the dithiane ketone needs two alkylations
    func test37_Ch16Reagents() {
        let sec = "Ch. 16 Carbonyl Compounds"
        var app = launch(["-freeRounds.reagents-ch16", "0", "-firstItem", "c16-d"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        shot(app, "13a Ch16 reagents, alcohol to acid")
        app.buttons["P C C"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'stops at the aldehyde'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "13b Ch16 reagents, PCC hint")
        app.buttons["Try again"].tap()
        app.buttons["N a 2 C r 2 O 7, H 2 S O 4, chromic acid"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        app.terminate()

        app = launch(["-freeRounds.reagents-ch16", "0", "-firstItem", "c16-dith-ket"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        app.buttons["butyl lithium, then R X"].tap(); app.buttons["H g C l 2, H plus, H 2 O"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'second R'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["butyl lithium, then R X"].tap(); app.buttons["butyl lithium, then R X"].tap()
        app.buttons["H g C l 2, H plus, H 2 O"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "13c Ch16 reagents, dithiane ketone")
    }

    func test38_Ch16Tiles() {
        let app = launch(["-freeRounds.rxn-tiles-ch16", "0"])
        openCh13(app, "Reaction Tiles", section: "Ch. 16 Carbonyl Compounds")
        XCTAssertTrue(app.buttons["Scramble Remaining Tiles"].waitForExistence(timeout: 10))
        sleep(1)
        shot(app, "13d Ch16 reaction tiles")
    }

    /// 1.10 App Store screenshots (TEST_RUNNER_SHOT_SET=appstore110): the new games mid-play, as a Plus member
    func testZ2_AppStoreScreens110() throws {
        guard ProcessInfo.processInfo.environment["SHOT_SET"] == "appstore110" else { throw XCTSkip("App Store screenshots only on request") }
        let app = XCUIApplication()
        app.launchArguments = ["-plusDemo", "-completedGames", "1", "-firstItem", "co-u,p33,r08,h04,16k,ar-K"]
        app.launch()
        Thread.sleep(forTimeInterval: 3.5)
        shot(app, "as1 home")
        func back() {
            app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6)
            app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.6)
        }
        func go(_ topic: String, _ game: String, below: String? = nil) {
            let t = button(app, containing: topic); XCTAssertTrue(t.waitForExistence(timeout: 10)); t.tap()
            if let below {
                let anchor = button(app, containing: below)
                var n = 0
                while !(anchor.exists && anchor.isHittable) && n < 8 { app.swipeUp(); n += 1 }
                for _ in 0..<3 {
                    let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", game)).allElementsBoundByIndex
                    if let row = rows.filter({ $0.isHittable && $0.frame.minY > anchor.frame.minY }).min(by: { $0.frame.minY < $1.frame.minY }) {
                        row.tap(); return
                    }
                    app.swipeUp()
                }
            } else {
                let g = button(app, containing: game)
                var n = 0
                while !(g.exists && g.isHittable) && n < 8 { app.swipeUp(); n += 1 }
                g.tap()
            }
        }
        // Build the Product: Carbonyls — ester + CH₃MgBr, built and right, with the book's drawing
        go("Reactions", "Build the Product: Carbonyls")
        XCTAssertTrue(app.buttons["two single bonds"].waitForExistence(timeout: 10))
        app.buttons["two single bonds"].tap()
        app.buttons["O H"].press(forDuration: 0.2, thenDragTo: app.buttons["top spot: empty"])
        app.buttons["C H 3"].press(forDuration: 0.2, thenDragTo: app.buttons["bottom spot: empty"])
        app.buttons["C H 3"].press(forDuration: 0.2, thenDragTo: app.buttons["right spot: O ethyl"])
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "as2 carbonyl build")
        back()
        // Name the Reagents: Carbonyls — two steps picked
        go("Reactions", "Name the Reagents", below: "Build the Product: Carbonyls")
        XCTAssertTrue(app.buttons["C H 3 M g B r"].waitForExistence(timeout: 10))
        app.buttons["C H 3 M g B r"].tap(); app.buttons["H 3 O plus"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "as3 carbonyl reagents")
        back()
        // ¹H Splitting — 2-chloropropane's CH
        go("Spectroscopy", "¹H Splitting")
        XCTAssertTrue(app.buttons["Septet"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.8)
        shot(app, "as4 splitting")
        back()
        // Build the Product: Alkenes — Br₂, anti, right
        go("Reactions", "Build the Product: Alkenes")
        let br = app.buttons["bromine"]; XCTAssertTrue(br.waitForExistence(timeout: 10))
        br.press(forDuration: 0.2, thenDragTo: app.buttons["methyl carbon, down: empty"])
        br.press(forDuration: 0.2, thenDragTo: app.buttons["other carbon, up: empty"])
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "as5 alkene build")
        back()
        // Build the Product: Aromatics — ethylbenzene nitration, NO₂ placed para
        go("Reactions", "Build the Product: Aromatics")
        XCTAssertTrue(app.buttons["N O 2, nitro"].waitForExistence(timeout: 10))
        app.buttons["N O 2, nitro"].tap(); app.buttons["para: empty"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "as9 aromatic build")
        back()
        // Side-Chain Classes
        go("Biochemistry", "Side-Chain Classes")
        Thread.sleep(forTimeInterval: 1.5)
        shot(app, "as6 side chains")
        back()
        // Which Mechanism?
        go("Reactions", "Which Mechanism?")
        XCTAssertTrue(app.staticTexts["1 of 10"].waitForExistence(timeout: 10)); Thread.sleep(forTimeInterval: 1)
        shot(app, "as7 which mechanism")
        back()
        // ¹H Chemical Shifts, just after a right answer
        go("Spectroscopy", "¹H Chemical Shifts")
        let bar = app.buttons.containing(NSPredicate(format: "label BEGINSWITH '9–10 ppm'")).firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 10)); Thread.sleep(forTimeInterval: 0.8)
        bar.tap(); Thread.sleep(forTimeInterval: 0.45)
        shot(app, "as8 chemical shifts")
    }

    /// 1.11 App Store screenshots: one fresh launch per screen, Plus unlocked
    func testZ3_AppStoreScreens111() throws {
        guard ProcessInfo.processInfo.environment["SHOT_SET"] == "appstore111" else { throw XCTSkip("App Store screenshots only on request") }
        func start(_ first: String) -> XCUIApplication {
            let app = XCUIApplication()
            app.launchArguments = ["-plusDemo", "-completedGames", "1", "-firstItem", first]
            app.launch(); Thread.sleep(forTimeInterval: 2.5)
            let noTrack = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Ask App Not to Track"]
            if noTrack.exists { noTrack.tap(); Thread.sleep(forTimeInterval: 1) }
            return app
        }
        func site(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id] }
        var app = start("co-u")
        Thread.sleep(forTimeInterval: 1)
        shot(app, "as1 home")
        app.terminate()

        // Ch. 8 Draw the Arrow: Grignard + acetone, answered
        app = start("ar-grignard-acetone")
        openTopicGame(app, "Basics", "Draw the Arrow")
        XCTAssertTrue(site(app, "site-1").waitForExistence(timeout: 10))
        shot(app, "as2q arrow question")
        site(app, "site-1").tap(); site(app, "site-12").tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as2 arrow")
        app.terminate()

        // Ch. 4 Where Does the Charge Go?: 4.4, right set picked, then checked
        app = start("rs-4-4")
        openTopicGame(app, "Basics", "Where Does the Charge Go")
        XCTAssertTrue(site(app, "site-0").waitForExistence(timeout: 10))
        for i in [0, 2, 4] { site(app, "site-\(i)").tap() }
        Thread.sleep(forTimeInterval: 0.4)
        shot(app, "as3q charge picked")
        button(app, containing: "Check").tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as3 charge")
        app.terminate()

        // Ch. 5 Which Is Stronger?
        app = start("ab-sp-sp2-sp3")
        openTopicGame(app, "Basics", "Which Is Stronger")
        XCTAssertTrue(site(app, "choice-0").waitForExistence(timeout: 10)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as4q acid question")
        site(app, "choice-0").tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as4 acid")
        app.terminate()

        // Ch. 15 Name the Reagents: bromohydrin route picked
        app = start("c15-4a")
        openCh13(app, "Name the Reagents", section: "Ch. 15 Ethers & Epoxides")
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        for r in ["B r 2 in water", "N a O H"] { app.buttons[r].tap() }
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "as5 ch15 reagents")
        app.terminate()

        // Triangle Reactions: bromonium opened by water
        app = start("tr-11-5c")
        openTriangle(app)
        XCTAssertTrue(site(app, "site-0").waitForExistence(timeout: 10))
        shot(app, "as6q triangle question")
        site(app, "site-0").tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as6 triangle")
        app.terminate()

        // Ch. 18 Find the New Bond: Robinson annulation, both bonds
        app = start("nb-robinson")
        openReactionsGame(app, "Find the New Bond")
        XCTAssertTrue(site(app, "bond-6").waitForExistence(timeout: 10))
        shot(app, "as7q robinson question")
        site(app, "bond-6").tap(); site(app, "bond-10").tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as7 robinson")
        app.terminate()

        // Ch. 19 Diels–Alder: endo, both bonds found, "Made from"
        app = start("nb-da-endo")
        openReactionsGame(app, "Diels–Alder")
        XCTAssertTrue(site(app, "bond-1").waitForExistence(timeout: 10))
        shot(app, "as8q diels-alder question")
        site(app, "bond-1").tap(); site(app, "bond-6").tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as8 diels-alder")
        app.terminate()

        // Ch. 20 Aromaticity: cyclooctatetraene dianion
        app = start("arom-cot-dianion")
        openTopicGame(app, "Basics", "Antiaromatic")
        XCTAssertTrue(app.buttons["Aromatic"].waitForExistence(timeout: 10)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as9q aromatic question")
        app.buttons["Aromatic"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "as9 aromatic")
        app.terminate()

        // Build the Product: Carbonyls (from 1.10)
        app = start("co-u")
        openReactionsGame(app, "Build the Product: Carbonyls")
        XCTAssertTrue(app.buttons["two single bonds"].waitForExistence(timeout: 10))
        app.buttons["two single bonds"].tap()
        app.buttons["O H"].press(forDuration: 0.2, thenDragTo: app.buttons["top spot: empty"])
        app.buttons["C H 3"].press(forDuration: 0.2, thenDragTo: app.buttons["bottom spot: empty"])
        app.buttons["C H 3"].press(forDuration: 0.2, thenDragTo: app.buttons["right spot: O ethyl"])
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "as10 carbonyl build")
    }

    /// Ch. 1 Memorize the Periodic Table (free): drag, tap, the look-alike hint, every mnemonic, then the timed 16
    func test60_PeriodicTable() {
        let app = launch(["-periodicTable.steps", "0", "-periodicTable.best", "0", "-freeRounds.acid-base-ch5", "0"])
        openTopicGame(app, "Basics", "Memorize the Periodic Table")
        func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
        func put(_ s: String, _ spot: String) {
            if !el("tile-\(s)").isHittable { app.swipeUp() }
            el("tile-\(s)").tap()
            if !el("spot-\(spot)").isHittable { app.swipeDown() }
            el("spot-\(spot)").tap()
        }
        func drag(_ s: String, _ spot: String) {
            let to = el("spot-\(spot)").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: 0, dy: 44))
            el("tile-\(s)").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1, thenDragTo: to)
        }
        func says(_ text: String) -> Bool {
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 3)
        }
        XCTAssertTrue(button(app, containing: "H He").waitForExistence(timeout: 10))
        shot(app, "40a Table, menu")
        button(app, containing: "H He").tap()
        XCTAssertTrue(el("tile-H").waitForExistence(timeout: 5))
        shot(app, "40b Table, H He")
        drag("H", "H"); XCTAssertTrue(says("H is hydrogen"))
        drag("He", "He"); XCTAssertTrue(says("That's it!"))
        app.buttons["From memory"].tap()
        put("He", "H"); XCTAssertTrue(says("He is the top right corner"))
        put("H", "H"); put("He", "He")
        app.buttons["Next mnemonic"].tap()

        let row = ["Li", "Be", "B", "C", "N", "O", "F", "Ne"]
        shot(app, "40c Table, LiBe BCNOFNe")
        // drags into neighboring spots have to land in the right one
        for s in row { drag(s, s); XCTAssertTrue(s == "Ne" || says("\(s) is ")) }
        XCTAssertTrue(says("That's it!")); app.buttons["From memory"].tap()
        put("N", "O"); XCTAssertTrue(says("N comes right after C"))
        shot(app, "40d Table, wrong spot")
        for s in row { put(s, s) }
        XCTAssertTrue(says("1 miss")); app.buttons["Next mnemonic"].tap()

        let halogens = ["F", "Cl", "Br", "I", "At"]
        shot(app, "40e Table, halogens")
        for s in halogens { put(s, s) }
        app.buttons["From memory"].tap()
        put("B", "Br"); XCTAssertTrue(says("B is boron, so it isn't a halogen"))
        shot(app, "40f Table, B is not Br")
        for s in halogens { put(s, s) }
        app.buttons["Next mnemonic"].tap()

        shot(app, "40g Table, NO PeaS")
        for s in ["N", "O", "P", "S"] { put(s, s) }
        app.buttons["From memory"].tap()
        for s in ["N", "O", "P", "S"] { put(s, s) }
        app.buttons["All 16 from memory"].tap()

        XCTAssertTrue(says("Each miss adds 5 seconds"))
        shot(app, "40h Table, all 16")
        put("Cl", "C"); XCTAssertTrue(says("Cl doesn't go there"))
        put("Cl", "C"); XCTAssertTrue(says("Cl is chlorine. C is carbon."))
        for s in row + ["H", "He", "Cl", "Br", "I"] { put(s, s) }
        shot(app, "40i Table, nearly done")
        for s in ["At", "P", "S"] { put(s, s) }
        XCTAssertTrue(says("New best time")); XCTAssertTrue(says("added 10 seconds"))
        shot(app, "40j Table, finished")
    }

    /// 1.13 App Store screenshots: home (new count) and Ch. 1 Memorize the Periodic Table, partly filled in
    func testZ6_AppStoreScreens113() throws {
        guard ProcessInfo.processInfo.environment["SHOT_SET"] == "appstore113" else { throw XCTSkip("App Store screenshots only on request") }
        let app = XCUIApplication()
        app.launchArguments = ["-plusDemo", "-completedGames", "1", "-lastGame", "game1"]
        app.launch(); Thread.sleep(forTimeInterval: 3.5)
        shot(app, "home")
        openTopicGame(app, "Basics", "Memorize the Periodic Table")
        XCTAssertTrue(button(app, containing: "All 16 from memory").waitForExistence(timeout: 10))
        button(app, containing: "All 16 from memory").tap()
        func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
        for s in ["H", "He", "Li", "Be", "B", "C", "N", "O"] { el("tile-\(s)").tap(); el("spot-\(s)").tap() }
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "periodic table")
    }

    /// 1.12 App Store screenshots: home (new count) and Ch. 6 Build the Chair, built right
    func testZ5_AppStoreScreens112() throws {
        guard ProcessInfo.processInfo.environment["SHOT_SET"] == "appstore112" else { throw XCTSkip("App Store screenshots only on request") }
        func start(_ first: String) -> XCUIApplication {
            let app = XCUIApplication()
            app.launchArguments = ["-plusDemo", "-completedGames", "1", "-firstItem", first]
            app.launch(); Thread.sleep(forTimeInterval: 2.5)
            let noTrack = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Ask App Not to Track"]
            if noTrack.exists { noTrack.tap(); Thread.sleep(forTimeInterval: 1) }
            return app
        }
        var app = start("co-u")
        Thread.sleep(forTimeInterval: 1)
        shot(app, "as1 home")
        app.terminate()

        app = start("ch-t13ipme")
        openTopicGame(app, "Basics", "Build the Chair")
        XCTAssertTrue(app.buttons["upper left carbon, equatorial down: empty"].waitForExistence(timeout: 10))
        app.buttons["isopropyl"].tap(); app.buttons["upper left carbon, equatorial down: empty"].tap()
        app.buttons["methyl"].tap(); app.buttons["right carbon, axial up: empty"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        shot(app, "ch6 chair built")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3)); Thread.sleep(forTimeInterval: 0.6)
        shot(app, "ch6 chair correct")
    }

    /// App Store screenshot: the free Functional Groups tile game
    func testZ4_TilesShot() throws {
        guard ProcessInfo.processInfo.environment["SHOT_SET"] == "tiles" else { throw XCTSkip("App Store screenshots only on request") }
        let app = XCUIApplication()
        app.launchArguments = ["-plusDemo", "-completedGames", "1"]
        app.launch(); Thread.sleep(forTimeInterval: 2.5)
        let noTrack = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Ask App Not to Track"]
        if noTrack.exists { noTrack.tap(); Thread.sleep(forTimeInterval: 1) }
        openTopicGame(app, "Basics", "Functional Groups")
        Thread.sleep(forTimeInterval: 2)
        shot(app, "tiles start")
    }

    /// Ch. 6 Build the Chair: trans-1-isopropyl-3-methyl. Cis first (hint), then the less stable chair (hint), then right.
    func test54_ChairBuild() {
        var app = launch(["-freeRounds.build-chair", "0", "-firstItem", "ch-t13ipme"])
        openTopicGame(app, "Basics", "Build the Chair")
        let c1eq = app.buttons["upper left carbon, equatorial down: empty"]
        XCTAssertTrue(c1eq.waitForExistence(timeout: 10))
        shot(app, "30a Chair, empty")
        func put(_ piece: String, _ spot: String) {
            app.buttons[piece].tap(); app.buttons[spot].tap()
        }
        put("isopropyl", "upper left carbon, equatorial down: empty")
        put("methyl", "right carbon, equatorial down: empty")
        shot(app, "30b Chair, cis built")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "that's cis")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "30c Chair, cis hint")
        app.buttons["Try again"].tap()
        // the less stable chair: isopropyl axial (up), methyl equatorial (down)
        app.buttons["Clear"].tap()
        put("isopropyl", "upper left carbon, axial up: empty")
        put("methyl", "right carbon, equatorial down: empty")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'isopropyl is axial'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "30d Chair, less stable hint")
        app.buttons["Try again"].tap()
        app.buttons["Clear"].tap()
        put("isopropyl", "upper left carbon, equatorial down: empty")
        put("methyl", "right carbon, axial up: empty")
        shot(app, "30e Chair, right built")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Correct on try 3"].waitForExistence(timeout: 3))
        shot(app, "30f Chair, right")
        app.swipeUp()
        shot(app, "30g Chair, flip compare")
        app.terminate()

        // a tie: cis-1,2-dimethyl, either chair
        app = launch(["-freeRounds.build-chair", "0", "-firstItem", "ch-c12me"])
        openTopicGame(app, "Basics", "Build the Chair")
        XCTAssertTrue(c1eq.waitForExistence(timeout: 10))
        put("methyl", "upper left carbon, axial up: empty")
        put("methyl", "upper middle carbon, equatorial up: empty")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        app.swipeUp()
        shot(app, "30h Chair, tie")
        app.terminate()

        // the book's 6.25 b, shown
        app = launch(["-freeRounds.build-chair", "0", "-firstItem", "ch-6-25b"])
        openTopicGame(app, "Basics", "Build the Chair")
        XCTAssertTrue(c1eq.waitForExistence(timeout: 10))
        put("t-butyl", "upper left carbon, axial up: empty")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'calls for one t-butyl and one propyl'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Show answer"].tap()
        XCTAssertTrue(app.staticTexts["The most stable chair"].waitForExistence(timeout: 3))
        shot(app, "30i Chair, 6.25b answer")
        app.swipeUp()
        shot(app, "30j Chair, 6.25b flip")
    }

    /// Ch. 6 Chair Flip: trans-1-isopropyl-3-methyl. Keep the isopropyl axial (hint), then flip right, then pick the flipped chair.
    func test55_ChairFlip() {
        var app = launch(["-freeRounds.chair-flip", "0", "-firstItem", "cf-t13ipme"])
        openTopicGame(app, "Basics", "Chair Flip")
        let c1ax = app.buttons["carbon 1, axial down: empty"]
        XCTAssertTrue(c1ax.waitForExistence(timeout: 10))
        shot(app, "31a Flip, start")
        func put(_ piece: String, _ spot: String) { app.buttons[piece].tap(); app.buttons[spot].tap() }
        put("isopropyl", "carbon 1, axial down: empty")
        put("methyl", "carbon 3, axial down: empty")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "still axial")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "31b Flip, kept axial hint")
        app.buttons["Try again"].tap()
        app.buttons["Clear"].tap()
        put("isopropyl", "carbon 1, equatorial up: empty")
        put("methyl", "carbon 3, axial down: empty")
        shot(app, "31c Flip, built")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Flipped right on try 2"].waitForExistence(timeout: 3))
        shot(app, "31d Flip, pick")
        app.buttons["Flipped chair"].tap()
        XCTAssertTrue(app.staticTexts["Right chair"].waitForExistence(timeout: 3))
        shot(app, "31e Flip, picked")
        app.terminate()

        // a clean one: trans-1,4-dimethyl diaxial → diequatorial
        app = launch(["-freeRounds.chair-flip", "0", "-firstItem", "cf-t14me"])
        openTopicGame(app, "Basics", "Chair Flip")
        XCTAssertTrue(app.buttons["carbon 1, equatorial up: empty"].waitForExistence(timeout: 10))
        put("methyl", "carbon 1, equatorial up: empty")
        put("methyl", "carbon 4, equatorial down: empty")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Flipped right!"].waitForExistence(timeout: 3))
        app.buttons["Flipped chair"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "31f Flip, trans-1,4 correct")
        app.terminate()

        // wrong carbon hint
        app = launch(["-freeRounds.chair-flip", "0", "-firstItem", "cf-me-ax"])
        openTopicGame(app, "Basics", "Chair Flip")
        XCTAssertTrue(app.buttons["carbon 2, equatorial down: empty"].waitForExistence(timeout: 10))
        put("methyl", "carbon 2, equatorial down: empty")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "stays on carbon 1")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "31g Flip, wrong carbon hint")
    }

    /// Draw the Chair: drags out bonds from each carbon. Directions come from the carbons' own positions:
    /// axial straight up (up carbons, odd) or down; equatorial parallel to the ring bond one carbon over.
    func test56_ChairDraw() {
        let app = launch(["-freeRounds.draw-chair", "0"])
        openTopicGame(app, "Basics", "Draw the Chair")
        let c0 = app.descendants(matching: .any)["pen-carbon-0"]
        XCTAssertTrue(c0.waitForExistence(timeout: 10))
        shot(app, "32a Draw, empty")
        func pos(_ k: Int) -> CGPoint { let f = app.descendants(matching: .any)["pen-carbon-\(k % 6)"].frame; return CGPoint(x: f.midX, y: f.midY) }
        func axial(_ k: Int) -> CGVector { CGVector(dx: 0, dy: k % 2 == 1 ? -55 : 55) }
        func eq(_ k: Int) -> CGVector {
            let a = pos(k + 1), b = pos(k + 2), l = hypot(b.x - a.x, b.y - a.y)
            var d = CGVector(dx: (b.x - a.x) / l * 55, dy: (b.y - a.y) / l * 55)
            if (d.dy > 0) != (k % 2 == 1) { d = CGVector(dx: -d.dx, dy: -d.dy) }
            return d
        }
        func draw(_ k: Int, _ v: CGVector) {
            let s = app.descendants(matching: .any)["pen-carbon-\(k)"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            s.press(forDuration: 0.05, thenDragTo: s.withOffset(v))
        }
        func has(_ text: String) -> Bool { app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 3) }

        // 6.19 axial: carbon 2 (a down carbon) drawn up
        for k in 0..<6 { draw(k, k == 2 ? CGVector(dx: 0, dy: -55) : axial(k)) }
        app.buttons["Check"].tap()
        XCTAssertTrue(has("is a down carbon, so its axial bond goes straight down"))
        shot(app, "32b Draw, axial wrong way")
        app.buttons["Try again"].tap()
        draw(2, axial(2))
        shot(app, "32c Draw, axial built")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Right on try 2"].waitForExistence(timeout: 3))
        app.buttons["Next"].tap()

        // 6.20 equatorial: carbon 5 leaned the wrong way (the book's "down right"), then the M and W
        XCTAssertTrue(c0.waitForExistence(timeout: 5))
        for k in 0..<6 { let v = eq(k); draw(k, k == 5 ? CGVector(dx: -v.dx, dy: v.dy) : v) }
        app.buttons["Check"].tap()
        XCTAssertTrue(has("Look for the “M” and “W”"))
        shot(app, "32d Draw, M and W hint")
        app.buttons["Try again"].tap()
        draw(5, eq(5))
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Right on try 2"].waitForExistence(timeout: 3))
        shot(app, "32e Draw, equatorial right")
        app.buttons["Next"].tap()

        // 6.21 all twelve, clean
        XCTAssertTrue(c0.waitForExistence(timeout: 5))
        for k in 0..<6 { draw(k, axial(k)); draw(k, eq(k)) }
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "32f Draw, all twelve")
        app.buttons["Next"].tap()

        // flipped chair, axial, clean
        XCTAssertTrue(c0.waitForExistence(timeout: 5))
        for k in 0..<6 { draw(k, axial(k)) }
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        app.buttons["Next"].tap()

        // flipped chair, equatorial: carbon 0 (a down carbon) drawn down; a missing one; then Show answer
        XCTAssertTrue(c0.waitForExistence(timeout: 5))
        for k in 0..<5 { let v = eq(k); draw(k, k == 0 ? CGVector(dx: -v.dx, dy: -v.dy) : v) }
        app.buttons["Check"].tap()
        XCTAssertTrue(has("For every up carbon, an equatorial bond is drawn down"))
        shot(app, "32g Draw, flipped wrong side")
        app.buttons["Show answer"].tap()
        XCTAssertTrue(app.staticTexts["Here's the chair"].waitForExistence(timeout: 3))
        shot(app, "32h Draw, flipped answer")
        app.buttons["Next"].tap()

        // flipped chair, all twelve
        XCTAssertTrue(c0.waitForExistence(timeout: 5))
        for k in 0..<6 { draw(k, axial(k)); draw(k, eq(k)) }
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "32i Draw, flipped all twelve")
    }

    /// Newman Projections: build butane anti (gauche first), 2-methylpentane most stable, totally eclipsed after
    /// picking staggered, a name-it round, and Show answer.
    func test57_Newman() {
        func open(_ first: String) -> XCUIApplication {
            let app = launch(["-freeRounds.newman", "0", "-firstItem", first])
            openTopicGame(app, "Basics", "Newman Projections")
            return app
        }
        func tile(_ app: XCUIApplication, _ start: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch }
        func spot(_ app: XCUIApplication, _ name: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ":")).firstMatch }
        func put(_ app: XCUIApplication, _ piece: String, _ where_: String) { tile(app, piece).tap(); spot(app, where_).tap() }
        func has(_ app: XCUIApplication, _ text: String) -> Bool { app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 3) }

        var app = open("bu-anti")
        XCTAssertTrue(app.buttons["Staggered"].waitForExistence(timeout: 10))
        shot(app, "33a Newman, start")
        app.buttons["Staggered"].tap()
        put(app, "CH₃, methyl", "front bond at 12 o'clock")
        put(app, "CH₃, methyl", "back bond at 2 o'clock")
        shot(app, "33b Newman, gauche built")
        app.buttons["Check"].tap()
        XCTAssertTrue(has(app, "That's gauche"))
        shot(app, "33c Newman, that's gauche")
        app.buttons["Try again"].tap()
        spot(app, "back bond at 2 o'clock").tap()
        put(app, "CH₃, methyl", "back bond at 6 o'clock")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Right on try 2"].waitForExistence(timeout: 3))
        shot(app, "33d Newman, anti right")
        app.terminate()

        app = open("mpe-most")
        XCTAssertTrue(app.buttons["Staggered"].waitForExistence(timeout: 10))
        app.buttons["Staggered"].tap()
        put(app, "CH₃, methyl", "front bond at 12 o'clock")
        put(app, "CH₃, methyl", "front bond at 4 o'clock")
        put(app, "CH₂CH₃, ethyl", "back bond at 2 o'clock")
        app.buttons["Check"].tap()
        XCTAssertTrue(has(app, "farther apart"))
        shot(app, "33e Newman, not lowest")
        app.buttons["Try again"].tap()
        spot(app, "back bond at 2 o'clock").tap()
        put(app, "CH₂CH₃, ethyl", "back bond at 6 o'clock")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Right on try 2"].waitForExistence(timeout: 3))
        shot(app, "33f Newman, 2-methylpentane right")
        app.terminate()

        // left-side labels: CH₃CH₂–, CH₃CH₂CH₂– (Chad 12-08), shrunk to fit
        app = open("mpe-most")
        XCTAssertTrue(app.buttons["Staggered"].waitForExistence(timeout: 10))
        app.buttons["Staggered"].tap()
        put(app, "CH₂CH₃, ethyl", "back bond at 10 o'clock")
        shot(app, "33k Newman, ethyl on the left")
        app.terminate()
        app = open("pe-c1c2")
        XCTAssertTrue(app.buttons["Staggered"].waitForExistence(timeout: 10))
        app.buttons["Staggered"].tap()
        put(app, "CH₂CH₂CH₃, propyl", "front bond at 8 o'clock")
        shot(app, "33l Newman, propyl on the left")
        app.terminate()

        app = open("bu-tot")
        XCTAssertTrue(app.buttons["Staggered"].waitForExistence(timeout: 10))
        app.buttons["Staggered"].tap()
        put(app, "CH₃, methyl", "front bond at 12 o'clock")
        put(app, "CH₃, methyl", "back bond at 6 o'clock")
        app.buttons["Check"].tap()
        XCTAssertTrue(has(app, "Eclipsed forms have each back bond lined up"))
        app.buttons["Try again"].tap()
        app.buttons["Eclipsed"].tap()
        spot(app, "back bond at 12 o'clock").tap()
        put(app, "CH₃, methyl", "back bond at 12 o'clock")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts["Right on try 2"].waitForExistence(timeout: 3))
        shot(app, "33g Newman, totally eclipsed")
        app.terminate()

        app = open("n-bu-gauche")
        XCTAssertTrue(app.buttons["Anti"].waitForExistence(timeout: 10))
        shot(app, "33h Newman, name it")
        app.buttons["Anti"].tap()
        XCTAssertTrue(app.staticTexts["It's gauche"].waitForExistence(timeout: 3))
        shot(app, "33i Newman, it's gauche")
        app.terminate()

        app = open("dmb-most")
        XCTAssertTrue(app.buttons["Eclipsed"].waitForExistence(timeout: 10))
        app.buttons["Eclipsed"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(has(app, "The most stable conformation is staggered"))
        app.buttons["Show answer"].tap()
        XCTAssertTrue(app.staticTexts["Here's one answer"].waitForExistence(timeout: 3))
        shot(app, "33j Newman, shown")
    }

    /// Name the Alkane: 2,3-dimethylhexane step by step (short chain, wrong end, missing di-), then a fix-the-name round.
    func test58_AlkaneName() {
        var app = launch(["-freeRounds.name-alkane", "0", "-firstItem", "6-2b"])
        openTopicGame(app, "Basics", "Name the Alkane")
        func atom(_ i: Int) -> XCUIElement { app.buttons["atom-\(i)"] }
        func has(_ text: String) -> Bool { app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 3) }
        XCTAssertTrue(atom(0).waitForExistence(timeout: 10))
        shot(app, "34a Alkane, start")
        for i in [1, 0, 2, 3] { atom(i).tap() }
        app.buttons["Check chain"].tap()
        XCTAssertTrue(has("Longer base chains exist"))
        shot(app, "34b Alkane, longer chains exist")
        app.buttons["Clear"].tap()
        for i in [3, 2, 0, 5, 6, 7] { atom(i).tap() }
        app.buttons["Check chain"].tap()
        XCTAssertTrue(app.staticTexts["Step 2: Number it"].waitForExistence(timeout: 3))
        atom(7).tap()
        XCTAssertTrue(has("end closest to a substituent"))
        shot(app, "34c Alkane, wrong end")
        atom(3).tap()
        XCTAssertTrue(app.staticTexts["Step 3: Name it"].waitForExistence(timeout: 3))
        for t in ["2", "3", "methyl", "hexane"] { app.buttons[t].tap() }
        app.buttons["Check name"].tap()
        XCTAssertTrue(has("di = 2"))
        shot(app, "34d Alkane, needs di")
        app.buttons["Back"].tap(); app.buttons["Back"].tap()
        for t in ["di", "methyl", "hexane"] { app.buttons[t].tap() }
        app.buttons["Check name"].tap()
        XCTAssertTrue(has("2,3-dimethylhexane"))
        shot(app, "34e Alkane, named")
        app.terminate()

        app = launch(["-freeRounds.name-alkane", "0", "-firstItem", "fx-6-2-3-alpha"])
        openTopicGame(app, "Basics", "Name the Alkane")
        XCTAssertTrue(app.buttons["Not in alphabetical order"].waitForExistence(timeout: 10))
        shot(app, "34f Alkane, fix the name")
        app.buttons["Not in alphabetical order"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "34g Alkane, fixed")
    }

    /// Cycloalkanes in Name the Alkane: base ring, number #1 then #2 (tie → alphabet, short way), cis/trans tiles
    func test59_AlkaneRing() {
        var app = launch(["-freeRounds.name-alkane", "0", "-firstItem", "6-14a"])
        openTopicGame(app, "Basics", "Name the Alkane")
        func atom(_ i: Int) -> XCUIElement { app.buttons["atom-\(i)"] }
        func has(_ text: String) -> Bool { app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 3) }
        XCTAssertTrue(app.staticTexts["Step 1: Find the base ring"].waitForExistence(timeout: 10))
        shot(app, "35a Ring, start")
        for i in [0, 1, 5, 4, 3, 2] { atom(i).tap() }
        app.buttons["Check chain"].tap()
        XCTAssertTrue(app.staticTexts["Step 2: Number the ring"].waitForExistence(timeout: 3))
        atom(3).tap()
        XCTAssertTrue(has("first in the alphabet"))
        shot(app, "35b Ring, tie goes to the alphabet")
        atom(5).tap()
        XCTAssertTrue(app.staticTexts["Now tap the carbon that should be #2."].waitForExistence(timeout: 3))
        atom(1).tap()
        XCTAssertTrue(has("the short way"))
        shot(app, "35c Ring, long way")
        atom(4).tap()
        XCTAssertTrue(app.staticTexts["Step 3: Name it"].waitForExistence(timeout: 3))
        for t in ["cis", "1", "ethyl", "3", "propyl", "cyclohexane"] { app.buttons[t].tap() }
        app.buttons["Check name"].tap()
        XCTAssertTrue(has("opposite faces"))
        shot(app, "35d Ring, cis or trans")
        for _ in 0..<6 { app.buttons["Back"].tap() }
        for t in ["trans", "1", "ethyl", "3", "propyl", "cyclohexane"] { app.buttons[t].tap() }
        app.buttons["Check name"].tap()
        XCTAssertTrue(has("trans-1-ethyl-3-propylcyclohexane"))
        shot(app, "35e Ring, named")
        app.terminate()

        app = launch(["-freeRounds.name-alkane", "0", "-firstItem", "6-13c"])
        openTopicGame(app, "Basics", "Name the Alkane")
        XCTAssertTrue(atom(7).waitForExistence(timeout: 10))
        for i in [7, 8, 9] { atom(i).tap() }
        app.buttons["Check chain"].tap()
        XCTAssertTrue(has("Pick the bigger ring"))
        shot(app, "35f Ring, bigger ring")
        app.buttons["Clear"].tap()
        for i in [0, 1, 6, 5, 4, 3, 2] { atom(i).tap() }
        app.buttons["Check chain"].tap()
        XCTAssertTrue(app.staticTexts["Step 3: Name it"].waitForExistence(timeout: 3))
        for t in ["cyclopropyl", "cycloheptane"] { app.buttons[t].tap() }
        app.buttons["Check name"].tap()
        XCTAssertTrue(has("cyclopropylcycloheptane"))
        shot(app, "35g Ring, two rings named")
        app.terminate()

        app = launch(["-freeRounds.name-alkane", "0", "-firstItem", "fx-6-12c-stereo"])
        openTopicGame(app, "Basics", "Name the Alkane")
        XCTAssertTrue(app.buttons["cis and trans are mixed up"].waitForExistence(timeout: 10))
        shot(app, "35h Ring, fix the name")
        app.buttons["cis and trans are mixed up"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 3))
        shot(app, "35i Ring, fixed")
    }

    private func openAlcohols(_ app: XCUIApplication) {
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Build the Product: Alcohols")
        var n = 0
        while !(row.exists && row.isHittable) && n < 8 { app.swipeUp(); n += 1 }
        row.tap()
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
    }

    /// Alcohols: 1° + chromic acid — C=O with H on the right gets "not far enough", OH on the right is right.
    /// 3° + PCC: No reaction. 3° + HBr: Br on top.
    func test26_AlcoholBuild() {
        var app = launch(["-freeRounds.build-alcohol", "0", "-firstItem", "al-x"])
        openAlcohols(app)
        shot(app, "90 Alcohols, 1° + chromic acid")
        app.buttons["the top becomes C double bond O"].tap()
        XCTAssertTrue(app.buttons["right spot: H"].waitForExistence(timeout: 3))
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Not far enough'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "91 Alcohols, not far enough")
        app.buttons["Try again"].tap()
        app.buttons["O H"].tap(); app.buttons["right spot: H"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "92 Alcohols, acid correct")
        app.terminate()

        app = launch(["-freeRounds.build-alcohol", "0", "-firstItem", "al-w"])
        openAlcohols(app)
        app.buttons["the top becomes C double bond O"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'no H on the carbon'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["No reaction"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "93 Alcohols, 3° no reaction")
        app.terminate()

        app = launch(["-freeRounds.build-alcohol", "0", "-firstItem", "al-i"])
        openAlcohols(app)
        app.buttons["bromine"].tap(); app.buttons["top spot: O H"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct!'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "94 Alcohols, 3° bromide correct")
    }

    /// Alcohol reagents: HBr on a 2° alcohol gets the "HX works best on 3°" hint; PBr₃ is right. Then the alkane:
    /// LiAlH₄ alone gets the poor-leaving-group hint; TsCl, then LiAlH₄ is right.
    func test27_AlcoholReagents() {
        func open(_ first: String) -> XCUIApplication {
            let app = launch(["-freeRounds.reagents-alcohol", "0", "-firstItem", first])
            let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
            let build = button(app, containing: "Build the Product: Alcohols")
            var n = 0
            while !(build.exists && build.isHittable) && n < 8 { app.swipeUp(); n += 1 }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
            let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Name the Reagents'")).allElementsBoundByIndex
            let below = rows.filter { $0.isHittable && $0.frame.minY > build.frame.minY }
            XCTAssertFalse(below.isEmpty, "the Ch. 14 Name the Reagents row")
            below.min { $0.frame.minY < $1.frame.minY }?.tap()
            XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
            return app
        }
        var app = open("alr-h")
        shot(app, "95 Alcohol reagents, 2° bromide")
        app.buttons["H B r"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'HX works best on 3°'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "96 Alcohol reagents, HX hint")
        app.buttons["Try again"].tap()
        app.buttons["P B r 3"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "97 Alcohol reagents, PBr3 correct")
        app.terminate()

        app = open("alr-aa")
        app.buttons["L i A l H 4"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'poor leaving group'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["T s C l with pyridine"].tap()
        app.buttons["L i A l H 4"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "98 Alcohol reagents, two steps correct")
        app.terminate()

        app = open("alr-cc")
        shot(app, "99 Alcohol reagents, diol cleavage")
    }

    private func openAromatics(_ app: XCUIApplication) {
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        let row = button(app, containing: "Build the Product: Aromatics")
        var n = 0
        while !(row.exists && row.isHittable) && n < 8 { app.swipeUp(); n += 1 }
        row.tap()
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
    }

    /// Aromatics: ethylbenzene + HNO₃ — NO₂ meta gets the o,p hint, para is right. Anisole Birch: vertical gets the
    /// donor hint, slanted is right. Benzaldehyde + Friedel–Crafts: No reaction. Nitrobenzene + Fe/HCl: NH₂ on top.
    func test25_AromaticBuild() {
        var app = launch(["-freeRounds.build-aromatic", "0", "-firstItem", "ar-K"])
        openAromatics(app)
        shot(app, "83 Aromatics, ethylbenzene nitration")
        app.buttons["N O 2, nitro"].tap(); app.buttons["meta, right: empty"].tap()
        XCTAssertTrue(app.buttons["meta, right: N O 2, nitro"].waitForExistence(timeout: 3))
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'ortho, para director'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "84 Aromatics, o-p hint")
        app.buttons["Try again"].tap()
        app.buttons["meta, right: N O 2, nitro"].tap()
        app.buttons["N O 2, nitro"].tap(); app.buttons["para: empty"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "85 Aromatics, para correct")
        app.terminate()

        app = launch(["-freeRounds.build-aromatic", "0", "-firstItem", "ar-W"])
        openAromatics(app)
        app.buttons["1,4-diene, double bonds on the vertical sides"].tap()
        shot(app, "86 Aromatics, anisole Birch vertical")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'donates electrons'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        app.buttons["1,4-diene, slanted double bonds, one at the top carbon"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "87 Aromatics, anisole Birch correct")
        app.terminate()

        app = launch(["-freeRounds.build-aromatic", "0", "-firstItem", "ar-M"])
        openAromatics(app)
        app.buttons["No reaction"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct!'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "88 Aromatics, no reaction")
        app.terminate()

        app = launch(["-freeRounds.build-aromatic", "0", "-firstItem", "ar-I"])
        openAromatics(app)
        app.buttons["N H 2, amino"].tap(); app.buttons["top carbon: N O 2, nitro"].tap()
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct!'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "89 Aromatics, aniline correct")
    }

    /// Ch. 9 and Ch. 10 are separate sections; Ch. 10's Name the Reagents and Reaction Tiles open
    func test50_Ch10Split() {
        let app = launch([])
        let topic = button(app, containing: "Reactions"); XCTAssertTrue(topic.waitForExistence(timeout: 10)); topic.tap()
        XCTAssertTrue(app.staticTexts["Ch. 9 Alkyl Halides"].waitForExistence(timeout: 5))
        shot(app, "24 Reactions, Ch. 9 and Ch. 10 sections")
        let header = app.staticTexts["Ch. 10 Alkenes & Alkynes"]
        var n = 0
        while !(header.exists && header.isHittable) && n < 6 { app.swipeUp(velocity: .slow); n += 1 }
        XCTAssertTrue(header.exists, "the Ch. 10 section")
        shot(app, "24a Reactions, Ch. 10 section")
        func row(_ title: String) -> XCUIElement {
            let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).allElementsBoundByIndex
            return rows.filter { $0.isHittable && $0.frame.minY > header.frame.minY }.min { $0.frame.minY < $1.frame.minY }!
        }
        row("Name the Reagents").tap()
        Thread.sleep(forTimeInterval: 1.5)
        shot(app, "24b Ch. 10 Name the Reagents")
        app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        row("Reaction Tiles").tap()
        Thread.sleep(forTimeInterval: 1.5)
        shot(app, "24c Ch. 10 Reaction Tiles")
    }

    /// Basics and Stereochemistry section titles (the book's chapter titles)
    /// The book's December 2026 corrections: each changed question opens with its new drawing and takes the new answer
    func test61_BookCorrections() {
        func sees(_ app: XCUIApplication, _ text: String) {
            XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 5), text)
        }
        // amide: H₂, Ni gets a hint now; LiAlH₄ then acid is right
        var app = launch(["-freeRounds.reagents-ch22", "0", "-firstItem", "c22-6b"])
        openCh13(app, "Name the Reagents", section: "Ch. 22 Amines and Nitriles")
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        app.buttons["H 2, nickel"].tap(); app.buttons["Check"].tap()
        sees(app, "very hard to hydrogenate"); shot(app, "61a amide, H2 Ni hint")
        app.buttons["Try again"].tap()
        for r in ["L i A l H 4", "H 3 O plus"] { app.buttons[r].tap() }
        app.buttons["Check"].tap(); sees(app, "Correct on try 2"); shot(app, "61b amide correct")
        app.terminate()

        // Birch of benzoic acid: slanted gets the withdrawer hint, vertical is right
        app = launch(["-freeRounds.build-aromatic", "0", "-firstItem", "ar-X"])
        openAromatics(app); shot(app, "61c Birch benzoic acid")
        app.buttons["1,4-diene, slanted double bonds, one at the top carbon"].tap(); app.buttons["Check"].tap()
        sees(app, "CO₂H withdraws electrons"); app.buttons["Try again"].tap()
        app.buttons["1,4-diene, double bonds on the vertical sides"].tap(); app.buttons["Check"].tap()
        sees(app, "Correct on try 2"); app.swipeUp(); shot(app, "61d Birch benzoic acid correct")
        app.terminate()
        app = launch(["-freeRounds.reagents-ch21", "0", "-firstItem", "c21-x"])
        openCh13(app, "Name the Reagents", section: "Ch. 21 Aromatic Compound Reactions")
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10)); shot(app, "61e Ch21 Birch reagents")
        app.terminate()

        // bromohydrin to epoxide
        app = launch(["-freeRounds.reagents-ch15", "0", "-firstItem", "c15-o"])
        openCh13(app, "Name the Reagents", section: "Ch. 15 Ethers & Epoxides")
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10)); shot(app, "61f Ch15 bromohydrin")
        app.terminate()

        // Ch. 11: alkyne ozonolysis (the quizzes leave out the metathesis reactions)
        for id in ["r34"] {
            for (game, key) in [("Predict the Product", "rxn-predict"), ("Name the Reagents", "rxn-reagents")] {
                app = launch(["-freeRounds.\(key)", "0", "-firstItem", id])
                openCh13(app, game, section: "Ch. 11 Alkene & Alkyne Reactions")
                XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH '1 of '")).firstMatch.waitForExistence(timeout: 10))
                shot(app, "61g \(id) \(key)")
                app.terminate()
            }
        }

        // Isomer Match 7.14e: two conformers; Fig. 7.6 without the ethyl
        app = launch(["-freeRounds.isomer-match", "0", "-firstItem", "7.14e"])
        openTopicGame(app, "Stereochemistry", "Isomer Match")
        XCTAssertTrue(app.buttons["Conformers"].waitForExistence(timeout: 10)); shot(app, "61h 7.14e")
        app.buttons["Conformers"].tap(); sees(app, "60° apart (gauche)"); shot(app, "61i 7.14e right")
        app.terminate()
        app = launch(["-freeRounds.isomer-match", "0", "-firstItem", "F7.6ab"])
        openTopicGame(app, "Stereochemistry", "Isomer Match")
        XCTAssertTrue(app.buttons["Enantiomers"].waitForExistence(timeout: 10)); shot(app, "61j Fig 7.6")
        app.terminate()
        app = launch(["-firstItem", "F7.6a"])
        openTopicGame(app, "Stereochemistry", "Fischer")
        sleep(2); shot(app, "61k Fischer 7.6a")
        app.terminate()

        // ¹H shifts: the regular C–H bar starts at 0.9
        app = launch(["-firstItem", "h06"])
        openNMR(app, "¹H Chemical Shifts")
        XCTAssertTrue(app.buttons.containing(NSPredicate(format: "label BEGINSWITH '0.9–1.5 ppm'")).firstMatch.waitForExistence(timeout: 10))
        shot(app, "61l Regular C-H bar")
    }

    func test51_SectionTitles() {
        let app = launch([])
        let basics = button(app, containing: "Basics"); XCTAssertTrue(basics.waitForExistence(timeout: 10)); basics.tap()
        XCTAssertTrue(app.staticTexts["Ch. 2 Bonding and Structure"].waitForExistence(timeout: 5))
        shot(app, "26 Basics sections")
        app.swipeUp(velocity: .slow)
        shot(app, "26a Basics sections, lower")
        app.navigationBars.buttons.firstMatch.tap(); Thread.sleep(forTimeInterval: 0.8)
        let stereo = button(app, containing: "Stereochemistry"); XCTAssertTrue(stereo.waitForExistence(timeout: 5)); stereo.tap()
        XCTAssertTrue(app.staticTexts["Ch. 7 Stereochemistry"].waitForExistence(timeout: 5))
        shot(app, "27 Stereochemistry section")
    }

    /// Ch. 15 reagents: NaOCH₃ on 15.5's epoxide gets the base-side hint, then H⁺, CH₃OH is right; the bromohydrin
    /// route to 15.4's epoxide (Br₂, H₂O then NaOH) is taken
    func test52_Ch15Reagents() {
        let sec = "Ch. 15 Ethers & Epoxides"
        var app = launch(["-freeRounds.reagents-ch15", "0", "-firstItem", "c15-5b"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        shot(app, "28a Ch15 reagents, epoxide + methanol")
        app.buttons["sodium methoxide in methanol"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'less hindered'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "28b Ch15 reagents, base-side hint")
        app.buttons["Try again"].tap()
        app.buttons["acid in methanol"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "28c Ch15 reagents, correct")
        app.terminate()

        app = launch(["-freeRounds.reagents-ch15", "0", "-firstItem", "c15-4a"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        for r in ["B r 2 in water", "N a O H"] { app.buttons[r].tap() }
        shot(app, "28d Ch15 reagents, bromohydrin route")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "28e Ch15 reagents, bromohydrin route correct")
        app.terminate()

        // a general-R reaction: R–X alone on a thiol gets the make-the-thiolate hint, then NaOH, R–X is right
        app = launch(["-freeRounds.reagents-ch15", "0", "-firstItem", "c15-i3"])
        openCh13(app, "Name the Reagents", section: sec)
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 10))
        shot(app, "28g Ch15 reagents, thiol to sulfide")
        app.buttons["R X, an alkyl halide"].tap(); app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'thiolate'")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Try again"].tap()
        for r in ["N a O H", "R X, an alkyl halide"] { app.buttons[r].tap() }
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Correct on try 2'")).firstMatch.waitForExistence(timeout: 3))
        shot(app, "28h Ch15 reagents, thiol to sulfide correct")
    }

    func test53_Ch15Tiles() {
        let app = launch(["-freeRounds.rxn-tiles-ch15", "0"])
        openCh13(app, "Reaction Tiles", section: "Ch. 15 Ethers & Epoxides")
        XCTAssertTrue(app.buttons["Scramble Remaining Tiles"].waitForExistence(timeout: 10))
        sleep(1)
        shot(app, "28f Ch15 reaction tiles")
    }
}
