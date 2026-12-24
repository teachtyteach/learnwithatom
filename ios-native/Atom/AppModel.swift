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
    let engine = Engine.shared
    let sound = SoundBox()
    let voice = AVSpeechSynthesizer()
    private var toasts: [String] = []
    private var toastTask: Task<Void, Never>?

    @Published var ready = false        // the problem makers are loaded
    @Published var takeoff = true       // Atom's take-off is on screen

    init() { load() }

    func load() { ready = false; engine.load { [weak self] in self?.refresh(); self?.ready = true } }

    func refresh() {
        look = engine.get(Look.self, "look") ?? Look()
        prefs = engine.get(Prefs.self, "settings") ?? Prefs()
        home = engine.get(HomeInfo.self, "home")
        units = engine.get([MathUnit].self, "units") ?? []
        sound.style = look.sound; sound.on = prefs.sound
    }

    func palette(_ scheme: ColorScheme) -> Palette { Palette.make(look.theme == "auto" ? (scheme == .dark ? "dark" : "light") : look.theme, accent: look.accent) }
    func unit(_ n: Double) -> MathUnit? { units.first { $0.n == n } }

    // MARK: Practice sessions

    func start(_ mode: String, _ args: Any...) { take(engine.get(SessionView.self, "go", array: [mode] + args)) }
    func call(_ name: String, _ args: Any...) { take(engine.get(SessionView.self, name, array: args)) }

    private func take(_ v: SessionView?) {
        guard let v else { return }
        voice.stopSpeaking(at: .immediate)
        for s in v.sounds ?? [] { sound.play(s); if prefs.haptics { Haptic.play(s) } }
        (v.toasts ?? []).compactMap(\.first).forEach(say)
        if let c = v.celeb { celebration = c }
        if v.screen == "none" { session = nil; refresh() } else { session = v }
    }

    func leave() { _ = engine.raw("leave"); voice.stopSpeaking(at: .immediate); session = nil; refresh() }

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
        _ = engine.raw("set", [key, json]); refresh()
    }
    func equip(_ cat: String, _ id: String) {
        _ = engine.raw("equip", [cat, id]); refresh()
        if prefs.haptics { Haptic.play("tick") }; if cat == "sound" { sound.play("rank") }
    }

    func restore(_ text: String) -> Bool { let ok = engine.restore(text); if ok { takeoff = true; load() }; return ok }

    func setReminder(_ time: Date?) {
        let center = UNUserNotificationCenter.current(); center.removeAllPendingNotificationRequests()
        guard let time else { set("reminder", ""); return }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        Task {
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { set("reminder", ""); say("Turn on notifications in Settings first"); return }
            let c = UNMutableNotificationContent(); c.title = "Time for math"; c.body = "Three quick questions keep your streak going."; c.sound = .default
            try? await center.add(UNNotificationRequest(identifier: "daily", content: c, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)))
            set("reminder", String(format: "%02d:%02d", parts.hour ?? 16, parts.minute ?? 0))
        }
    }
}

extension Engine {
    func get<T: Decodable>(_ type: T.Type, _ name: String, array: [Any]) -> T? {
        let text = raw(name, array)
        do { return try JSONDecoder().decode(T.self, from: Data(text.utf8)) } catch { NSLog("ATOM decode %@ %@ %@", name, String(describing: error), String(text.prefix(400))); return nil }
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
    var on = true
    private let engine = AVAudioEngine(), player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var ready = false
    private let notes: [String: [(Double, Double)]] = ["good": [(660, 0.07), (880, 0.12)], "bad": [(196, 0.2)], "rank": [(523, 0.1), (659, 0.1), (784, 0.1), (1047, 0.3)], "mission": [(784, 0.08), (1047, 0.14)], "badge": [(880, 0.07), (1175, 0.07), (1568, 0.16)], "tick": [(1200, 0.04)], "end": [(523, 0.12), (392, 0.22)]]

    func play(_ kind: String) {
        guard on, let seq = notes[kind] else { return }
        if !ready {
            try? AVAudioSession.sharedInstance().setCategory(.ambient)   // never stops the student's own music, and stays quiet on silent mode
            engine.attach(player); engine.connect(player, to: engine.mainMixerNode, format: format); ready = true
        }
        if !engine.isRunning { try? engine.start() }
        guard engine.isRunning else { return }
        let rate = format.sampleRate, total = seq.reduce(0) { $0 + $1.1 + style.gap } + (seq.last?.1 ?? 0) * style.len + 0.05, count = Int(total * rate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)), let out = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = AVAudioFrameCount(count); for i in 0..<count { out[i] = 0 }
        var t = 0.0
        for (f, d) in seq {
            let freq = f * style.mul, len = d * style.len, first = Int(t * rate), n = Int(len * rate)
            for i in 0..<n where first + i < count {
                let x = Double(i) / rate, phase = (x * freq).truncatingRemainder(dividingBy: 1)
                let wave: Double = switch style.type { case "square": phase < 0.5 ? 0.6 : -0.6; case "sawtooth": 2 * phase - 1; case "sine": sin(2 * .pi * phase); default: 4 * abs(phase - 0.5) - 1 }
                out[first + i] += Float(wave * 0.16 * style.vol * exp(-5 * x / len) * min(1, Double(i) / 60))
            }
            t += d + style.gap
        }
        player.scheduleBuffer(buffer); player.play()
    }
}
