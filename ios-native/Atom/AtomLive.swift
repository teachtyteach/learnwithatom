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
    static let head = number("HEAD"), slot = number("SLOT"), bits = number("BITS"), fxHead = 13

    // MARK: boosters

    static let kinds: [String] = js.evaluateScript("AtomCore.KIND")?.toArray() as? [String] ?? []
    private static var glyphs: [Int: CGPath] = [:], sprites: [String: CGImage] = [:], checks: [String: CGImage] = [:]
    /// The colors of a booster: outside, middle, core, two flecks, then its bits. Empty for his own fire.
    static func colors(_ id: String, _ t: Double = 0) -> [String] { id.isEmpty ? [] : js.evaluateScript("AtomCore.colors")?.call(withArguments: [id, t])?.toArray() as? [String] ?? [] }
    static let turning: Set<String> = Set(js.evaluateScript("Object.keys(AtomCore.FIRES).filter(function(k){return AtomCore.FIRES[k].turn})")?.toArray() as? [String] ?? [])
    /// How far a little thing reaches, in its own units.
    static func reach(_ k: Int) -> CGFloat { kinds[k] == "streak" ? 2 : 1.4 }
    private static func glyph(_ k: Int) -> CGPath {
        if let g = glyphs[k] { return g }
        let p = CGMutablePath(); var up = true
        for q in js.evaluateScript("AtomCore.GLY[AtomCore.KIND[\(k)]]")?.toArray() as? [[Double]] ?? [] { if q[0] == 99999 { p.closeSubpath(); up = true } else { let v = CGPoint(x: q[0], y: q[1]); if up { p.move(to: v); up = false } else { p.addLine(to: v) } } }
        if !up { p.closeSubpath() }; glyphs[k] = p; return p
    }
    /// One little thing in one color, drawn once and then only moved.
    static func sprite(_ k: Int, _ color: String, rim: Bool) -> CGImage? {
        let key = "\(k)\(color)\(rim)"; if let i = sprites[key] { return i }
        let kind = kinds[k], r = reach(k), side: CGFloat = kind == "shock" ? 640 : kind == "glow" ? 160 : 96, c = UIColor(Color(hex: color)), f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = false
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: f).image { x in
            let g = x.cgContext
            if kind == "glow" {
                let m = CGPoint(x: side / 2, y: side / 2); if let d = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [c.cgColor, c.withAlphaComponent(0.6).cgColor, c.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 0.35, 1]) { g.drawRadialGradient(d, startCenter: m, startRadius: 0, endCenter: m, endRadius: side / 2 / r, options: []) }
                return
            }
            g.translateBy(x: side / 2, y: side / 2); g.scaleBy(x: side / 2 / r, y: side / 2 / r)
            if rim, kind != "streak", kind != "shock", kind != "ring" { var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; c.getRed(&h, green: &s, blue: &b, alpha: &a); g.setStrokeColor(UIColor(red: h * 0.66, green: s * 0.66, blue: b * 0.66, alpha: 1).cgColor); g.setLineWidth(0.3); g.setLineJoin(.round); g.addPath(glyph(k)); g.strokePath() }
            g.setFillColor(c.cgColor); g.addPath(glyph(k)); g.fillPath(using: .evenOdd)
        }.cgImage
        sprites[key] = image; return image
    }
    /// His check, burned in the color of his booster.
    static func check(_ id: String) -> CGImage? {
        guard let plain = Art.image("a_check")?.cgImage else { return nil }
        guard let ramp = id.isEmpty ? nil : js.evaluateScript("AtomCore.ramp")?.call(withArguments: [id])?.toArray() as? [String], ramp.count == 4 else { return plain }
        if let c = checks[id] { return c }
        let w = plain.width, h = plain.height, at = [0, 0.42, 0.66, 1.0]
        guard let x = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let data = x.data else { return plain }
        x.draw(plain, in: CGRect(x: 0, y: 0, width: w, height: h))
        let rgb: [[Double]] = ramp.map { var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; UIColor(Color(hex: $0)).getRed(&r, green: &g, blue: &b, alpha: &a); return [Double(r) * 255, Double(g) * 255, Double(b) * 255] }
        var table = [Int](repeating: 0, count: 768)
        for i in 0..<256 { var t = max(0, min(1, (Double(i) - 29) / 208)); let k = t < at[1] ? 0 : t < at[2] ? 1 : 2; t = (t - at[k]) / (at[k + 1] - at[k]); for j in 0..<3 { table[i * 3 + j] = Int(rgb[k][j] + (rgb[k + 1][j] - rgb[k][j]) * t) } }
        let p = data.assumingMemoryBound(to: UInt8.self)
        table.withUnsafeBufferPointer { q in
            for i in 0..<(w * h) { let o = i * 4, a = Int(p[o + 3]); if a == 0 { continue }; let g = min(255, Int(p[o + 1]) * 255 / a) * 3; p[o] = UInt8(q[g] * a / 255); p[o + 1] = UInt8(q[g + 1] * a / 255); p[o + 2] = UInt8(q[g + 2] * a / 255) }
        }
        let made = x.makeImage() ?? plain; checks[id] = made; return made
    }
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

