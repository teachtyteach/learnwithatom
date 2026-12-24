import XCTest
final class TapTests: XCTestCase {
    let app = XCUIApplication(); var n = 0
    func shot(_ s: String) { n += 1; let p = String(format: "/tmp/ui/%02d-%@.png", n, s); try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: p)) }
    func log(_ s: String) { let u = URL(fileURLWithPath: "/tmp/ui/log.txt"); let old = (try? String(contentsOf: u, encoding: .utf8)) ?? ""; try? (old + s + "\n").write(to: u, atomically: true, encoding: .utf8) }
    @discardableResult func tap(_ label: String, _ t: Double = 5) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        guard b.waitForExistence(timeout: t) else { log("MISSING " + label); return false }
        if b.isHittable { b.tap() } else { log("NOT HITTABLE " + label); return false }
        return true
    }
    func testAll() {
        continueAfterFailure = true
        app.launch(); shot("start"); sleep(2); shot("welcome")
        let f = app.textFields.firstMatch; if f.waitForExistence(timeout: 5) { f.tap(); f.typeText("Maya"); shot("typing") }
        tap("Let’s go"); sleep(1); shot("home-new")
        tap("Find your starting spot"); sleep(1); shot("check-sheet"); tap("Start"); sleep(2); shot("check"); tap("Not learned yet"); sleep(1); shot("check2"); tap("Close"); sleep(1); shot("quit"); tap("Finish later"); sleep(1); shot("home-back")
        tap("Learn"); sleep(1); app.staticTexts["Solving Equations"].firstMatch.tap(); sleep(1); shot("unit")
        tap("Lesson: Two-step"); sleep(1); tap("Show all"); sleep(1); shot("lesson"); tap("Your turn"); sleep(1); shot("turn"); tap("Close"); sleep(1)
        tap("One-step equations"); sleep(1); shot("q")
        for _ in 0..<8 { if app.buttons["Check"].exists { break }; app.buttons.element(boundBy: 2).tap(); sleep(1); tap("Next", 1); sleep(1) }
        tap("Hint"); sleep(1); shot("hint"); for k in ["9", "9", "Decimal point", "9", "Delete", "Negative"] { tap(k, 2) }; shot("typed")
        tap("Check"); sleep(1); shot("miss1"); tap("7", 2); tap("7", 2); tap("7", 2); tap("Check"); sleep(1); shot("miss2"); tap("Next"); sleep(1); shot("next")
        tap("Help with this question"); sleep(1); shot("menu"); tap("Show Spanish"); sleep(1); shot("spanish")
        let l = app.links.firstMatch; if l.waitForExistence(timeout: 2) { l.tap(); sleep(1); shot("word"); app.swipeDown(velocity: .fast); sleep(1) } else { log("no word link") }
        tap("Close"); sleep(1); tap("Home"); sleep(1); tap("Quick Play, "); sleep(4); shot("quick"); tap("Close"); sleep(1); tap("Stop"); sleep(1)
        tap("Rewards"); sleep(1); tap("Themes"); sleep(1); tap("Sunset"); sleep(1); shot("locked"); tap("OK"); sleep(1); tap("Dark"); sleep(1); shot("dark"); tap("Home"); sleep(1); shot("home-dark")
        tap("Rewards"); sleep(1); tap("Settings"); sleep(1); tap("Backup"); sleep(1); shot("backup"); log("done"); app.terminate(); sleep(1); app.launch(); shot("again"); sleep(2); shot("relaunch"); tap("Continue", 3); sleep(1); shot("cont")
    }
}
