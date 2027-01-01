import SwiftUI

// A lesson that moves. The steps and their pictures come from the website's own code (MV), and this file plays them.

struct Moving: Decodable {
    struct Step: Decodable { var say: String; var es: String; var fr: [[Piece]] }
    var h: Double; var steps: [Step]
}
/// One thing in a picture: words, a line, a dot, a box, a shape, a grid or a number line.
struct Piece: Decodable {
    var id: String; var k: String; var p: [Double]; var o: Double; var c: String; var w: Double
    var t: String?; var f: String?; var d: Bool?; var h: Bool?; var b: Double?; var arc: [Double]?
}

/// The picture part way between two frames. Moving comes first, then new things fade in. Old things fade out at the start.
enum Between {
    static func ease(_ t: Double) -> Double { if t <= 0 { return 0 }; if t >= 1 { return 1 }; if t < 0.5 { return 4 * t * t * t }; let u = -2 * t + 2; return 1 - u * u * u / 2 }
    static func span(_ t: Double, _ a: Double, _ b: Double) -> Double { t <= a ? 0 : t >= b ? 1 : (t - a) / (b - a) }
    private static func turn(_ v: [Double], _ x: Double, _ y: Double, _ angle: Double) -> [Double] {
        let c = cos(angle), s = sin(angle); var out: [Double] = []; var i = 0
        while i + 1 < v.count { let dx = v[i] - x, dy = v[i + 1] - y; out.append(x + dx * c - dy * s); out.append(y + dx * s + dy * c); i += 2 }
        return out
    }
    static func frame(_ was: [Piece]?, _ now: [Piece], _ T: Double) -> [Piece] {
        guard T < 1, let was else { return now }
        var old: [String: Piece] = [:]; for a in was { old[a.id] = a }
        var gone = Set(was.map(\.id)), out: [Piece] = []
        for b in now {
            let late = b.b ?? 0, before = old[b.id]
            if before != nil { gone.remove(b.id) }
            guard let a = before, a.k == b.k else { var n = b; n.o = b.o * ease(span(T, 0.3 + late * 0.6, 1)); out.append(n); continue }
            let q = ease(span(T, late * 0.5, 0.82)); var p = b.p
            if let arc = b.arc, arc.count == 3 {
                let angle = -arc[2] * q * Double.pi / 180
                if b.k == "t" || b.k == "c" { p = turn(Array(a.p.prefix(2)), arc[0], arc[1], angle) + [b.p.count > 2 ? b.p[2] : 0] } else { p = turn(a.p, arc[0], arc[1], angle) }
            } else if a.p.count == b.p.count { p = zip(a.p, b.p).map { x, y in x + (y - x) * q } } else if q < 0.5 { p = a.p }
            if a.t != b.t {
                var x = a, y = b
                if a.p.count == p.count { x.p = p }
                x.o = a.o * (1 - ease(span(T, 0, 0.45))); y.id = b.id + "~"; y.p = p; y.o = b.o * ease(span(T, 0.35, 0.9)); out.append(x); out.append(y); continue
            }
            var n = b; n.p = p; n.o = a.o + (b.o - a.o) * q; if q < 0.5 { n.c = a.c; n.f = a.f }; out.append(n)
        }
        let fade = 1 - ease(span(T, 0, 0.4))
        let leaving: [Piece] = was.filter { gone.contains($0.id) }.map { var n = $0; n.o *= fade; return n }
        return leaving.reversed() + out
    }
}

/// Keeps the time: which step, which frame, and whether it goes on by itself.
@MainActor final class Player: ObservableObject {
    @Published private(set) var i = 0
    @Published private(set) var on = true
    @Published private(set) var now: [Piece] = []
    @Published private(set) var resting = true
    private(set) var was: [Piece]?, began = Date.distantPast
    private var scene: Moving?, run: Task<Void, Never>?, busy = false, calm = false
    static let length = 0.82
    var last: Bool { i >= (scene?.steps.count ?? 1) - 1 }
    var ended: Bool { last && !on }

