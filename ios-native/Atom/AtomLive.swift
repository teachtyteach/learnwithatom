import SwiftUI
import UIKit
@preconcurrency import JavaScriptCore

/// Atom, alive. core.js works out where every piece of him is (the website runs the very same file), and this draws it.
/// He hangs on his own fire, looks where you touch, reacts when you tap him, and puts on what you pick.
@MainActor enum Puppet {
    struct Info: Decodable { var box: [String: [CGFloat]]; var dark: [String]; var shift: [String: String]; var top: [String: CGFloat] }
    static let info: Info = {
        guard let url = Bundle.main.url(forResource: "live", withExtension: "json"), let data = try? Data(contentsOf: url), let i = try? JSONDecoder().decode(Info.self, from: data) else { return Info(box: [:], dark: [], shift: [:], top: [:]) }
        return i
    }()
    static let js: JSContext = {
        let c = JSContext()!
        c.exceptionHandler = { _, e in Trace.add("atom: \(e?.toString() ?? "") line \(e?.objectForKeyedSubscript("line")?.toString() ?? "")") }
        if let url = Bundle.main.url(forResource: "core", withExtension: "js"), let code = try? String(contentsOf: url, encoding: .utf8) { c.evaluateScript(code + ";var __make=function(o){return AtomCore.make(o)}") }
        return c
    }()
    static func number(_ name: String) -> Int { Int(js.evaluateScript("AtomCore." + name)?.toInt32() ?? 0) }
    static let head = number("HEAD"), slot = number("SLOT")
    /// While the loading screen is up, the Atom on the page behind it waits for his cue.
    static var wait = false
    /// Where a finger is right now, so he can look at it.
    static var finger: CGPoint?
    static var buzz = true
}

/// Sees every touch and never takes one.
private final class FingerWatcher: UIGestureRecognizer, UIGestureRecognizerDelegate {
    static func add(to w: UIWindow) {
        guard w.gestureRecognizers?.contains(where: { $0 is FingerWatcher }) != true else { return }
        let g = FingerWatcher(target: nil, action: nil); g.cancelsTouchesInView = false; g.delaysTouchesBegan = false; g.delaysTouchesEnded = false; g.delegate = g; w.addGestureRecognizer(g)
    }
    private var turn = 0
    private func see(_ t: Set<UITouch>) { if let p = t.first?.location(in: nil) { Puppet.finger = p; turn += 1 } }
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent) { see(t) }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent) { see(t) }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent) { rest() }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent) { rest() }
    private func rest() { let n = turn; state = .failed; DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in if self?.turn == n { Puppet.finger = nil } } }
    override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}

final class AtomActor: UIView {
    struct Part { var life = "home", enter = "", then = "", mood = "", flight = "", taps = true, speed = 1.0, grow: CGFloat = 0 }
    var stage: ((Int) -> Void)?
    private let part: Part, puppet: JSValue, still: Bool
    private var look: Look, link: CADisplayLink?, last: CFTimeInterval = 0, said = 0, top: CGFloat = 0, topNow: CGFloat?, looking = false, breath: Double?, shown = false
    private static let ink = UIColor(red: 0.106, green: 0.145, blue: 0.314, alpha: 1).cgColor, pale = UIColor(red: 0.776, green: 0.827, blue: 0.925, alpha: 1).cgColor
    private static func hex(_ s: String) -> CGColor { UIColor(Color(hex: s)).cgColor }

    /// The pictures, in the order the numbers for them come.
    private static let names = ["check", "finl", "finr", "nozzle", "ant", "head", "logo", "eye", "iris", "eye", "iris", "neck", "face", "hat"]
    private struct Pic { let layer: CALayer; var box: CGPoint = .zero; var name = "" }
    private var pics: [Pic] = []
    private var head2 = CALayer(), nozzle2 = CALayer()              // colors that slowly change fade from one picture to the next
    private var lines: [Int: CAShapeLayer] = [:]                    // by shape number
    private var tint: [CAShapeLayer] = []                           // sparks and streaks, one layer per color
    private var eyes = [CALayer(), CALayer()], lidCuts = [CAShapeLayer(), CAShapeLayer()]
    private let brush = CALayer(), stroke = CAShapeLayer(), corner = CAShapeLayer()
    private var sky: CALayer?
    private let figure = CALayer()                                  // all of him. Hidden until he has been put together the first time

