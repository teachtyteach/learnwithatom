import XCTest
/// Slow enough to film: every place where things move.
final class MotionTests: XCTestCase {
    let app = XCUIApplication()
    func log(_ s: String) { let u = URL(fileURLWithPath: "/tmp/ui/motion.txt"); let old = (try? String(contentsOf: u, encoding: .utf8)) ?? ""; try? (old + String(format: "%.2f ", Date().timeIntervalSince1970) + s + "\n").write(to: u, atomically: true, encoding: .utf8) }
    @discardableResult func tap(_ label: String, _ t: Double = 5) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        guard b.waitForExistence(timeout: t), b.isHittable else { log("MISSING " + label); return false }
        log("tap " + label); b.tap(); return true
    }
    func testMotion() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "r-new"]; app.launch(); sleep(5); log("new"); tap("Books"); sleep(4)
        tap("Home"); sleep(1); tap("Math"); sleep(2); tap("Reading"); sleep(2); app.terminate()
        app.launchArguments = ["-shot", "num"]; app.launch(); sleep(5)
        for k in ["1", "2", "Delete", "7", "7"] { tap(k, 2) }; tap("Check"); sleep(1); for k in ["8", "8"] { tap(k, 2) }; tap("Check"); sleep(2); tap("Next"); sleep(2)
        tap("5", 2); tap("Hint", 2); sleep(1); tap("Close"); sleep(2)
        tap("Rewards"); sleep(2); tap("Hats"); sleep(2); app.swipeUp(); sleep(1); app.swipeUp(); sleep(1); app.navigationBars.buttons.firstMatch.tap(); sleep(1); tap("Themes"); sleep(1); app.swipeUp(); sleep(1); app.swipeUp(); sleep(1)
        tap("Stats"); sleep(1); tap("Last month"); sleep(1); tap("Settings"); sleep(1); app.terminate()
        app.launchArguments = ["-shot", "r-reader"]; app.launch(); sleep(5); tap("Read"); sleep(6); tap("Pause"); sleep(1); tap("Close"); sleep(1); log("done")
    }
}
