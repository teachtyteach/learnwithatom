import XCTest
/// The new tools, one after the other, the way a student would use them.
final class PlusTests: XCTestCase {
    let app = XCUIApplication(); var n = 0
    func log(_ s: String) { let u = URL(fileURLWithPath: "/tmp/ui/plus.txt"); let old = (try? String(contentsOf: u, encoding: .utf8)) ?? ""; try? (old + s + "\n").write(to: u, atomically: true, encoding: .utf8) }
    func shot(_ s: String) { n += 1; let d = XCUIScreen.main.screenshot().image.jpegData(compressionQuality: 0.6); try? d?.write(to: URL(fileURLWithPath: String(format: "/tmp/ui/plus%02d-%@.jpg", n, s))) }
    @discardableResult func tap(_ label: String, _ t: Double = 4) -> Bool {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        guard b.waitForExistence(timeout: t), b.isHittable else { log("MISSING " + label + " | " + app.buttons.allElementsBoundByIndex.prefix(18).map(\.label).joined(separator: ", ")); return false }
        b.tap(); return true
    }
    func testPlus() {
        continueAfterFailure = true
        app.launchArguments = ["-shot", "calc"]; app.launch(); sleep(6)
        for k in ["3", "Squared", "Plus", "4", "Squared"] { tap(k) }; shot("typed"); tap("Equals"); shot("equals"); tap("Square root"); tap("Ans"); shot("root"); tap("Use it"); sleep(1); shot("used")
        tap("Scratch pad"); sleep(1); let w = app.windows.firstMatch
        for k in 0..<3 { let a = w.coordinate(withNormalizedOffset: CGVector(dx: 0.2 + 0.2 * Double(k), dy: 0.55)), b = w.coordinate(withNormalizedOffset: CGVector(dx: 0.35 + 0.2 * Double(k), dy: 0.72)); a.press(forDuration: 0.05, thenDragTo: b) }
        shot("drawn"); tap("Undo"); sleep(1); shot("undone"); tap("Pen 2"); w.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.25)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.3))); shot("over"); tap("Done"); sleep(1); shot("padshut"); tap("Scratch pad"); sleep(1); shot("padagain"); tap("Clear"); shot("cleared"); tap("Done"); tap("Check"); sleep(1); shot("checked")
        app.terminate(); app.launchArguments = ["-shot", "mv,bothSides"]; app.launch(); sleep(6); shot("lesson"); tap("Resume", 2); tap("Pause", 2); for _ in 0..<5 { tap("Next step", 2); usleep(1_200_000) }; shot("last"); tap("Watch again"); sleep(2); shot("again"); tap("Another example"); sleep(2); shot("another"); tap("Your turn"); sleep(1); shot("turn")
        app.terminate(); app.launchArguments = ["-shot", "choosetest"]; app.launch(); sleep(6); tap("Mini test"); sleep(2); shot("mini"); tap("Close"); sleep(1); tap("Finish later"); sleep(2); shot("home")
        app.terminate(); app.launchArguments = ["-shot", "settings"]; app.launch(); sleep(6); shot("set"); tap("Español"); sleep(3); shot("es"); tap("Mapa"); sleep(2); shot("mapa"); tap("Juegos"); sleep(1); shot("juegos"); tap("Casillero"); sleep(2); shot("casillero"); tap("Lectura"); sleep(3); shot("lectura"); tap("Libros"); sleep(2); shot("libros"); tap("Mates"); sleep(3); shot("mates"); app.terminate()
        app.launchArguments = ["-shot", "volume"]; app.launch(); sleep(6); tap("Pass the Exponents test"); sleep(2); shot("exponents"); app.terminate()
        log("done")
    }
}
