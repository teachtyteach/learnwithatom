import AVFoundation
import SwiftUI
import UserNotifications

/// The short notes at the top of the screen. They live on their own, so showing one never redraws the screen behind it.
@MainActor
final class Notes: ObservableObject {
    struct Note: Equatable { var text: String; var more = 0 }
    @Published private(set) var now: Note?
    private var line: [Note] = [], running: Task<Void, Never>?

    /// Several at once become one note: the best one, and how many more.
    func say(_ list: [String]) {
        guard let first = list.first else { return }
        line.append(Note(text: first, more: list.count - 1)); if line.count > 2 { line.removeFirst(line.count - 2) }
        if running == nil { running = Task { await run() } }
    }
    private func run(after: Double = 0) async {
        if after > 0 { try? await Task.sleep(for: .seconds(after)) }
        while !line.isEmpty, !Task.isCancelled {
            let n = line.removeFirst(); withAnimation(.spring(duration: 0.35, bounce: 0.18)) { now = n }
            UIAccessibility.post(notification: .announcement, argument: L(n.text))
            try? await Task.sleep(for: .seconds(line.isEmpty ? 2.4 : 1.7))
            if now == n { withAnimation(.easeOut(duration: 0.25)) { now = nil } }
            try? await Task.sleep(for: .seconds(0.3))
        }
        if !Task.isCancelled { running = nil }
    }
    /// His big moment plays first. Anything waiting to be said comes after it.
    func wait(_ seconds: Double) {
        guard now != nil || !line.isEmpty else { return }
        running?.cancel(); if let n = now { line.insert(n, at: 0); now = nil }
        running = Task { await run(after: seconds) }
    }
    func hide() { withAnimation(.easeOut(duration: 0.2)) { now = nil } }
    func clear() { running?.cancel(); running = nil; line = []; now = nil }
}

/// Reads out loud. When it is done, the student's own music comes back up.
@MainActor
final class Voice: NSObject, AVSpeechSynthesizerDelegate {
    private let mouth = AVSpeechSynthesizer()
    private var turn = 0
    private(set) var said = ""
    /// Lets the chimes let go of the speaker first. Without that, the student's own music would stay turned down.
    var rest: (@MainActor (@escaping @Sendable () -> Void) -> Void)?
    var talking: Bool { mouth.isSpeaking }
    override init() { super.init(); mouth.delegate = self }
    func say(_ text: String, _ language: String, _ rate: Float) {
        hush(); turn += 1; said = text; try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
        let u = AVSpeechUtterance(string: text); u.voice = AVSpeechSynthesisVoice(language: language); u.rate = rate; mouth.speak(u)
    }
    func hush() { if mouth.isSpeaking { mouth.stopSpeaking(at: .immediate) } }
    private func quiet() {
        let mine = turn
        Task {
            try? await Task.sleep(for: .milliseconds(350))       // something new may already be starting
            guard mine == turn, !mouth.isSpeaking else { return }
            rest?({ let s = AVAudioSession.sharedInstance(); try? s.setActive(false, options: .notifyOthersOnDeactivation); try? s.setCategory(.ambient) })
        }
    }
    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { Task { @MainActor in quiet() } }
    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) { Task { @MainActor in quiet() } }
}

/// Everything the screens share.
@MainActor
final class AppModel: ObservableObject {
    @Published var home: HomeInfo?
    @Published var units: [MathUnit] = []
    @Published var look = Look()
    @Published var prefs = Prefs()
    @Published var session: SessionView?
    private(set) var lastSession: SessionView?
    @Published var celebration: Celebration?
    /// Which half is on screen: "math" or "read". Rewards, badges and the season page ask this one.
    @Published var subject = UserDefaults.standard.string(forKey: "subject") ?? "math"
    @Published var reading: ReadHome?
    @Published var reader: Reader?          // the open book
    var engine: Engine { subject == "read" ? .read : .math }
    let sound = SoundBox()
    let voice = Voice()
    let notes = Notes()
    private var loading = 0

    @Published var ready = false        // the problem makers are loaded
    @Published var takeoff = true       // Atom's take-off is on screen
    @Published var choosing = false     // picking the 10 or the 30 question test
    var testKind: Int?

