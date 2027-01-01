import JavaScriptCore
import SwiftUI

/// The whole app in Spanish. The words come from es.js, the same list the website uses, so both always say the same thing.
/// The code stays in English. Every screen runs its words through here, and English words come straight back.
final class Lang: @unchecked Sendable {
    static let now = Lang()
    private(set) var es: Bool
    private let lock = NSLock()
    private var list: JSValue?, seen: [String: String] = [:]

    private init() { es = (UserDefaults.standard.string(forKey: "lang") ?? (Locale.preferredLanguages.first?.hasPrefix("es") == true ? "es" : "en")) == "es"; if es { open() } }
    var code: String { es ? "es" : "en" }
    /// Mexican Spanish writes numbers the way a Colorado classroom does: 1,264 and 3.5.
    var locale: Locale { es ? Locale(identifier: "es_MX") : .current }

    func pick(_ spanish: Bool) {
        lock.lock(); defer { lock.unlock() }
        es = spanish; UserDefaults.standard.set(code, forKey: "lang"); if spanish { open() }
    }
    private func open() {
        guard list == nil, let url = Bundle.main.url(forResource: "es", withExtension: "js"), let code = try? String(contentsOf: url, encoding: .utf8), let js = JSContext() else { return }
        js.evaluateScript(code); list = js.objectForKeyedSubscript("AtomUI")
    }
    func word(_ s: String) -> String {
        guard es, !s.isEmpty else { return s }
        lock.lock(); defer { lock.unlock() }
        if let t = seen[s] { return t }
        let t = list?.invokeMethod("ui", withArguments: [s])?.toString() ?? s
        if seen.count > 3000 { seen = [:] }
        seen[s] = t; return t
    }
}

/// The word in the student's language.
func L(_ s: String) -> String { Lang.now.word(s) }
/// Words on the screen, in the student's language. A book's own words use Text and stay as they are.
func Tx(_ s: String) -> Text { Text(verbatim: L(s)) }
