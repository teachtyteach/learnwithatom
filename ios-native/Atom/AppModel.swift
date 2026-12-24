import AVFoundation
import SwiftUI
import UserNotifications

/// Everything the screens share.
@MainActor
final class AppModel: ObservableObject {
    @Published var home: HomeInfo?
    @Published var units: [MathUnit] = []
    @Published var look = Look()
    @Published var prefs = Prefs()
    @Published var session: SessionView?
    @Published var celebration: Celebration?
    @Published var toast: String?
    /// Which half is on screen: "math" or "read". Rewards, badges and the season page ask this one.
    @Published var subject = UserDefaults.standard.string(forKey: "subject") ?? "math"
    @Published var reading: ReadHome?
    @Published var reader: Reader?          // the open book
    var engine: Engine { subject == "read" ? .read : .math }
    let sound = SoundBox()
    let voice = AVSpeechSynthesizer()
    private var toasts: [String] = []
    private var loading = 0
    private var toastTask: Task<Void, Never>?

    @Published var ready = false        // the problem makers are loaded
    @Published var takeoff = true       // Atom's take-off is on screen

    init() { load() }

    func load() {
        ready = false; Fonts.register()
        loading = 2
        let done: @MainActor () -> Void = { [weak self] in self?.loading -= 1; if self?.loading == 0 { Engine.read.raw("wake"); self?.refresh(); self?.ready = true } }
        Engine.math.load(done); Engine.read.load(done)
    }

    func show(_ next: String) {
        guard next != subject else { return }
        engine.hand(to: next == "read" ? .read : .math); subject = next; UserDefaults.standard.set(next, forKey: "subject")
        if next == "read" { Engine.read.raw("wake") }
        refresh()
    }

    func refresh() {
        look = engine.get(Look.self, "look") ?? Look()
        prefs = Engine.math.get(Prefs.self, "settings") ?? Prefs()
        if subject == "read" { reading = Engine.read.get(ReadHome.self, "home"); if let r = reading { news(r.toasts, r.celeb) } } else { home = Engine.math.get(HomeInfo.self, "home") }
        if subject == "math" || units.isEmpty { units = Engine.math.get([MathUnit].self, "units") ?? [] }
        sound.style = look.sound; sound.win = look.win ?? []; sound.on = prefs.sound
    }

    func palette(_ scheme: ColorScheme) -> Palette { Palette.make(look.theme == "auto" ? (scheme == .dark ? "dark" : "light") : look.theme, accent: look.accent) }
    func unit(_ n: Double) -> MathUnit? { units.first { $0.n == n } }

    // MARK: Practice sessions

    func start(_ mode: String, _ args: Any...) { take(Engine.math.get(SessionView.self, "go", array: [mode] + args)) }
    func call(_ name: String, _ args: Any...) { take(Engine.math.get(SessionView.self, name, array: args)) }

    private func take(_ v: SessionView?) {
        guard let v else { return }
        voice.stopSpeaking(at: .immediate)
        for s in v.sounds ?? [] { sound.play(s); if prefs.haptics { Haptic.play(s) } }
        (v.toasts ?? []).compactMap(\.first).forEach(say)
        if let c = v.celeb { celebration = c }
        if v.screen == "none" { session = nil; refresh() } else { session = v }
    }

    func leave() { Engine.math.raw("leave"); voice.stopSpeaking(at: .immediate); session = nil; refresh() }

    func say(_ text: String) { toasts.append(text); if toastTask == nil { nextToast() } }
    private func nextToast() {
        guard !toasts.isEmpty else { toastTask = nil; return }
        withAnimation(.snappy) { toast = toasts.removeFirst() }
        UIAccessibility.post(notification: .announcement, argument: toast)
        toastTask = Task { try? await Task.sleep(for: .seconds(2.2)); withAnimation(.snappy) { toast = nil }; try? await Task.sleep(for: .seconds(0.25)); nextToast() }
    }