/// The little things that fly: hearts, leaves, bolts, sparks. Each one is a picture that only gets moved.
@MainActor private final class Flock {
    let host = CALayer()
    private var pool: [CALayer] = [], keys: [Int] = [], used = 0
    /// list: how many, then for each: what, color, x, y, size, turn, alpha
    func draw(_ o: UnsafePointer<Float>, _ world: CGAffineTransform, rim: Bool, only: ((Int) -> Bool)? = nil, color: (Int) -> String?) {
        let n = Int(o[0]); var k = 0
        for i in 0..<max(0, n) {
            let b = 1 + i * 7, c = Int(o[b + 1]); if o[b + 4] < 0.3 || o[b + 6] < 0.02 || only?(c) == false { continue }
            guard let hex = color(c) else { continue }
            if k == pool.count { let l = CALayer(); l.allowsEdgeAntialiasing = false; host.addSublayer(l); pool.append(l); keys.append(-1) }
            let l = pool[k], what = Int(o[b]), key = what * 64 + c; if keys[k] != key { keys[k] = key; l.contents = Puppet.sprite(what, hex, rim: rim); let r = Puppet.reach(what) * 2; l.bounds = CGRect(x: 0, y: 0, width: r, height: r) }
            if l.isHidden { l.isHidden = false }; l.opacity = min(1, o[b + 6]); let z = CGFloat(o[b + 4]), a = CGFloat(o[b + 5])
            l.setAffineTransform(CGAffineTransform(a: cos(a) * z, b: sin(a) * z, c: -sin(a) * z, d: cos(a) * z, tx: CGFloat(o[b + 2]), ty: CGFloat(o[b + 3])).concatenating(world)); k += 1
        }
        if k < used { for i in k..<used { pool[i].isHidden = true } }; used = k
    }
    func forget() { for i in keys.indices { keys[i] = -1 } }
}

final class AtomActor: UIView {
    struct Part { var life = "home", enter = "", then = "", mood = "", flight = "", taps = true, speed = 1.0, grow: CGFloat = 0, win: Win? = nil }
    /// A big win: the badge that slams in, the one it replaces, and how big a deal it is.
    struct Win { var badge: UIImage? = nil, old: UIImage? = nil, big = 0 }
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
    private let root = CALayer(), bits = Flock()
    private var fire: [String] = []                                 // the colors of his booster
    private let figure = CALayer()                                  // all of him. Hidden until he has been put together the first time