    init() { load(); voice.rest = { [sound] done in sound.rest(done) } }

    func load() {
        ready = false; Fonts.register(); Haptic.warm(); sound.warm()
        loading = 2
        let done: @MainActor () -> Void = { [weak self] in self?.loading -= 1; if self?.loading == 0 { self?.sameLanguage(); Engine.read.raw("wake"); self?.refresh(); self?.ready = true } }
        Engine.math.load(done); Engine.read.load(done)
    }

    func show(_ next: String) {
        guard next != subject else { return }
        engine.hand(to: next == "read" ? .read : .math); subject = next; UserDefaults.standard.set(next, forKey: "subject")
        if next == "read" { Engine.read.raw("wake") }
        refresh()
    }

    func refresh() {
        Worlds.load(); look = engine.get(Look.self, "look") ?? Look(); look.remember()
        prefs = Engine.math.get(Prefs.self, "settings") ?? Prefs(); Puppet.buzz = prefs.haptics
        if subject == "read" { reading = Engine.read.get(ReadHome.self, "home"); if let r = reading { news(r.toasts, r.celeb) } } else { home = Engine.math.get(HomeInfo.self, "home") }
        if subject == "math" || units.isEmpty { units = Engine.math.get([MathUnit].self, "units") ?? [] }
        sound.style = look.sound; sound.win = look.win ?? []; sound.on = prefs.sound
    }

    // MARK: Language

    /// The problem makers and the screens always speak the same language.
    private func sameLanguage() {
        let l = Engine.math.get(Prefs.self, "settings")?.lang
        if l != Lang.now.code { Engine.math.raw("set", ["lang", "\"\(Lang.now.code)\""]) }
    }
    func speakSpanish(_ on: Bool) { guard on != Lang.now.es else { return }; Lang.now.pick(on); sameLanguage(); notes.clear(); refresh() }

    /// A paused practice test goes on. Otherwise he picks 10 questions or 30.
    func practiceTest() { if home?.ftest.going == true { start("ftest") } else { choosing = true } }

    /// The colors of the whole app. In the Worlds theme they are the colors of the unit he is in, or of unit n.
    func palette(_ scheme: ColorScheme, at n: Double? = nil) -> Palette {
        guard look.theme == "auto" else { return Palette.make(look.theme, accent: look.accent) }
        if subject == "read" { return Palette.make(Worlds.place(reader?.title ?? reading?.book?.title), accent: look.accent) }
        return Palette.make(Worlds.all[n ?? home?.world ?? 1] ?? Worlds.first, accent: look.accent)
    }
    func unit(_ n: Double) -> MathUnit? { units.first { $0.n == n } }

    // MARK: Practice sessions

    func start(_ mode: String, _ args: Any...) { take(Engine.math.get(SessionView.self, "go", array: [mode] + args)) }
    func call(_ name: String, _ args: Any...) { guard session != nil else { return }; take(Engine.math.get(SessionView.self, name, array: args)) }

    private func take(_ v: SessionView?) {
        guard let v else { return }
        voice.hush()
        for s in v.sounds ?? [] { sound.play(s); if prefs.haptics { Haptic.play(s) } }
        notes.say((v.toasts ?? []).compactMap(\.first)); if v.screen == "result" { notes.wait(3.4) }
        if let c = v.celeb { celebration = c }
        if v.screen == "none" { session = nil; refresh() } else { lastSession = v; session = v }
    }

    func leave() { Engine.math.raw("leave"); voice.hush(); session = nil; refresh() }
    /// From one practice straight into another. The screen stays up, so nothing slides down and back up.
    func swap(_ mode: String, _ args: Any...) { Engine.math.raw("leave"); voice.hush(); take(Engine.math.get(SessionView.self, "go", array: [mode] + args)) }

    func say(_ text: String) { notes.say([text]) }

