import Foundation
@preconcurrency import JavaScriptCore
import QuartzCore
import SwiftUI

/// Everything a student earns: one small file on this device, shared by Math and Reading.
@MainActor
final class Store {
    static let shared = Store()
    private(set) var data: [String: String] = [:]
    private weak var math: Engine?, read: Engine?

    nonisolated static var folder: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
    private var file: URL { Store.folder.appendingPathComponent("atom.json") }

    private init() {
        if let raw = try? Data(contentsOf: file), let saved = try? JSONSerialization.jsonObject(with: raw) as? [String: String] { data = saved }
    }
    fileprivate func join(_ e: Engine) { if e.app == "math" { math = e } else { read = e } }
    fileprivate func change(_ list: [String: Any], from e: Engine) {
        for (k, v) in list { data[k] = v as? String }
        (e === math ? read : math)?.waiting.merge(list) { _, new in new }
        write()
    }
    func replace(_ all: [String: String]) { data = all; write() }
    private let disk = DispatchQueue(label: "atom.store", qos: .utility)
    private var due = false
    /// Several changes in a row become one save, and saving never holds up the screen.
    private func write() {
        guard !due else { return }; due = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [self] in if due { send() } }
    }
    private func send() {
        due = false; let all = data, to = file
        disk.async {
            guard let raw = try? JSONSerialization.data(withJSONObject: all) else { return }
            try? raw.write(to: to, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }
    /// The app is being put away: save now and wait for it.
    func flush() { if due { send() }; disk.sync {} }
}

/// Runs the same problem makers, ranks and rewards as learnwithatom.org, with no web page involved.
@MainActor
final class Engine {
    static let math = Engine("math", ["shim", "site", "api"], "NAT")
    static let read = Engine("read", ["shim", "read"], "NATR")
    let app: String
    private let files: [String], name: String
    private var js = JSContext()!
    fileprivate var waiting: [String: Any] = [:]

    private init(_ app: String, _ files: [String], _ name: String) { self.app = app; self.files = files; self.name = name; Store.shared.join(self) }

    /// Reading in the problem makers takes a moment, so it happens off to the side while Atom flies in.
    func load(_ done: @escaping @MainActor () -> Void) {
        let js = JSContext()!, store = Store.shared.data, files = files, app = app
        self.js = js; waiting = [:]
        let work = Thread { Self.fill(js, store, files, app); DispatchQueue.main.async { done() } }
        work.stackSize = 8 << 20; work.qualityOfService = .userInitiated; work.start()
    }

    nonisolated private static func fill(_ js: JSContext, _ store: [String: String], _ files: [String], _ app: String) {
        js.exceptionHandler = { _, error in
            let text = error?.toString() ?? "unknown"
            let line = error?.objectForKeyedSubscript("line")?.toString() ?? ""
            Trace.add("engine: \(text) line \(line)")
        }
        js.setObject(store, forKeyedSubscript: "__store" as NSString)
        js.setObject(app, forKeyedSubscript: "__app" as NSString)
        js.evaluateScript("var __dirty=false,__touched={},__dark=false;var __saved=function(k){__dirty=true;__touched[k]=1};")
        for name in files {
            guard let url = Bundle.main.url(forResource: name, withExtension: "js"), let code = try? String(contentsOf: url, encoding: .utf8) else { Trace.add("missing \(name)"); continue }
            js.evaluateScript(code, withSourceURL: url)
        }
        // make a few problems now and throw them away, so the first real one is quick
        if app == "math" { js.evaluateScript("try{['twoStep','bothSides','writeEq','sysGraph','hyp','translate','subst'].forEach(function(t){for(var i=0;i<3;i++)gen(t)})}catch(e){}") }
    }

    @discardableResult func raw(_ call: String, _ args: [Any] = []) -> String {
        #if DEBUG
        let began = CACurrentMediaTime(); defer { let ms = (CACurrentMediaTime() - began) * 1000; if ms > 6 { Trace.add(String(format: "slow %@.%@ %.1f ms", app, call, ms)) } }
        #endif
        catchUp()
        let answer = js.objectForKeyedSubscript(name)?.objectForKeyedSubscript(call)?.call(withArguments: args)?.toString() ?? ""
        saveIfNeeded()
        return answer
    }

    func get<T: Decodable>(_ type: T.Type, _ name: String, _ args: Any...) -> T? { get(type, name, array: args) }
    func get<T: Decodable>(_ type: T.Type, _ name: String, array: [Any]) -> T? {
        let text = raw(name, array)
        do { return try JSONDecoder().decode(T.self, from: Data(text.utf8)) } catch {
            Trace.add("decode \(name) \(error) \(text.prefix(400))")
            return nil
        }
    }

    /// Share what changed (name, look, season, unlocks) with the other half, and take what changed there.
    func hand(to other: Engine) {
        js.evaluateScript("__runJobs()"); saveIfNeeded()
        other.catchUp(); other.js.evaluateScript("try{__take()}catch(e){}"); other.saveIfNeeded()
    }

    private func catchUp() {
        guard !waiting.isEmpty, let raw = try? JSONSerialization.data(withJSONObject: waiting), let text = String(data: raw, encoding: .utf8) else { return }
        waiting = [:]
        js.objectForKeyedSubscript("__apply")?.call(withArguments: [text])
    }

    private func saveIfNeeded() {
        guard js.objectForKeyedSubscript("__dirty")?.toBool() == true else { return }
        js.evaluateScript("__dirty=false")
        guard let text = js.evaluateScript("__changes()")?.toString(), let list = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else { return }
        Store.shared.change(list, from: self)
    }

    #if DEBUG
    func debug(_ code: String) { js.evaluateScript(code); saveIfNeeded() }
    #endif
}

/// Notes for the person building the app. They go nowhere in the finished app.
enum Trace {
    #if DEBUG
    private static let file = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("atom.txt"), line = DispatchQueue(label: "trace")
    static func add(_ s: String) {
        let text = String(format: "%.2f ", Date().timeIntervalSince1970) + s + "\n"
        line.async { if let h = try? FileHandle(forWritingTo: file) { h.seekToEndOfFile(); h.write(Data(text.utf8)); try? h.close() } else { try? text.write(to: file, atomically: true, encoding: .utf8) } }
    }
    /// Writes down every time the screen stood still.
    @MainActor static func watch() { _ = watcher }
    @MainActor private static let watcher = Watcher()
    private final class Watcher: NSObject {
        var last = CACurrentMediaTime()
        override init() { super.init(); CADisplayLink(target: self, selector: #selector(tick)).add(to: .main, forMode: .common) }
        @objc func tick() { let now = CACurrentMediaTime(), gap = (now - last) * 1000; last = now; if gap > 90 { Trace.add(String(format: "still %.0f ms", gap)) } }
    }
    #else
    static func add(_ s: String) {}
    #endif
}
