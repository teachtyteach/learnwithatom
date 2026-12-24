import Foundation
@preconcurrency import JavaScriptCore
import SwiftUI

/// Runs the same problem makers, ranks and rewards as learnwithatom.org, with no web page involved.
/// Everything a student earns is one small file on this device.
@MainActor
final class Engine {
    static let shared = Engine()
    private var js = JSContext()!
    private var dirty = false

    nonisolated private static var file: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("atom.json")
    }

    private init() {}

    /// Reading in the problem makers takes a moment, so it happens off to the side while Atom flies in.
    func load(_ done: @escaping @MainActor () -> Void) {
        let js = JSContext()!; self.js = js
        let work = Thread { Self.fill(js); DispatchQueue.main.async { done() } }
        work.stackSize = 8 << 20; work.qualityOfService = .userInitiated; work.start()
    }

    nonisolated private static func fill(_ js: JSContext) {
        js.exceptionHandler = { _, error in
            let text = error?.toString() ?? "unknown"
            let line = error?.objectForKeyedSubscript("line")?.toString() ?? ""
            NSLog("ATOM engine: %@ line %@", text, line)
        }
        if let data = try? Data(contentsOf: file), let store = try? JSONSerialization.jsonObject(with: data) as? [String: String] {
            js.setObject(store, forKeyedSubscript: "__store" as NSString)
        }
        js.evaluateScript("var __dirty=false;var __saved=function(){__dirty=true};var __dark=false;")
        for name in ["shim", "site", "api"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "js"), let code = try? String(contentsOf: url, encoding: .utf8) else { NSLog("ATOM missing %@", name); continue }
            js.evaluateScript(code, withSourceURL: url)
        }
    }

    func raw(_ name: String, _ args: [Any] = []) -> String {
        let answer = js.objectForKeyedSubscript("NAT")?.objectForKeyedSubscript(name)?.call(withArguments: args)?.toString() ?? ""
        saveIfNeeded()
        return answer
    }

    func get<T: Decodable>(_ type: T.Type, _ name: String, _ args: Any...) -> T? {
        let text = raw(name, args)
        do { return try JSONDecoder().decode(T.self, from: Data(text.utf8)) } catch {
            NSLog("ATOM decode %@ %@ %@", name, String(describing: error), String(text.prefix(300)))
            return nil
        }
    }

    private func saveIfNeeded() {
        guard js.objectForKeyedSubscript("__dirty")?.toBool() == true else { return }
        js.evaluateScript("__dirty=false")
        guard let text = js.evaluateScript("JSON.stringify(__store)")?.toString() else { return }
        try? Data(text.utf8).write(to: Self.file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    #if DEBUG
    func debug(_ code: String) { js.evaluateScript(code); saveIfNeeded() }
    #endif

    /// Puts a backup in place. The engine has to load again after this.
    func restore(_ text: String) -> Bool {
        raw("importAll", [text]) == "ok"
    }
}