    init(_ part: Part, look: Look, still: Bool, sky wantsSky: Bool = false) {
        #if DEBUG
        let began = CACurrentMediaTime(); defer { Trace.add(String(format: "atom ready in %.1f ms", (CACurrentMediaTime() - began) * 1000)) }
        #endif
        self.part = part; self.look = look; self.still = still
        var o: [String: Any] = ["life": part.life]
        if !still, !part.enter.isEmpty { o["enter"] = part.enter }
        if !part.flight.isEmpty { o["flight"] = part.flight }
        if !look.fire.isEmpty { o["fire"] = look.fire }; if let w = part.win { o["show"] = true; o["big"] = w.big }
        puppet = Puppet.js.objectForKeyedSubscript("__make").call(withArguments: [o])
        super.init(frame: .zero)
        isUserInteractionEnabled = part.taps; clipsToBounds = false; isOpaque = false
        if wantsSky, let image = Art.image("space_bg")?.cgImage {
            let s = CALayer(), fade = CAGradientLayer(); s.contents = image; s.contentsGravity = .resize; fade.startPoint = CGPoint(x: 0, y: 0.5); fade.endPoint = CGPoint(x: 1, y: 0.5)
            fade.colors = [UIColor.clear.cgColor, UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]; fade.locations = [0, 0.09, 0.91, 1]; s.mask = fade; root.addSublayer(s); sky = s
        }
        layer.addSublayer(root); figure.opacity = 0; if part.win == nil { root.addSublayer(figure) } else { stageLayers() }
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
        figure.addSublayer(bits.host)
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
        if !part.flight.isEmpty { pics[0].layer.contents = Puppet.check(look.fire) }; burn(look.fire)
        let shift = Puppet.info.shift[color], c = shift.map { $0 + "0" } ?? (Puppet.info.box["a_head_" + color] == nil ? "base" : color)
        set(5, "a_head_" + c); set(3, "a_nozzle_" + c); head2.isHidden = shift == nil; nozzle2.isHidden = shift == nil
        for l in [head2, nozzle2] { l.opacity = 0 }
        set(11, look.neck.isEmpty ? "" : "a_" + id(look.neck)); set(12, look.face.isEmpty ? "" : "a_" + id(look.face)); set(13, look.hat.isEmpty ? "" : "a_" + id(look.hat))
        let hat = String(look.hat.dropFirst(6)), bare = Art.hidesAntenna.contains(hat)
        puppet.setValue(!look.hat.isEmpty, forProperty: "hat"); puppet.setValue(!look.face.isEmpty, forProperty: "face"); puppet.setValue(!look.neck.isEmpty, forProperty: "neck"); puppet.setValue(!bare, forProperty: "antenna")
        top = min(bare ? -410 : -446, look.hat.isEmpty ? 0 : Puppet.info.top[hat] ?? -470)
        let ink = Puppet.info.dark.contains(color) ? Self.pale : Self.ink; for n in [10, 11, 12, 13] { lines[n]?.strokeColor = ink }       // dark metal needs a light smile
    }

    /// The colors of his fire. A new booster only changes them once the old fire has gone out.
    private func burn(_ id: String, _ t: Double = 0) {
        if lit != id { lit = id; bits.forget() }
        fire = Puppet.colors(id, t); let flying = !part.flight.isEmpty, own = flying ? wasGold ? ["#FB8A22", "#FDC23A", "#FFEDB0"] : ["#F2552E", "#FCA526", "#FFEDB0"] : ["#F9701E", "#FDB02B", "#FFEDB0"]
        for i in 0..<3 { lines[i]?.fillColor = Self.hex(fire.isEmpty ? own[i] : fire[i]) }
        if flying { let f = fire.isEmpty ? ["#F2552E", "#FCA526", "#F2552E"] : [fire[3], fire[4], fire[0]]; tint[0].fillColor = Self.hex(f[0]); tint[1].fillColor = Self.hex(f[1]); if !fire.isEmpty { tint[2].fillColor = Self.hex(f[2]) } }
    }
    private var lit = "?"

    /// How he feels: sleepy at night, happy on a streak.
    static func mood(_ streak: Int) -> String { let h = Calendar.current.component(.hour, from: Date()); return h >= 21 || h < 5 ? "sleepy" : streak >= 3 ? "happy" : "" }