    func speak(_ html: String, spanish: Bool = false) {
        if voice.isSpeaking { voice.stopSpeaking(at: .immediate); return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
        let u = AVSpeechUtterance(string: Self.spoken(html, spanish: spanish))
        u.voice = AVSpeechSynthesisVoice(language: spanish ? "es-MX" : "en-US"); u.rate = 0.46
        voice.speak(u)
    }
    private static func spoken(_ html: String, spanish: Bool) -> String {
        func walk(_ n: Node) -> String {
            switch n {
            case .text(let s): return s
            case .tag("svg", _, _): return " "
            case .tag(_, _, let kids):
                if n.cls.contains("fr"), kids.count >= 2 { return " \(walk(kids[0])) \(spanish ? "sobre" : "over") \(walk(kids[1])) " }
                if n.name == "sup" { return (spanish ? " a la " : " to the power of ") + kids.map(walk).joined() + " " }
                return kids.map(walk).joined() + (Markup.isBlock(n) ? ". " : "")
            }
        }
        var t = Markup.parse(html).map(walk).joined()
        for (a, b) in spanish ? [("−", " menos "), ("=", " igual a "), ("+", " más "), ("×", " por "), ("÷", " entre "), ("°", " grados ")] : [("−", " minus "), ("=", " equals "), ("+", " plus "), ("×", " times "), ("÷", " divided by "), ("°", " degrees "), ("≈", " is about "), ("√", " square root of ")] { t = t.replacingOccurrences(of: a, with: b) }
        return t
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
        voice.stopSpeaking(at: .immediate); try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
        let u = AVSpeechUtterance(string: word.trimmingCharacters(in: .punctuationCharacters)); u.voice = AVSpeechSynthesisVoice(language: "en-US"); u.rate = 0.42; voice.speak(u)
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

    /// News from Reading: at most three notes at a time, best ones first.
    func news(_ list: [String], _ c: Celebration?) {
        if let c { celebration = c; if prefs.haptics { Haptic.play("rank") } }
        let order = ["Mystery box", "Rank up", "Speed unlocked", "Daily goal", "All 3", "Season reward", "Badge", "Secret", "New theme", "Mission", "New unlocks"]
        let rank = { (t: String) in order.firstIndex { t.hasPrefix($0) } ?? order.count }
        let best = list.filter { c == nil || !($0.hasPrefix("Rank up") || $0.hasPrefix("New unlocks")) }.sorted { rank($0) < rank($1) }.prefix(3)
        best.forEach(say)
        if !best.isEmpty, c == nil { sound.play("mission") }
    }

    func setReminder(_ time: Date?) {
        let center = UNUserNotificationCenter.current(); center.removeAllPendingNotificationRequests()
        guard let time else { set("reminder", ""); return }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        Task {
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { set("reminder", ""); say("Turn on notifications in Settings first"); return }
            let c = UNMutableNotificationContent(); c.title = "Atom is ready"; c.body = "A few minutes keeps your streak going."; c.sound = .default
            try? await center.add(UNNotificationRequest(identifier: "daily", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)))
            set("reminder", String(format: "%02d:%02d", parts.hour ?? 16, parts.minute ?? 0))
        }
    }
}

@MainActor enum Haptic {
    static func play(_ kind: String) {
        switch kind {
        case "good": UINotificationFeedbackGenerator().notificationOccurred(.success)
        case "bad": UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case "rank", "mission", "badge": UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        default: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.7)
        }
    }
}

/// Short chimes made on the fly, in whichever sound pack is picked.
@MainActor final class SoundBox {
    var style = Look().sound
    var win: [[Double]] = []        // Reading's win sound: pitch, slide to, start, length, shape, loudness
    var on = true
    private let engine = AVAudioEngine(), player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var ready = false
    private let notes: [String: [(Double, Double)]] = ["good": [(660, 0.07), (880, 0.12)], "bad": [(196, 0.2)], "rank": [(523, 0.1), (659, 0.1), (784, 0.1), (1047, 0.3)], "mission": [(784, 0.08), (1047, 0.14)], "badge": [(880, 0.07), (1175, 0.07), (1568, 0.16)], "tick": [(1200, 0.04)], "end": [(523, 0.12), (392, 0.22)]]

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

    func play(_ kind: String) {
        guard on, let seq = notes[kind] else { return }
        if !ready {
            try? AVAudioSession.sharedInstance().setCategory(.ambient)   // never stops the student's own music, and stays quiet on silent mode
            engine.attach(player); engine.connect(player, to: engine.mainMixerNode, format: format); ready = true
        }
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