    func load(_ m: Moving, calm: Bool) { scene = m; self.calm = calm; on = !calm; enter(0) }
    func stop() { run?.cancel(); run = nil }
    func next() { on = false; if !last { enter(i + 1) } }
    func back() { on = false; enter(max(0, i - 1)) }
    func toggle() {
        if ended { on = true; enter(0); return }
        on.toggle(); if on, !busy { if last { enter(0) } else { enter(i + 1) } }
    }
    private func enter(_ n: Int) { guard let s = scene, s.steps.indices.contains(n) else { return }; run?.cancel(); i = n; run = Task { [weak self] in await self?.play(s, n) } }
    private func play(_ s: Moving, _ n: Int) async {
        busy = true; var before: [Piece]? = n > 0 ? s.steps[n - 1].fr.last : nil
        for (k, f) in s.steps[n].fr.enumerated() {
            if Task.isCancelled { return }
            was = before; now = f
            if calm || before == nil { resting = true; if k < s.steps[n].fr.count - 1 { try? await Task.sleep(for: .seconds(0.5)) }
            } else {
                began = Date(); resting = false; try? await Task.sleep(for: .seconds(Self.length)); if Task.isCancelled { return }
                resting = true; if k < s.steps[n].fr.count - 1 { try? await Task.sleep(for: .seconds(0.11)) }
            }
            before = f
        }
        if Task.isCancelled { return }
        if n == s.steps.count - 1 { busy = false; on = false; return }
        if on { let words = Double(s.steps[n].say.split(separator: " ").count); try? await Task.sleep(for: .seconds(max(1.6, 0.3 * words + 0.6))) }
        if Task.isCancelled { return }
        busy = false; if on { enter(n + 1) }
    }
}

/// Draws one frame. Everything is measured on a page 340 wide.
struct MovingPicture: View {
    let list: [Piece], h: Double
    @Environment(\.palette) private var palette
    private func color(_ c: String) -> Color {
        switch c {
        case "mut": return palette.muted
        case "a": return Color(hex: palette.dark ? "#ffd34d" : "#b57600")
        case "b": return Color(hex: palette.dark ? "#6fe3ff" : "#1f6fe0")
        case "r": return Color(hex: palette.dark ? "#ff8a75" : "#d0412f")
        case "g": return Color(hex: palette.dark ? "#7ff0b0" : "#16804a")
        case "v": return Color(hex: palette.dark ? "#c9a5ff" : "#7c4fe0")
        case "bg": return palette.surface
        default: return palette.ink
        }
    }
    var body: some View {
        Canvas { c, s in
            let k = min(s.width / 340, s.height / h); var g = c
            g.translateBy(x: (s.width - 340 * k) / 2, y: (s.height - h * k) / 2); g.scaleBy(x: k, y: k)
            for x in list where x.o > 0.01 { var one = g; one.opacity = x.o; draw(x, one) }
        }.accessibilityHidden(true)
    }
    private func line(_ p: [Double]) -> Path {
        var out = Path(); var i = 0
        while i + 1 < p.count { let q = CGPoint(x: p[i], y: p[i + 1]); if i == 0 { out.move(to: q) } else { out.addLine(to: q) }; i += 2 }
        return out
    }
    private func draw(_ x: Piece, _ g: GraphicsContext) {
        let p = x.p, ink = color(x.c)
        switch x.k {
        case "t" where p.count > 2:
            g.draw(Text(verbatim: x.t ?? "").font(.a(p[2], 800)).foregroundColor(ink), at: CGPoint(x: p[0], y: p[1]), anchor: .center)
        case "c" where p.count > 2:
            g.fill(Path(ellipseIn: CGRect(x: p[0] - p[2], y: p[1] - p[2], width: p[2] * 2, height: p[2] * 2)), with: .color(color(x.f ?? x.c)))
        case "r" where p.count > 3:
            let box = Path(roundedRect: CGRect(x: p[0], y: p[1], width: max(0, p[2]), height: max(0, p[3])), cornerRadius: CGFloat(p.count > 4 ? p[4] : 0))
            if let f = x.f { g.fill(box, with: .color(color(f))) }
            if x.w > 0 { g.stroke(box, with: .color(ink), lineWidth: x.w) }
        case "f":
            var s = line(p); s.closeSubpath(); g.fill(s, with: .color(ink)); if x.w > 0 { g.stroke(s, with: .color(palette.surface), lineWidth: x.w) }
        case "l":
            g.stroke(line(p), with: .color(ink), style: StrokeStyle(lineWidth: x.w, lineCap: .round, lineJoin: .round, dash: x.d == true ? [6, 7] : []))
            if x.h == true { arrow(p, x.w, ink, g) }
        case "g" where p.count > 7: grid(p, g)
        case "n" where p.count > 5: numbers(p, g)
        default: break
        }
    }
    private func arrow(_ p: [Double], _ w: Double, _ ink: Color, _ g: GraphicsContext) {
        let n = p.count; guard n >= 4 else { return }
        var i = n - 4; while i > 0, hypot(p[n - 2] - p[i], p[n - 1] - p[i + 1]) < 6 { i -= 2 }
        let a = atan2(p[n - 1] - p[i + 1], p[n - 2] - p[i]), z = 6 + w * 1.5, x = p[n - 2], y = p[n - 1]
        var s = Path(); s.move(to: CGPoint(x: x + 3 * cos(a), y: y + 3 * sin(a)))
        for t in [2.5, -2.5] { s.addLine(to: CGPoint(x: x + z * cos(a + t), y: y + z * sin(a + t))) }
        s.closeSubpath(); g.fill(s, with: .color(ink))
    }
    private func grid(_ p: [Double], _ g: GraphicsContext) {
        let x = p[0], y = p[1], w = p[2], t = p[3], across = max(1, Int(p[4])), down = max(1, Int(p[5]))
        var s = Path()
        for i in 0...across { let q = x + w * Double(i) / Double(across); s.move(to: CGPoint(x: q, y: y)); s.addLine(to: CGPoint(x: q, y: y + t)) }
        for i in 0...down { let q = y + t * Double(i) / Double(down); s.move(to: CGPoint(x: x, y: q)); s.addLine(to: CGPoint(x: x + w, y: q)) }
        g.stroke(s, with: .color(palette.muted.opacity(p[6] < 0 ? 0.6 : 0.32)), lineWidth: 1)
        guard p[6] >= 0, p[7] >= 0 else { return }
        var a = Path(); let ox = x + w * p[6] / Double(across), oy = y + t * p[7] / Double(down)
        a.move(to: CGPoint(x: ox, y: y)); a.addLine(to: CGPoint(x: ox, y: y + t)); a.move(to: CGPoint(x: x, y: oy)); a.addLine(to: CGPoint(x: x + w, y: oy))
        g.stroke(a, with: .color(palette.ink), lineWidth: 2)
    }
    private func numbers(_ p: [Double], _ g: GraphicsContext) {
        let x0 = p[0], x1 = p[1], y = p[2], lo = Int(p[3]), hi = Int(p[4]), every = max(1, Int(p[5])); guard hi > lo else { return }
        var s = Path(); s.move(to: CGPoint(x: x0 - 10, y: y)); s.addLine(to: CGPoint(x: x1 + 10, y: y))
        for v in lo...hi {
            let x = x0 + Double(v - lo) * (x1 - x0) / Double(hi - lo); s.move(to: CGPoint(x: x, y: y - 6)); s.addLine(to: CGPoint(x: x, y: y + 6))
            if (v - lo) % every == 0 { g.draw(Text(verbatim: v < 0 ? "−\(-v)" : "\(v)").font(.a(14.5, 800)).foregroundColor(palette.muted), at: CGPoint(x: x, y: y + 20), anchor: .center) }
        }
        g.stroke(s, with: .color(palette.ink), lineWidth: 2)
    }
}

