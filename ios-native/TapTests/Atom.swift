import XCTest
/// Atom himself: he is tapped, looked at, dressed.
final class AtomTests: XCTestCase {
    let app = XCUIApplication()
    func log(_ s: String) { let u = URL(fileURLWithPath: "/tmp/ui/atom.txt"); let old = (try? String(contentsOf: u, encoding: .utf8)) ?? ""; try? (old + String(format: "%.2f ", Date().timeIntervalSince1970) + s + "\n").write(to: u, atomically: true, encoding: .utf8) }
    @discardableResult func tap(_ label: String, _ t: Double = 5) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        guard b.waitForExistence(timeout: t), b.isHittable else { log("MISSING " + label + " " + app.buttons.allElementsBoundByIndex.prefix(14).map(\.label).joined(separator: ", ")); return false }
        log("tap " + label); b.tap(); return true
    }
    var n = 0
    func shoot(_ name: String, _ k: Int) { for i in 0..<k { let d = XCUIScreen.main.screenshot().image.jpegData(compressionQuality: 0.6); try? d?.write(to: URL(fileURLWithPath: String(format: "/tmp/ui/a%02d_%@_%02d.jpg", n, name, i))) }; n += 1; log("shot " + name) }
    func testFire() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "fire"]; app.launch(); sleep(8); shoot("list", 2)
        for n in ["Slime", "Supernova", "Confetti cannon", "Loose letters", "Rainbow"] { for _ in 0..<5 where !app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", n)).firstMatch.isHittable { app.swipeUp(velocity: .slow) }; if tap(n) { shoot(String(n.prefix(4)), 7); sleep(1) } }
        app.terminate(); app.launchArguments = ["-shot", "tier"]; app.launch(); sleep(11); shoot("tier", 2)
        if tap("Put on Plasma") { shoot("put", 5) }; if tap("Put on Matcha") { shoot("matcha", 2) }; if tap("Continue") { shoot("after", 3) }
        app.terminate(); app.launchArguments = ["-shot", "tier"]; app.launch(); sleep(3); for i in 0..<8 { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).tap(); log("skip tap \(i)"); usleep(250000) }; shoot("skip", 2)
        log("done")
    }
    func testAtom() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "home", "-dress"]; app.launch(); sleep(7)
        let him = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Atom")).firstMatch
        log("atom \(him.exists) \(him.frame)")
        for _ in 0..<4 { log("tap atom"); him.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap(); shoot("tap", 8); sleep(1) }
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.75)), b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.72)); log("drag"); a.press(forDuration: 0.3, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 1); shoot("look", 2); sleep(2)
        tap("Rewards"); sleep(3); if tap("Hats") { sleep(2); tap("Slope hat"); shoot("hat", 9); tap("Function hat"); shoot("hat2", 6) }
        for n in ["Back", "BackButton", "Rewards"] { let b = app.buttons[n].firstMatch; if b.exists, b.isHittable { b.tap(); break } }; sleep(2)
        if tap("Atom colors") || tap("Atom color") || tap("Colors") { sleep(2); tap("Gold"); shoot("gold", 8); sleep(1); tap("Rainbow"); sleep(2); shoot("rainbow", 8) }
        log("done")
    }
}