    /// He got something new. He puts it on; it doesn't just appear.
    func wear(_ new: Look) {
        guard new.hat != look.hat || new.face != look.face || new.neck != look.neck || new.color != look.color || new.fire != look.fire else { return }
        let old = look, now = lit; look = new; dress(); if new.fire != old.fire, !still, part.flight.isEmpty || said >= 6 { burn(now) }      // the old fire goes out first
        if new.fire != old.fire { puppet.invokeMethod("booster", withArguments: [new.fire, still]) }
        if still { draw(puppet.invokeMethod("pose", withArguments: [])); return }
        guard part.flight.isEmpty || part.win != nil && said >= 6 else { return }
        if new.fire != old.fire, new.hat == old.hat, new.face == old.face, new.neck == old.neck, new.color == old.color { return }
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
            if said == 0 { let end = part.win == nil ? 2 : 6; said = end; DispatchQueue.main.async { [weak self] in self?.stage?(1) }; DispatchQueue.main.asyncAfter(deadline: .now() + (part.win == nil ? 0.5 : 0.1)) { [weak self] in self?.stage?(end) } }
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
        if part.flight.isEmpty || part.win != nil && said >= 6 { watch() }
        lived += dt; if let from, lived > 0.9 { puppet.invokeMethod("breathe", withArguments: [CalmScene.breath(Date().timeIntervalSince(from)).0]) }
        #if DEBUG
        let began = CACurrentMediaTime()
        #endif
        draw(puppet.invokeMethod("frame", withArguments: [dt])); shown = true
        #if DEBUG
        cost += CACurrentMediaTime() - began; frames += 1; if frames == 240 { Trace.add(String(format: "atom %.2f ms a frame", cost / 240 * 1000)); cost = 0; frames = 0 }
        #endif
        #if DEBUG
        let took = (CACurrentMediaTime() - began) * 1000; if took > 25 { Trace.add(String(format: "atom long frame %.0f ms", took)) }
        #endif
        let now = Int((puppet.objectForKeyedSubscript("stage")?.toDouble() ?? 0) * (part.win == nil ? 1 : 2)); if now > said { said = now; stage?(now) }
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
            if gold != wasGold { wasGold = gold; if fire.isEmpty { burn("") } }
            for i in 0..<2 { tint[i].path = path(4, { $0 % 2 == i }, close: true) }
            let which: [[Int]] = [[0, 5], [1], [2, 3], [4]]; for i in 0..<4 { tint[2 + i].path = path(5, { which[i].contains($0 % 6) }, close: true) }
            paint(o, s, path(16, close: false), path(17, close: true))
        }
        // his fire
        let burning = still ? look.fire : puppet.objectForKeyedSubscript("fire")?.toString() ?? ""; if burning != lit { burn(burning, CACurrentMediaTime()) } else if Puppet.turning.contains(burning), !still { burn(burning, CACurrentMediaTime()) }
        let hues = fire; bits.draw(o + Puppet.bits, world, rim: true, color: { 5 + $0 < hues.count ? hues[5 + $0] : hues.first })
        if part.win != nil { perform(s, world) }
        for i in 0..<2 {
            if let cut = path(6 + i, close: true) { lidCuts[i].path = cut; if eyes[i].mask == nil { eyes[i].mask = lidCuts[i] } } else if eyes[i].mask != nil { eyes[i].mask = nil }
        }
    }
    private var wasGold = false

    // MARK: a big win

    #if DEBUG
    private var told = false
    #endif
    private let far = Flock(), near = Flock(), rays = CALayer(), oldBadge = CALayer(), badge = CALayer(), shine = CAGradientLayer(), shineBox = CALayer(), flash = CALayer(), shade = CALayer()
    private static let soft: CGImage? = UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = false; return f }()).image { x in
        if let d = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [0.5, 0].map { UIColor(red: 0.03, green: 0.05, blue: 0.18, alpha: $0).cgColor } as CFArray, locations: [0, 1]) { x.cgContext.drawRadialGradient(d, startCenter: CGPoint(x: 64, y: 64), startRadius: 0, endCenter: CGPoint(x: 64, y: 64), endRadius: 64, options: []) }
    }.cgImage
    private static let beams: CGImage? = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 900), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = false; return f }()).image { x in
        let g = x.cgContext, m = CGPoint(x: 450, y: 450); g.setFillColor(UIColor(red: 1, green: 0.94, blue: 0.745, alpha: 0.30).cgColor)
        for i in 0..<16 { let a = Double(i) * .pi / 8; g.move(to: m); g.addArc(center: m, radius: 450, startAngle: a, endAngle: a + 0.122, clockwise: false); g.closePath() }; g.fillPath()
        g.setBlendMode(.destinationIn); if let d = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [1, 1, 0.55, 0].map { UIColor(white: 0, alpha: $0).cgColor } as CFArray, locations: [0, 0.12, 0.40, 0.92]) { g.drawRadialGradient(d, startCenter: m, startRadius: 0, endCenter: m, endRadius: 450, options: [.drawsAfterEndLocation]) }
    }.cgImage
    private func stageLayers() {
        guard let w = part.win else { return }
        rays.contents = Self.beams; rays.opacity = 0; oldBadge.contents = w.old?.cgImage; badge.contents = w.badge?.cgImage; flash.backgroundColor = UIColor.white.cgColor; flash.opacity = 0
        for b in [oldBadge, badge] { b.contentsGravity = .resizeAspect; b.opacity = 0; b.minificationFilter = .trilinear }
        shade.contents = Self.soft; shade.opacity = 0
        let cut = CALayer(); cut.contents = w.badge?.cgImage; cut.contentsGravity = .resizeAspect; shineBox.mask = cut; shine.colors = [UIColor.white.withAlphaComponent(0).cgColor, UIColor.white.withAlphaComponent(0.85).cgColor, UIColor.white.withAlphaComponent(0).cgColor]; shine.startPoint = CGPoint(x: 0.1, y: 0.4); shine.endPoint = CGPoint(x: 0.9, y: 0.6); shineBox.addSublayer(shine); badge.addSublayer(shineBox)
        warmSprites()
        for l in [rays, far.host, shade, oldBadge, figure, badge, near.host, flash] { root.addSublayer(l) }
    }
    /// Every spark the show will need is drawn ahead, a few at a time, so nothing has to be drawn when the badge lands.
    private func warmSprites() {
        let c = Puppet.colors(look.fire)
        var hues: [String] = ["#F9701E", "#FDB02B", "#FFE9A8", "#FBBF24"]; if c.count > 5 { hues = [c[0], c[1]]; hues.append(contentsOf: c[5...]) }
        let names: [String] = look.fire.isEmpty ? ["star5", "star4", "flake", "dot"] : Puppet.js.evaluateScript("AtomCore.FIRES")?.objectForKeyedSubscript(look.fire)?.objectForKeyedSubscript("s")?.objectForKeyedSubscript("k")?.toArray() as? [String] ?? []
        var jobs: [(String, String)] = [("shock", "#FFFFFF"), ("shock", hues[1]), ("glow", "#FFFFFF"), ("glow", hues[1]), ("streak", "#FFFFFF"), ("streak", "#FFE9A8"), ("dot", "#FFE9A8")]
        for n in Set(names + ["star4", "dot"]) { for h in hues { jobs.append((n, h)) } }
        func step(_ i: Int) { guard i < jobs.count else { return }; if let k = Puppet.kinds.firstIndex(of: jobs[i].0) { _ = Puppet.sprite(k, jobs[i].1, rim: false) }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { step(i + 1) } }
        if !still { DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { step(0) } }
    }
    private func perform(_ s: CGFloat, _ world: CGAffineTransform) {
        guard let ctx = Puppet.js.jsGlobalContextRef, let v = puppet.objectForKeyedSubscript("fx"), let raw = JSObjectGetTypedArrayBytesPtr(ctx, v.jsValueRef, nil) else { return }
        let f = raw.assumingMemoryBound(to: Float.self), w = bounds.width, k = w / 1000, at = CGPoint(x: w * 0.465, y: w * 0.59), side = w * 0.46
        // he flies in the middle of the screen, and the stage moves to its own place when the badge lands
        var pan = CGSize.zero
        if f[12] > 0.0005, let window { let c = convert(CGPoint(x: bounds.midX, y: bounds.midY), to: window); pan = CGSize(width: window.bounds.midX - c.x, height: window.bounds.height * 0.47 - c.y) }
        root.setAffineTransform(CGAffineTransform(translationX: CGFloat(f[0]) * k + pan.width * CGFloat(f[12]), y: CGFloat(f[1]) * k + pan.height * CGFloat(f[12])))
        rays.bounds = CGRect(x: 0, y: 0, width: w * 2.1, height: w * 2.1); rays.position = at; rays.opacity = f[2]; rays.setAffineTransform(CGAffineTransform(rotationAngle: CGFloat(f[3])))
        for b in [oldBadge, badge] { b.bounds = CGRect(x: 0, y: 0, width: side, height: side) }
        badge.position = at; badge.opacity = f[5]; badge.setAffineTransform(CGAffineTransform(scaleX: max(0.001, CGFloat(f[4])), y: max(0.001, CGFloat(f[4]))))
        oldBadge.position = CGPoint(x: at.x + CGFloat(f[9]) * k, y: at.y); oldBadge.opacity = f[8]; oldBadge.setAffineTransform(CGAffineTransform(scaleX: max(0.001, CGFloat(f[7])), y: max(0.001, CGFloat(f[7]))))
        shade.bounds = CGRect(x: 0, y: 0, width: side * 1.06, height: side); shade.position = CGPoint(x: at.x, y: at.y + side * 0.12); shade.opacity = max(f[5], f[8]); shade.setAffineTransform(CGAffineTransform(scaleX: max(0.001, CGFloat(max(f[4], f[5] > 0 ? 0 : f[7]))), y: max(0.001, CGFloat(max(f[4], f[5] > 0 ? 0 : f[7])))))
        shineBox.frame = badge.bounds; shineBox.mask?.frame = badge.bounds; shineBox.isHidden = f[6] < 0; shine.frame = CGRect(x: side * (CGFloat(max(0, f[6])) * 1.7 - 0.6), y: -side * 0.1, width: side * 0.5, height: side * 1.2)
        flash.frame = bounds.insetBy(dx: -1400, dy: -1400); flash.opacity = f[10] * 0.8
        #if DEBUG
        if !told { told = true; Trace.add("stage \(Int(bounds.width)) pan \(Int(pan.width)) \(Int(pan.height)) window \(Int(window?.bounds.width ?? 0)) \(Int(window?.bounds.height ?? 0))") }
        #endif
        let hues = fire.count < 6 ? ["#F9701E", "#FDB02B", "#FFEDB0"] : Array(fire[0..<3]) + fire[5...]
        func hue(_ c: Int) -> String? { let c = c % 32; return c == 20 ? "#FFFFFF" : c == 21 ? "#FFE9A8" : c == 22 ? "#FBBF24" : c < hues.count ? hues[c] : hues[1] }
        far.draw(f + Puppet.fxHead, world, rim: false, only: { $0 >= 32 }, color: hue); near.draw(f + Puppet.fxHead, world, rim: false, only: { $0 < 32 }, color: hue)
    }
    /// A tap jumps to the badge.
    func skip() { if !still { puppet.invokeMethod("skip", withArguments: []) } }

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
    var skips = 0               // a tap during a big win
    var beat = 0                // when this changes he does `again`
    var again = "nod"
    var stage: ((Int) -> Void)?
    @Environment(\.accessibilityReduceMotion) private var still
    final class Memory { var beat = 0, skips = 0 }
    func makeCoordinator() -> Memory { Memory() }
    func makeUIView(context: Context) -> AtomActor { let v = AtomActor(part, look: look, still: still, sky: sky); v.stage = stage; v.breathe(breathing); context.coordinator.beat = beat; return v }
    func updateUIView(_ v: AtomActor, context: Context) { v.stage = stage; if context.coordinator.skips != skips { context.coordinator.skips = skips; v.skip() }; v.wear(look); v.feel(part.mood); v.breathe(breathing); if context.coordinator.beat != beat { context.coordinator.beat = beat; v.act(again) } }
    func sizeThatFits(_ p: ProposedViewSize, uiView: AtomActor, context: Context) -> CGSize? { p.replacingUnspecifiedDimensions(by: CGSize(width: 120, height: 130)) }
}