/// The picture, the words under it and a dot for every step.
struct MovingStage: View {
    let m: Moving
    @ObservedObject var player: Player
    var tall: CGFloat = 330
    @Environment(\.palette) private var palette
    var body: some View {
        let step = m.steps.indices.contains(player.i) ? m.steps[player.i] : m.steps[0]
        Card(padding: 14) {
            VStack(spacing: 8) {
                TimelineView(.animation(paused: player.resting)) { t in
                    MovingPicture(list: player.resting ? player.now : Between.frame(player.was, player.now, min(1, max(0, t.date.timeIntervalSince(player.began) / Player.length))), h: m.h)
                }.aspectRatio(340 / m.h, contentMode: .fit).frame(maxWidth: .infinity, maxHeight: tall)
                VStack(spacing: 3) {
                    RichView(step.say, size: 18, weight: .bold, center: true)
                    if !step.es.isEmpty { RichView(step.es, size: 15.5, serif: false, center: true).foregroundStyle(palette.muted) }
                }.frame(maxWidth: .infinity, minHeight: 54)
                HStack(spacing: 6) { ForEach(m.steps.indices, id: \.self) { k in Capsule().fill(k <= player.i ? palette.accent : palette.ink.opacity(0.18)).frame(width: k == player.i ? 22 : 12, height: 5) } }.animation(.snappy, value: player.i).accessibilityHidden(true)
            }
        }.accessibilityElement(children: .combine)
    }
}
