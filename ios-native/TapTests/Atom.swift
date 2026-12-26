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
    func testAtom() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "home", "-dress"]; app.launch(); sleep(7)
        let him = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Atom")).firstMatch
        log("atom \(him.exists) \(him.frame)")
        for _ in 0..<4 { log("tap atom"); him.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap(); sleep(3) }
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.75)), b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.72)); log("drag"); a.press(forDuration: 0.3, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 1); sleep(2)
        tap("Rewards"); sleep(3); if tap("Hats") { sleep(2); tap("Wizard hat"); sleep(3); tap("Ball cap"); sleep(3) }
        for n in ["Back", "BackButton", "Rewards"] { let b = app.buttons[n].firstMatch; if b.exists, b.isHittable { b.tap(); break } }; sleep(2)
        if tap("Atom colors") || tap("Atom color") || tap("Colors") { sleep(2); tap("Gold"); sleep(3); tap("Rainbow"); sleep(4) }
        log("done")
    }
}