    init(_ part: Part, look: Look, still: Bool, sky wantsSky: Bool = false) {
        #if DEBUG
        let began = CACurrentMediaTime(); defer { Trace.add(String(format: "atom ready in %.1f ms", (CACurrentMediaTime() - began) * 1000)) }
        #endif
        self.part = part; self.look = look; self.still = still
        var o: [String: Any] = ["life": part.life]
        if !still, !part.enter.isEmpty { o["enter"] = part.enter }
        if !part.flight.isEmpty { o["flight"] = part.flight }
        puppet = Puppet.js.objectForKeyedSubscript("__make").call(withArguments: [o])
        super.init(frame: .zero)
        isUserInteractionEnabled = part.taps; clipsToBounds = false; isOpaque = false
        if wantsSky, let image = Art.image("space_bg")?.cgImage {
            let s = CALayer(), fade = CAGradientLayer(); s.contents = image; s.contentsGravity = .resize; fade.startPoint = CGPoint(x: 0, y: 0.5); fade.endPoint = CGPoint(x: 1, y: 0.5)
            fade.colors = [UIColor.clear.cgColor, UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]; fade.locations = [0, 0.09, 0.91, 1]; s.mask = fade; layer.addSublayer(s); sky = s
        }
        figure.opacity = 0; layer.addSublayer(figure)
        build(); dress()
        if !part.mood.isEmpty { felt = part.mood; puppet.invokeMethod("setMood", withArguments: [part.mood]) }
        if !part.then.isEmpty, !still { puppet.invokeMethod("then", withArguments: [part.then]) }
        if part.taps { addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped))) }
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: putting him together

    private func shape(_ n: Int, fill: CGColor? = nil, line: CGColor? = nil) {
        let l = CAShapeLayer(); l.fillColor = fill; l.strokeColor = line; l.lineCap = .round; l.lineJoin = .round; lines[n] = l; figure.addSublayer(l)
    }
    private func build() {
        let flying = !part.flight.isEmpty, space = part.flight == "sp"
        for n in Self.names { let l = CALayer(); l.anchorPoint = .zero; l.contentsGravity = .resize; l.minificationFilter = .trilinear; l.allowsEdgeAntialiasing = true; pics.append(Pic(layer: l, name: n)) }
        for l in [head2, nozzle2] { l.anchorPoint = .zero; l.contentsGravity = .resize; l.minificationFilter = .trilinear; l.isHidden = true }
        if flying { figure.addSublayer(pics[0].layer); stroke.fillColor = nil; stroke.strokeColor = UIColor.black.cgColor; stroke.lineCap = .round; stroke.lineJoin = .round; corner.fillColor = UIColor.black.cgColor; brush.addSublayer(stroke); brush.addSublayer(corner) }
        shape(0, fill: Self.hex(flying ? "#F2552E" : "#F9701E")); shape(1, fill: Self.hex(flying ? "#FCA526" : "#FDB02B")); shape(2, fill: Self.hex("#FFEDB0"))
        if flying {
            shape(3, fill: Self.hex("#F2552E"))
            for c in ["#F2552E", "#FCA526", "#D93A58", "#A9B6CF", "#D6DEEE", "#8FA0BF"] { let l = CAShapeLayer(); l.fillColor = Self.hex(c); tint.append(l); figure.addSublayer(l) }
        }
        for n in [1, 2, 4, 3] { figure.addSublayer(pics[n].layer) }
        figure.addSublayer(nozzle2); figure.addSublayer(pics[5].layer); figure.addSublayer(head2); figure.addSublayer(pics[6].layer)
        for i in 0..<2 {
            eyes[i].addSublayer(pics[7 + i * 2].layer); eyes[i].addSublayer(pics[8 + i * 2].layer); figure.addSublayer(eyes[i])
            shape(8 + i, line: Self.ink); shape(10 + i, line: Self.ink)
        }
        shape(12, line: Self.ink); shape(13, fill: Self.ink, line: Self.ink); shape(14, fill: Self.hex("#F43F5E"))
        for n in [11, 12, 13] { figure.addSublayer(pics[n].layer) }
        if flying { shape(15, line: Self.hex(space ? "#FFE6A3" : "#FB9A1E")) }
    }

    private func id(_ s: String) -> String { String(s.dropFirst(2)) }       // "g_hat_r_cap" is drawn upright as "a_hat_r_cap"
    private var color: String { let c = look.color; return c.hasPrefix("g_atomc_") ? String(c.dropFirst(8)) : "base" }
    private func set(_ n: Int, _ picture: String) {
        let l = pics[n].layer
        guard !picture.isEmpty, let b = Puppet.info.box[picture], let image = Art.image(picture)?.cgImage else { l.contents = nil; pics[n].name = ""; return }
        l.contents = image; l.bounds = CGRect(x: 0, y: 0, width: b[2] - b[0], height: b[3] - b[1]); pics[n].box = CGPoint(x: b[0], y: b[1]); pics[n].name = picture
    }
    private func dress() {
        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }
        for n in [0, 1, 2, 4, 6, 7, 8, 9, 10] where n > 0 || !part.flight.isEmpty { set(n, "a_" + Self.names[n]) }
        let shift = Puppet.info.shift[color], c = shift.map { $0 + "0" } ?? (Puppet.info.box["a_head_" + color] == nil ? "base" : color)
        set(5, "a_head_" + c); set(3, "a_nozzle_" + c); head2.isHidden = shift == nil; nozzle2.isHidden = shift == nil
        for l in [head2, nozzle2] { l.opacity = 0 }
        set(11, look.neck.isEmpty ? "" : "a_" + id(look.neck)); set(12, look.face.isEmpty ? "" : "a_" + id(look.face)); set(13, look.hat.isEmpty ? "" : "a_" + id(look.hat))
        let hat = String(look.hat.dropFirst(6)), bare = Art.hidesAntenna.contains(hat)
        puppet.setValue(!look.hat.isEmpty, forProperty: "hat"); puppet.setValue(!look.face.isEmpty, forProperty: "face"); puppet.setValue(!look.neck.isEmpty, forProperty: "neck"); puppet.setValue(!bare, forProperty: "antenna")
        top = min(bare ? -410 : -446, look.hat.isEmpty ? 0 : Puppet.info.top[hat] ?? -470)
        let ink = Puppet.info.dark.contains(color) ? Self.pale : Self.ink; for n in [10, 11, 12, 13] { lines[n]?.strokeColor = ink }       // dark metal needs a light smile
    }

    /// How he feels: sleepy at night, happy on a streak.
    static func mood(_ streak: Int) -> String { let h = Calendar.current.component(.hour, from: Date()); return h >= 21 || h < 5 ? "sleepy" : streak >= 3 ? "happy" : "" }

    /// He got something new. He puts it on; it doesn't just appear.
    func wear(_ new: Look) {
        guard new.hat != look.hat || new.face != look.face || new.neck != look.neck || new.color != look.color else { return }
        let old = look; look = new; dress()
        if still { draw(puppet.invokeMethod("pose", withArguments: [])); return }
        guard part.flight.isEmpty else { return }
        puppet.invokeMethod("play", withArguments: [new.hat != old.hat && !new.hat.isEmpty ? "hat" : new.face != old.face && !new.face.isEmpty ? "face" : new.neck != old.neck && !new.neck.isEmpty ? "neck" : new.color != old.color ? "flip" : "tilt"])
    }
    func act(_ name: String) { if !still { puppet.invokeMethod("play", withArguments: [name]) } }
    func breathe(_ start: Date?) { from = start }
    private var from: Date?, lived = 0.0
    func feel(_ mood: String) { if mood != felt { felt = mood; puppet.invokeMethod("setMood", withArguments: [mood]); if still { draw(puppet.invokeMethod("pose", withArguments: [])) } } }
    private var felt = ""

    // MARK: time

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard let window else { link?.invalidate(); link = nil; return }
        FingerWatcher.add(to: window)
        if still {
            draw(puppet.invokeMethod("pose", withArguments: []))
            if said == 0 { said = 2; DispatchQueue.main.async { [weak self] in self?.stage?(1) }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.stage?(2) } }
        } else if link == nil {
            let l = CADisplayLink(target: Beat(self), selector: #selector(Beat.tick)); l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60); l.add(to: .main, forMode: .common); link = l; last = 0
        }
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        if let sky { CATransaction.begin(); CATransaction.setDisableActions(true); sky.bounds = CGRect(x: 0, y: 0, width: bounds.width * 3, height: bounds.height * 3); sky.position = CGPoint(x: bounds.midX, y: bounds.midY); sky.mask?.frame = sky.bounds; CATransaction.commit() }
        if still { draw(puppet.invokeMethod("pose", withArguments: [])) } else if shown { draw(puppet.objectForKeyedSubscript("out")) }
        else if !part.flight.isEmpty { draw(puppet.invokeMethod("frame", withArguments: [0.0])) }      // the sky starts where his camera starts
    }
    /// The display link holds on to this, not to him, so he can go away.
    @MainActor private final class Beat: NSObject { weak var who: AtomActor?; init(_ w: AtomActor) { who = w }; @objc func tick(_ l: CADisplayLink) { if let who { who.tick(l) } else { l.invalidate() } } }

    private func tick(_ l: CADisplayLink) {
        if bounds.width < 2 || Puppet.wait && part.flight.isEmpty || isHidden { last = 0; return }
        var dt = last == 0 ? (shown ? 1.0 / 60 : 0) : l.timestamp - last; last = l.timestamp
        dt = min(dt, part.flight.isEmpty ? 0.1 : 1.0 / 24) * part.speed      // after a hiccup he carries on from where he was; he never skips
        #if DEBUG
        if Demo.keep, !part.flight.isEmpty { age += dt; if age > 0.55 { dt = 0 } }
        #endif
        if part.flight.isEmpty { watch() }
        lived += dt; if let from, lived > 0.9 { puppet.invokeMethod("breathe", withArguments: [CalmScene.breath(Date().timeIntervalSince(from)).0]) }
        #if DEBUG
        let began = CACurrentMediaTime()
        #endif
        draw(puppet.invokeMethod("frame", withArguments: [dt])); shown = true
        #if DEBUG
        cost += CACurrentMediaTime() - began; frames += 1; if frames == 240 { Trace.add(String(format: "atom %.2f ms a frame", cost / 240 * 1000)); cost = 0; frames = 0 }
        #endif
        let now = Int(puppet.objectForKeyedSubscript("stage")?.toInt32() ?? 0); if now > said { said = now; stage?(now) }
    }
    #if DEBUG
    private var age = 0.0, cost = 0.0, frames = 0
    #endif
    private func watch() {
        if let p = Puppet.finger, let window {
            let c = convert(CGPoint(x: bounds.midX, y: bounds.height * 0.4), to: window), dx = p.x - c.x, dy = p.y - c.y, d = max(170, hypot(dx, dy))
            puppet.invokeMethod("look", withArguments: [Double(dx / d), Double(dy / d)]); looking = true
        } else if looking { looking = false; puppet.invokeMethod("look", withArguments: []) }
    }
    @objc private func tapped(_ g: UITapGestureRecognizer) {
        guard !still, bounds.width > 0 else { return }
        let x = g.location(in: self).x / bounds.width * 2 - 1
        if puppet.invokeMethod("tap", withArguments: [Double(x), 0.0])?.toString().isEmpty == false, Puppet.buzz { Haptic.play("key") }
    }

    // MARK: drawing

    private func draw(_ value: JSValue?) {
        guard bounds.width > 1, let value, let ctx = Puppet.js.jsGlobalContextRef, let raw = JSObjectGetTypedArrayBytesPtr(ctx, value.jsValueRef, nil) else { return }
        let o = raw.assumingMemoryBound(to: Float.self), HEAD = Puppet.head, SLOT = Puppet.slot, w = bounds.width, h = bounds.height
        let s: CGFloat, x0: CGFloat, y0: CGFloat
        if part.flight.isEmpty {
            var up = topNow ?? top; up = still ? top : up + (top - up) * 0.14; topNow = up      // a tall hat makes him a little smaller, bit by bit
            var grow = part.grow; if grow <= 0 { grow = h < 80 ? 1.3 : h < 112 ? 1.2 : 1.08 }
            let tall = h * grow; s = tall / (104 - up); x0 = w / 2; y0 = (h - tall) / 2 - up * s
        } else {
            let cam = puppet.invokeMethod("camera", withArguments: [])
            var v: [CGFloat] = [5, 20, 1000]; if let cam { for i in 0..<3 { v[i] = CGFloat(cam.atIndex(i).toDouble()) } }
            s = w / v[2]; x0 = -v[0] * s; y0 = -v[1] * s
            if let sky { let k = 1000 / v[2]; sky.setAffineTransform(CGAffineTransform(translationX: ((505 - v[0]) / v[2] - 0.5) * w, y: ((520 - v[1]) / v[2] - 0.5) * w).scaledBy(x: k, y: k)) }
        }
        let world = CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: x0, ty: y0)
        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }
        figure.opacity = min(1, max(0, o[1]))

        // pictures
        for n in pics.indices {
            let b = 2 + n * 7, a = o[b + 6], l = pics[n].layer; if a < 0.01 || l.contents == nil { if !l.isHidden { l.isHidden = true }; continue }
            if l.isHidden { l.isHidden = false }; l.opacity = min(1, a)
            let m = CGAffineTransform(a: CGFloat(o[b]), b: CGFloat(o[b + 1]), c: CGFloat(o[b + 2]), d: CGFloat(o[b + 3]), tx: CGFloat(o[b + 4]), ty: CGFloat(o[b + 5]))
            l.setAffineTransform(m.translatedBy(x: pics[n].box.x, y: pics[n].box.y).concatenating(world))
        }
        if !head2.isHidden { shift(o, world) }

        // shapes
        func path(_ n: Int, _ pick: ((Int) -> Bool)? = nil, close: Bool) -> CGPath? {
            let b = HEAD + n * SLOT, c = Int(o[b]); guard c > 0 else { return nil }
            let p = CGMutablePath(); var up = true, k = 0
            for j in 0..<c {
                let px = o[b + 1 + j * 2], py = o[b + 2 + j * 2]
                if px == 99999 { if !up, close, pick?(k) ?? true { p.closeSubpath() }; up = true; k += 1; continue }
                if let pick, !pick(k) { continue }
                let q = CGPoint(x: CGFloat(px) * s + x0, y: CGFloat(py) * s + y0); if up { p.move(to: q); up = false } else { p.addLine(to: q) }
            }
            if !up, close { p.closeSubpath() }
            return p
        }
        let size = sqrt(abs(CGFloat(o[37] * o[40] - o[38] * o[39]))) * s, gold = !part.flight.isEmpty && puppet.objectForKeyedSubscript("gold")?.toBool() == true
        for (n, l) in lines {
            l.path = path(n, close: n != 8 && n != 9 && n != 10 && n != 11 && n != 12 && n != 15)
            switch n { case 8, 9: l.lineWidth = 11 * size; case 10, 11: l.lineWidth = 12.5 * size; case 12: l.lineWidth = 11.5 * size; case 13: l.lineWidth = 9 * size; case 15: l.lineWidth = 9 * s; default: break }
        }
        if !part.flight.isEmpty {
            if gold != wasGold { wasGold = gold; lines[0]?.fillColor = Self.hex(gold ? "#FB8A22" : "#F2552E"); lines[1]?.fillColor = Self.hex(gold ? "#FDC23A" : "#FCA526") }
            for i in 0..<2 { tint[i].path = path(4, { $0 % 2 == i }, close: true) }
            let which: [[Int]] = [[0, 5], [1], [2, 3], [4]]; for i in 0..<4 { tint[2 + i].path = path(5, { which[i].contains($0 % 6) }, close: true) }
            paint(o, s, path(16, close: false), path(17, close: true))
        }
        for i in 0..<2 {
            if let cut = path(6 + i, close: true) { lidCuts[i].path = cut; if eyes[i].mask == nil { eyes[i].mask = lidCuts[i] } } else if eyes[i].mask != nil { eyes[i].mask = nil }
        }
    }
    private var wasGold = false

    /// The check shows up behind his fire, one brush stroke at a time.
    private func paint(_ o: UnsafeMutablePointer<Float>, _ s: CGFloat, _ line: CGPath?, _ dot: CGPath?) {
        let l = pics[0].layer
        if o[0] < 0 { if l.mask != nil { l.mask = nil }; return }
        if l.mask == nil { l.mask = brush }
        // the mask is in the picture's own space, so undo where the picture is
        var back = l.affineTransform().inverted(); stroke.path = line?.copy(using: &back); corner.path = dot?.copy(using: &back); stroke.lineWidth = CGFloat(max(0, o[0]))
    }
    /// Colors that move: rainbow goes around, sunset and galaxy go back and forth.
    private func shift(_ o: UnsafeMutablePointer<Float>, _ world: CGAffineTransform) {
        guard let kind = Puppet.info.shift[color] else { return }
        let t = CACurrentMediaTime(), n = kind == "rainbow" ? 12 : 4, u = kind == "rainbow" ? t / 7 * 12 : (0.5 - 0.5 * cos(t * .pi / 3)) * (Double(n) - 1.001), k = Int(u) % n, next = (k + 1) % n
        for (i, l, name) in [(5, head2, "a_head_"), (3, nozzle2, "a_nozzle_")] {
            let a = "\(name)\(kind)\(k)"; if pics[i].name != a { set(i, a); l.contents = Art.image("\(name)\(kind)\(next)")?.cgImage; l.bounds = pics[i].layer.bounds }
            l.setAffineTransform(pics[i].layer.affineTransform()); l.opacity = Float(u - floor(u))
        }
    }
}

/// Atom as a SwiftUI view. He takes the space he is given and may lean a little past its edges.
struct LiveAtom: UIViewRepresentable {
    var look: Look
    var part = AtomActor.Part()
    var sky = false
    var breathing: Date?
    var beat = 0                // when this changes he does `again`
    var again = "nod"
    var stage: ((Int) -> Void)?
    @Environment(\.accessibilityReduceMotion) private var still
    final class Memory { var beat = 0 }
    func makeCoordinator() -> Memory { Memory() }
    func makeUIView(context: Context) -> AtomActor { let v = AtomActor(part, look: look, still: still, sky: sky); v.stage = stage; v.breathe(breathing); context.coordinator.beat = beat; return v }
    func updateUIView(_ v: AtomActor, context: Context) { v.stage = stage; v.wear(look); v.feel(part.mood); v.breathe(breathing); if context.coordinator.beat != beat { context.coordinator.beat = beat; v.act(again) } }
    func sizeThatFits(_ p: ProposedViewSize, uiView: AtomActor, context: Context) -> CGSize? { p.replacingUnspecifiedDimensions(by: CGSize(width: 120, height: 130)) }
}
