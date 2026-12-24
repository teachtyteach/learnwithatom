import XCTest
final class TapTests: XCTestCase {
    let app = XCUIApplication(); var n = 0
    func shot(_ s: String) { n += 1; let p = String(format: "/tmp/ui/%02d-%@.png", n, s); try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: p)) }
    func log(_ s: String) { let u = URL(fileURLWithPath: "/tmp/ui/log.txt"); let old = (try? String(contentsOf: u, encoding: .utf8)) ?? ""; try? (old + s + "\n").write(to: u, atomically: true, encoding: .utf8) }
    @discardableResult func tap(_ label: String, _ t: Double = 5) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        guard b.waitForExistence(timeout: t) else { log("MISSING " + label); return false }
        if b.isHittable { b.tap() } else { log("NOT HITTABLE " + label); return false }
        return true
    }
    func testGraph() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "drag4"]; app.launch(); let c = app.buttons["Check"]; log("check there \(c.waitForExistence(timeout: 30))"); sleep(3); shot("graph"); log("check off at first \(!c.isEnabled)")
        let w = app.windows.firstMatch, a = w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.52)), b = w.coordinate(withNormalizedOffset: CGVector(dx: 0.38, dy: 0.60)); a.press(forDuration: 0.15, thenDragTo: b); sleep(1); shot("moved"); log("check on after drag \(c.isEnabled)")
        tap("Check"); sleep(1); shot("checked"); app.terminate()
        app.launchArguments = ["-shot", "gap"]; app.launch(); sleep(5); shot("gap"); tap("Fix"); sleep(1); shot("lesson"); tap("Show all"); tap("Your turn"); sleep(1); shot("turn"); app.terminate()
        app.launchArguments = ["-shot", "home"]; app.launch(); sleep(5); tap("Today"); sleep(2); shot("ten"); tap("Close"); sleep(1); shot("back"); log("done")
    }
    func testExtras() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "gap"]; app.launch(); sleep(6); shot("gap"); tap("Fix"); sleep(1); shot("lesson"); app.terminate()
        app.launchArguments = ["-shot", "r-arc-match"]; app.launch(); sleep(8); shot("match")
        for k in 0..<8 { if app.buttons["Play again"].exists { break }; let b = app.buttons.element(boundBy: 1 + k % 4); if b.waitForExistence(timeout: 4), b.isHittable { b.tap() }; sleep(1); if k == 0 { shot("match1") }; tap("Next", 1); sleep(1) }
        sleep(2); shot("match-end"); tap("Done"); sleep(1); shot("break"); tap("Word Scramble"); sleep(3); shot("scr")
        for _ in 0..<8 { let l = app.buttons.matching(NSPredicate(format: "label MATCHES '^[a-z]$'")); if l.count == 0 { break }; l.element(boundBy: 0).tap(); usleep(400000); if l.count == 2 { shot("scr2") } }; sleep(2); shot("scr3"); tap("Skip"); sleep(1); shot("scr4"); tap("Next"); sleep(1); tap("Close"); sleep(1)
        tap("Ripples"); sleep(2); app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(1); shot("ripples"); tap("Close"); sleep(1); tap("Atom Wrapped"); sleep(1); shot("wrap0")
        for k in 0..<7 { app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.45)).tap(); sleep(1); if k == 1 || k == 6 { shot("wrap\(k)") } }; app.terminate()
        app.launchArguments = ["-shot", "r-books"]; app.launch(); sleep(7); tap("Add a book"); sleep(1); shot("add"); tap("Topics and articles"); sleep(1); let f = app.textFields.firstMatch; if f.waitForExistence(timeout: 5) { f.tap(); f.typeText("volcano\n") }; sleep(5); shot("topics")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Read'")).firstMatch.tap(); sleep(8); shot("article"); log("done")
    }
    func testReading() {
        continueAfterFailure = true
        app.launch(); sleep(3); shot("welcome"); let f = app.textFields.firstMatch; if f.waitForExistence(timeout: 20) { f.tap(); f.typeText("Maya\n") }; log("typed")
        tap("Start with Reading"); sleep(2); shot("home"); tap("Pick your first book"); sleep(2); tap("The Gift of the Magi"); sleep(2); shot("reader"); log("reader")
        tap("Read"); sleep(5); shot("playing"); app.buttons["Pause"].firstMatch.exists ? app.buttons["Pause"].firstMatch.tap() : log("no pause"); sleep(1); shot("paused")
        tap("Define"); sleep(2); shot("define"); app.swipeDown(velocity: .fast); sleep(1); tap("Back"); tap("Close"); sleep(1); shot("closed"); log("closed")
        tap("Books"); sleep(1); tap("Add a book"); sleep(1); tap("Paste text"); sleep(1); let t = app.textViews.firstMatch
        if t.waitForExistence(timeout: 5) { t.tap(); t.typeText(String(repeating: "Atom reads one more page today. ", count: 10)); shot("pasted"); tap("Read"); sleep(2); tap("Read"); sleep(34); shot("finished") } else { log("no paste box") }
        tap("Back to my books", 3); sleep(1); shot("books"); tap("Home"); sleep(1); shot("home2"); tap("Math"); sleep(1); shot("math"); log("done")
    }
    func readingPart() {
        app.swipeDown(); tap("Settings"); sleep(1); tap("Home"); sleep(1); tap("Reading"); sleep(2); shot("r-home"); tap("Pick your first book"); sleep(2); shot("r-class")
        tap("Hearts and Hands"); sleep(2); shot("r-reader"); tap("Read"); sleep(6); shot("r-playing"); tap("Pause"); sleep(1); shot("r-paused")
        tap("Define"); sleep(3); shot("r-define"); app.swipeDown(velocity: .fast); sleep(1); tap("Hear"); sleep(1); tap("Bookmark"); sleep(1); tap("Faster"); sleep(1); tap("Back"); sleep(1); shot("r-after")
        tap("Words and speed"); sleep(1); shot("r-look"); tap("Done"); sleep(1); let w = app.buttons.matching(NSPredicate(format: "label CONTAINS 'See the page'")).firstMatch; if w.waitForExistence(timeout: 3) { w.tap(); sleep(1); shot("r-page"); tap("Done"); sleep(1) } else { log("no page button") }
        tap("Close"); sleep(1); shot("r-home2"); tap("Books"); sleep(1); shot("r-books"); tap("Add a book"); sleep(1); shot("r-add"); tap("Paste text"); sleep(1)
        let t = app.textViews.firstMatch; if t.waitForExistence(timeout: 3) { t.tap(); t.typeText("Atom likes to read. He reads every day. One two three four five six." + String(repeating: " Atom reads one more page today.", count: 8)); tap("Read"); sleep(2); shot("r-paste"); tap("Read"); sleep(26); shot("r-end"); tap("Close"); sleep(1) } else { log("no paste box") }
        tap("Rewards"); sleep(1); shot("r-rewards"); tap("Stats"); sleep(1); shot("r-stats"); tap("Reading journal"); sleep(1); tap("Settings"); sleep(1); shot("r-settings"); tap("Home"); sleep(1); tap("Math"); sleep(1); shot("back-math")
    }
    /// Solve one line: pick moves until the keypad shows, miss once, then switch back.
    func lines() {
        for _ in 0..<8 { if app.buttons["Line by line"].exists || app.buttons["Delete"].exists { break }; let m = app.buttons.matching(NSPredicate(format: "label MATCHES '^[−+×÷].*'")); if m.count > 0 { break }; app.buttons.element(boundBy: 2).tap(); sleep(1); tap("Next", 1); sleep(1) }
        for k in 0..<6 { if app.buttons["Delete"].exists { break }; let m = app.buttons.matching(NSPredicate(format: "label MATCHES '^[−+×÷].*'")); if m.count <= k { log("picks \(m.count)"); break }; let b = m.element(boundBy: k); if b.isEnabled, b.isHittable { b.tap(); sleep(1); shot("line-pick\(k)") } }
        if app.buttons["Delete"].exists { tap("9"); tap("9"); shot("line-typed"); tap("Check"); sleep(1); shot("line-miss") } else { log("no line keypad") }
    }
    func testReader() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "r-epub"]; app.launch(); sleep(8); shot("open")
        tap("Read"); sleep(1); shot("card"); sleep(6); shot("playing"); if app.buttons["Pause"].exists { app.buttons["Pause"].tap() } else { log("no pause") }; sleep(1); shot("paused")
        tap("Skip"); tap("Skip"); sleep(1); shot("skipped"); tap("Back"); sleep(1); tap("See the page"); sleep(1); shot("page"); tap("Done"); sleep(1)
        let l = app.links.element(boundBy: 6); if l.waitForExistence(timeout: 3), l.isHittable { l.tap(); sleep(1); shot("tapped") } else { log("no word link \(app.links.count)") }
        tap("The Last Light"); sleep(1); shot("contents"); app.buttons.matching(NSPredicate(format: "label CONTAINS 'Chapter Two'")).firstMatch.tap(); sleep(1); shot("two"); tap("Read"); shot("card2"); tap("Pause"); sleep(1)
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'words a minute'")).firstMatch.tap(); sleep(1); shot("look"); tap("Done"); sleep(1); tap("Bookmark"); sleep(1); shot("marked")
        let w = app.windows.firstMatch, a = w.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.3)), b = w.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.3)); a.press(forDuration: 0.05, thenDragTo: b); sleep(1); shot("swiped"); w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap(); sleep(3); shot("tapplay"); w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap(); sleep(1)
        tap("Close"); sleep(1); shot("home"); tap("Continue reading"); sleep(2); shot("again"); log("done")
    }
    func testAll() {
        continueAfterFailure = true
        app.launch(); shot("start"); sleep(2); shot("welcome")
        let f = app.textFields.firstMatch; if f.waitForExistence(timeout: 5) { f.tap(); f.typeText("Maya"); shot("typing") }
        tap("Start with Math"); sleep(1); shot("home-new")
        tap("Find your starting spot"); sleep(1); shot("check-sheet"); tap("Start"); sleep(2); shot("check"); tap("Not learned yet"); sleep(1); shot("check2"); tap("Close"); sleep(1); shot("quit"); tap("Finish later"); sleep(1); shot("home-back")
        tap("Learn"); sleep(1); app.staticTexts["Solving Equations"].firstMatch.tap(); sleep(1); shot("unit")
        tap("Lesson: Two-step"); sleep(1); tap("Show all"); sleep(1); shot("lesson"); tap("Your turn"); sleep(1); shot("turn"); tap("Close"); sleep(1)
        tap("One-step equations"); sleep(1); shot("q")
        lines(); if !app.buttons["Check"].exists || app.buttons["Next box"].exists { tap("Help with this question"); sleep(1); tap("Just type the answer", 2); sleep(1); shot("plain") }
        for _ in 0..<8 { if app.buttons["Check"].exists { break }; app.buttons.element(boundBy: 2).tap(); sleep(1); tap("Next", 1); sleep(1) }
        tap("Hint"); sleep(1); shot("hint"); for k in ["9", "9", "Decimal point", "9", "Delete", "Negative"] { tap(k, 2) }; shot("typed")
        tap("Check"); sleep(1); shot("miss1"); tap("7", 2); tap("7", 2); tap("7", 2); tap("Check"); sleep(1); shot("miss2"); tap("Next"); sleep(1); shot("next")
        tap("Help with this question"); sleep(1); shot("menu"); tap("Show Spanish"); sleep(1); shot("spanish")
        let l = app.links.firstMatch; if l.waitForExistence(timeout: 2) { l.tap(); sleep(1); shot("word"); app.swipeDown(velocity: .fast); sleep(1) } else { log("no word link") }
        tap("Close"); sleep(1); tap("Home"); sleep(1); tap("Quick Play, "); sleep(4); shot("quick"); tap("Close"); sleep(1); tap("Stop"); sleep(1)
        tap("Rewards"); sleep(1); tap("Themes"); sleep(1); tap("Sunset"); sleep(1); shot("locked"); tap("OK"); sleep(1); tap("Dark"); sleep(1); shot("dark"); tap("Home"); sleep(1); shot("home-dark")
        tap("Rewards"); sleep(1); tap("Settings"); sleep(1); tap("Backup"); sleep(1); shot("backup"); readingPart(); log("done"); app.terminate(); sleep(1); app.launch(); shot("again"); sleep(2); shot("relaunch"); tap("Finish your starting", 3); sleep(1); shot("cont")
    }
}
