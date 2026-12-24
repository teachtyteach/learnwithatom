import XCTest
/// Slow enough to film: every place where things move.
final class MotionTests: XCTestCase {
    let app = XCUIApplication()
    func log(_ s: String) { let u = URL(fileURLWithPath: "/tmp/ui/motion.txt"); let old = (try? String(contentsOf: u, encoding: .utf8)) ?? ""; try? (old + String(format: "%.2f ", Date().timeIntervalSince1970) + s + "\n").write(to: u, atomically: true, encoding: .utf8) }
    @discardableResult func tap(_ label: String, _ t: Double = 4) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        guard b.waitForExistence(timeout: t), b.isHittable else { log("MISSING " + label); return false }
        log("tap " + label); b.tap(); return true
    }
    func back() { for n in ["Back", "BackButton", "Rewards"] { let b = app.buttons[n].firstMatch; if b.exists, b.isHittable { log("tap back"); b.tap(); sleep(2); return } }; log("no back: " + app.buttons.allElementsBoundByIndex.prefix(12).map(\.label).joined(separator: "|")) }
    func testMotion() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "r-new"]; app.launch(); sleep(5); log("new"); tap("Math"); sleep(3); tap("Reading"); sleep(3); app.terminate()
        app.launchArguments = ["-shot", "right0"]; app.launch(); sleep(5)
        for k in ["1", "2", "Delete", "7", "7"] { tap(k, 2) }; tap("Check"); sleep(1); for k in ["8", "8"] { tap(k, 2) }; tap("Check"); sleep(2); tap("Next"); sleep(2)
        tap("Close"); sleep(3)
        tap("Rewards"); sleep(2); tap("Hats"); sleep(3); app.swipeUp(); sleep(1); app.swipeUp(); sleep(1); back(); tap("Themes"); sleep(3); tap("Midnight"); sleep(2); tap("Light"); sleep(2); app.swipeUp(); sleep(1); app.swipeUp(); sleep(1); back()
        tap("Stats"); sleep(2); tap("Last month"); sleep(1); tap("Settings"); sleep(1); app.terminate()
        app.launchArguments = ["-shot", "r-reader"]; app.launch(); sleep(5); tap("Read"); sleep(7); tap("Pause"); sleep(2); tap("See the page"); sleep(2); app.swipeDown(velocity: .fast); sleep(2); tap("Close"); sleep(3); log("done")
    }
}