    func speak(_ html: String, spanish: Bool = false) {
        let t = Self.spoken(html, spanish: spanish)
        if voice.talking { voice.hush(); if voice.said == t { return } }      // the same button again means stop
        voice.say(t, spanish ? "es-MX" : "en-US", 0.46)
    }
    private static let wordsEN: [(String, String)] = [("−", " negative "), ("–", " negative "), ("=", " equals "), ("+", " plus "), ("×", " times "), ("·", " times "), ("÷", " divided by "), ("±", " plus or minus "), ("°", " degrees "), ("≈", " is about "), ("√", " square root of "), ("∛", " cube root of "), ("π", " pi "), ("½", " one half "), ("⅓", " one third "), ("²", " squared "), ("³", " cubed "), ("′", " prime "), ("≤", " is less than or equal to "), ("≥", " is greater than or equal to "), ("→", " to ")]
    private static let wordsES: [(String, String)] = [("−", " menos "), ("–", " menos "), ("=", " es igual a "), ("+", " más "), ("×", " por "), ("·", " por "), ("÷", " entre "), ("±", " más o menos "), ("°", " grados "), ("≈", " es aproximadamente "), ("√", " raíz cuadrada de "), ("∛", " raíz cúbica de "), ("π", " pi "), ("½", " un medio "), ("⅓", " un tercio "), ("²", " al cuadrado "), ("³", " al cubo "), ("′", " prima "), ("≤", " es menor o igual que "), ("≥", " es mayor o igual que "), ("→", " a ")]
    private static func spoken(_ html: String, spanish: Bool) -> String {
        func walk(_ n: Node) -> String {
            switch n {
            case .text(let s): return s
            case .tag("svg", _, _): return " "
            case .tag(_, _, let kids):
                if n.cls.contains("fr"), kids.count >= 2 {
                    let top = walk(kids[0]), sum = top.range(of: #"\S\s*[+−–]\s*\S"#, options: .regularExpression) != nil
                    return " " + top + (sum ? (spanish ? ", todo sobre " : ", all over ") : (spanish ? " sobre " : " over ")) + walk(kids[1]) + " "
                }
                if n.name == "sup" {
                    let p = kids.map(walk).joined().trimmingCharacters(in: .whitespaces)
                    if p == "2" { return spanish ? " al cuadrado " : " squared " }; if p == "3" { return spanish ? " al cubo " : " cubed " }
                    return (spanish ? " a la potencia de " : " to the power of ") + p + " "
                }
                return kids.map(walk).joined() + (Markup.isBlock(n) ? ". " : "")
            }
        }
        var t = Markup.parse(html).map(walk).joined()
        // a minus between two things is "minus". A minus in front of a number is "negative".
        let minus = spanish ? " menos " : " minus "
        t = t.replacingOccurrences(of: #"([0-9A-Za-z)²³′]\s*)[−–](?=\s)"#, with: "$1" + minus, options: .regularExpression)
        t = t.replacingOccurrences(of: #"([0-9)a-z²³])[−–](?=[0-9(a-z])"#, with: "$1" + minus, options: .regularExpression)
        t = t.replacingOccurrences(of: #"(\d)\s*/\s*(\d)"#, with: spanish ? "$1 sobre $2" : "$1 over $2", options: .regularExpression)
        for (a, b) in spanish ? Self.wordsES : Self.wordsEN { t = t.replacingOccurrences(of: a, with: b) }
        return t.replacingOccurrences(of: #"\s+([.,?!:;)])"#, with: "$1", options: .regularExpression).replacingOccurrences(of: #"([?!.:])\s*\."#, with: "$1", options: .regularExpression)
    }

    // MARK: Settings and rewards

    func set(_ key: String, _ value: Any) {
        let json: String
        if let b = value as? Bool { json = b ? "true" : "false" } else { json = String(data: (try? JSONEncoder().encode(String(describing: value))) ?? Data(), encoding: .utf8) ?? "\"\"" }
        Engine.math.raw("set", [key, json])
        if key == "name" { Engine.read.raw("set", [key, json]) }
        refresh()
    }
    func equip(_ cat: String, _ id: String) {
        engine.raw("equip", [cat, id]); refresh()
        if prefs.haptics { Haptic.play("tick") }; if cat == "sound" || cat == "chime" { sound.play("rank") }
    }

    // MARK: Reading

    func open(_ id: String) {
        guard let r = Reader(id, self) else { say("That book’s words are missing. Remove it and add it again."); return }
        news(r.state.toasts ?? [], r.state.celeb); reader = r
    }
    func closeBook() { reader?.close(); reader = nil; refresh() }
    func hear(_ word: String) {
        voice.say(word.trimmingCharacters(in: .punctuationCharacters), "en-US", 0.42)
        if let s = Engine.read.get(ReaderState.self, "did", "hear") { news(s.toasts ?? [], s.celeb) }
    }
    func setReading(_ key: String, _ value: Any) {
        let json = value is String ? String(data: (try? JSONEncoder().encode(value as? String)) ?? Data(), encoding: .utf8) ?? "\"\"" : "\(value)"
        Engine.read.raw("set", [key, json])
    }

    // MARK: Backups: one file with Math, Reading and every book

    func backup() -> String {
        struct File: Encodable { var format = "atom-app"; var version = 1; var store: [String: String]; var books: [BookText] }
        Engine.math.raw("exportAll"); Engine.math.hand(to: .read)
        return (try? JSONEncoder().encode(File(store: Store.shared.data, books: Shelf.all()))).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
    /// Takes a backup from this app, from learnwithatom.org, or from the older Atom app.
    func restore(_ text: String) -> Bool {
        struct File: Decodable { var format: String; var store: [String: String]; var books: [BookText] }
        if let f = try? JSONDecoder().decode(File.self, from: Data(text.utf8)), f.format == "atom-app" {
            Shelf.clear(); f.books.forEach(Shelf.save); Store.shared.replace(f.store)
        } else if Engine.read.raw("restore", [text]) == "ok" {
            (Engine.read.get([BookText].self, "takeBooks") ?? []).forEach(Shelf.save); Engine.math.raw("importAll", [text])
        } else if Engine.math.raw("importAll", [text]) != "ok" { return false }
        Shelf.forgetDictionary(); takeoff = true; load(); return true
    }

    /// News from Reading, best first.
    func news(_ list: [String], _ c: Celebration?) {
        if let c { celebration = c; if prefs.haptics { Haptic.play("rank") } }
        let order = ["Mystery box", "Rank up", "Speed unlocked", "Daily goal", "All 3", "Season reward", "Badge", "Secret", "New theme", "Mission", "New unlocks"]
        let rank = { (t: String) in order.firstIndex { t.hasPrefix($0) } ?? order.count }
        let best = list.filter { c == nil || !($0.hasPrefix("Rank up") || $0.hasPrefix("New unlocks")) }.sorted { rank($0) < rank($1) }
        notes.say(best)
        if !best.isEmpty, c == nil { sound.play("mission") }
    }

    func setReminder(_ time: Date?) {
        let center = UNUserNotificationCenter.current(); center.removeAllPendingNotificationRequests()
        guard let time else { set("reminder", ""); return }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        Task {
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { set("reminder", ""); say("Turn on notifications in Settings first"); return }
            let c = UNMutableNotificationContent(); c.title = L("Atom is ready"); c.body = L("A few minutes keeps your streak going."); c.sound = .default
            try? await center.add(UNNotificationRequest(identifier: "daily", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)))
            set("reminder", String(format: "%02d:%02d", parts.hour ?? 16, parts.minute ?? 0))
        }
    }
}

/// Kept ready, because the first tap of a new one always comes late.
@MainActor enum Haptic {
    private static let note = UINotificationFeedbackGenerator(), heavy = UIImpactFeedbackGenerator(style: .heavy), light = UIImpactFeedbackGenerator(style: .light)
    static func warm() { note.prepare(); heavy.prepare(); light.prepare() }
    static func play(_ kind: String) {
        switch kind {
        case "good": note.notificationOccurred(.success); note.prepare()
        case "bad": note.notificationOccurred(.warning); note.prepare()
        case "rank", "mission", "badge": heavy.impactOccurred(); heavy.prepare()
        case "key": light.impactOccurred(intensity: 0.55); light.prepare()
        default: light.impactOccurred(intensity: 0.7); light.prepare()
        }
    }
}

/// Short chimes made on the fly, in whichever sound pack is picked. All of it happens off to the side, so a sound never holds up a tap.
@MainActor final class SoundBox {
    var style = Look().sound
    var win: [[Double]] = []        // Reading's win sound: pitch, slide to, start, length, shape, loudness
    var on = true
    private let maker = SoundMaker(), line = DispatchQueue(label: "atom.sound", qos: .userInteractive)
    func warm() { let m = maker; line.async { m.warm() } }
    func play(_ kind: String) { guard on else { return }; let m = maker, s = style, w = win; line.async { m.play(kind, s, w) } }
    func rest(_ done: @escaping @Sendable () -> Void) { let m = maker; line.async { m.pause(); done() } }
}
private final class SoundMaker: @unchecked Sendable {
    private var style = Look().sound, win: [[Double]] = []
    private let engine = AVAudioEngine(), player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var ready = false
    private let notes: [String: [(Double, Double)]] = ["good": [(660, 0.07), (880, 0.12)], "bad": [(196, 0.2)], "rank": [(523, 0.1), (659, 0.1), (784, 0.1), (1047, 0.3)], "mission": [(784, 0.08), (1047, 0.14)], "badge": [(880, 0.07), (1175, 0.07), (1568, 0.16)], "tick": [(1200, 0.04)], "end": [(523, 0.12), (392, 0.22)]]

    func warm() {
        guard !ready else { return }; ready = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient)   // never stops the student's own music, and stays quiet on silent mode
        engine.attach(player); engine.connect(player, to: engine.mainMixerNode, format: format); engine.prepare()
    }

    func pause() { guard ready, engine.isRunning else { return }; player.stop(); engine.pause() }
    private static func wave(_ shape: Int, _ p: Double) -> Double {
        switch shape { case 0: return sin(2 * Double.pi * p); case 2: return p < 0.5 ? 0.6 : -0.6; case 3: return 2 * p - 1; default: return 4 * abs(p - 0.5) - 1 }
    }
    private func tune() {
        let rate = format.sampleRate, notes = win.filter { $0.count == 6 }, end = min(5, notes.map { $0[2] + $0[3] }.max() ?? 0), count = Int((end + 0.05) * rate)
        guard count > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)), let out = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(count); for i in 0..<count { out[i] = 0 }
        for v in notes {
            let first = Int(v[2] * rate), n = min(Int(v[3] * rate), count - first), slide: Double = v[1] > 0 ? log(v[1] / max(1, v[0])) : 0, loud = v[5] * 1.1
            guard n > 1 else { continue }
            var phase = 0.0
            for i in 0..<n {
                let x = Double(i) / Double(n), fade = exp(-7.5 * x), rise = min(1, Double(i) / 440)
                out[first + i] += Float(Self.wave(Int(v[4]), phase) * loud * fade * rise)
                phase += v[0] * exp(slide * x) / rate; if phase >= 1 { phase -= phase.rounded(.down) }
            }
        }
        for i in 0..<count { out[i] = max(-0.95, min(0.95, out[i])) }
        player.stop(); player.scheduleBuffer(buffer); player.play()
    }

    func play(_ kind: String, _ look: Look.Sound, _ tunes: [[Double]]) {
        guard let seq = notes[kind] else { return }
        style = look; win = tunes; warm()
        if !engine.isRunning { try? engine.start() }
        guard engine.isRunning else { return }
        if kind == "rank", !win.isEmpty { tune(); return }
        let rate = format.sampleRate, total = seq.reduce(0) { $0 + $1.1 + style.gap } + (seq.last?.1 ?? 0) * style.len + 0.05, count = Int(total * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)), let out = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(count); for i in 0..<count { out[i] = 0 }
        var t = 0.0; let shape = ["sine": 0, "triangle": 1, "square": 2, "sawtooth": 3][style.type] ?? 1
        for (f, d) in seq {
            let freq = f * style.mul, len = d * style.len, first = Int(t * rate), n = Int(len * rate)
            for i in 0..<n where first + i < count {
                let x = Double(i) / rate, phase = (x * freq).truncatingRemainder(dividingBy: 1)
                let wave = Self.wave(shape, phase)
                out[first + i] += Float(wave * 0.16 * style.vol * exp(-5 * x / len) * min(1, Double(i) / 60))
            }
            t += d + style.gap
        }
        player.scheduleBuffer(buffer); player.play()
    }
}
