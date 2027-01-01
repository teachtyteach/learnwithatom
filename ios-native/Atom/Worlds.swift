import SwiftUI
import UIKit

// Every unit is a place built out of its own math. The shapes come from WorldArt in the problem makers' code,
// and the website draws the very same list, so the two never look different.

/// One world: a unit's name, and its colors from dark to bright.
struct World: Decodable, Equatable {
    var n: Double; var name: String; var long: String; var band: String; var sky: [String]; var hill: [String]
}

enum Hex {
    static func parts(_ s: String) -> [Double] {
        var t = s.replacingOccurrences(of: "#", with: ""); if t.count == 3 { t = t.map { "\($0)\($0)" }.joined() }
        var v: UInt64 = 0; Scanner(string: String(t.prefix(6))).scanHexInt64(&v)
        return [Double(v >> 16 & 255), Double(v >> 8 & 255), Double(v & 255)]
    }
    static func mix(_ a: String, _ b: String, _ k: Double) -> String {
        let x = parts(a), y = parts(b)
        return "#" + (0..<3).map { String(format: "%02x", Int((x[$0] + (y[$0] - x[$0]) * k).rounded())) }.joined()
    }
}

/// One shape, the way the problem makers describe it.
struct Mark: Decodable {
    var k: String; var s: String?; var p: [Double]; var c: String; var w: Double?; var o: Double?; var d: [Double]?
    var path: Path {
        var out = Path()
        if k == "c" || k == "o" { let r = p[2]; out.addEllipse(in: CGRect(x: p[0] - r, y: p[1] - r, width: r * 2, height: r * 2)); return out }
        var i = 0
        func next() -> CGPoint { guard i + 1 < p.count else { return .zero }; let q = CGPoint(x: p[i], y: p[i + 1]); i += 2; return q }
        for ch in s ?? "" {
            switch ch {
            case "M": out.move(to: next())
            case "L": out.addLine(to: next())
            case "Q": let a = next(), b = next(); out.addQuadCurve(to: b, control: a)
            case "C": let a = next(), b = next(), e = next(); out.addCurve(to: e, control1: a, control2: b)
            default: out.closeSubpath()
            }
        }
        return out
    }
    func style(_ z: Double = 1) -> StrokeStyle { StrokeStyle(lineWidth: (w ?? 1) * z, lineCap: .round, lineJoin: .round, dash: (d ?? []).map { CGFloat($0 * z) }) }
}

/// A finished picture: shapes and colors, ready to draw, and where Atom flies in it.
final class Sketch {
    struct Spot: Decodable { var x: Double; var y: Double; var size: Double; var rot: Double }
    private struct File: Decodable { var base: String; var list: [Mark]; var atom: Spot? }
    private enum Step { case fill(Path, Color), line(Path, Color, StrokeStyle), clip(Path), unclip }
    let base: Color, atom: Spot?
    private let steps: [Step]
    init?(_ text: String) {
        guard let f = try? JSONDecoder().decode(File.self, from: Data(text.utf8)) else { Trace.add("no picture: \(text.prefix(80))"); return nil }
        base = Color(hex: f.base); atom = f.atom
        steps = f.list.map { m in
            let color = Color(hex: m.c).opacity(m.o ?? 1)
            switch m.k {
            case "clip": return .clip(Path(CGRect(x: m.p[0], y: m.p[1], width: m.p[2], height: m.p[3])))
            case "end": return .unclip
            case "l", "o": return .line(m.path, color, m.style())
            default: return .fill(m.path, color)
            }
        }
    }
    func draw(_ c: GraphicsContext) {
        var layers = [c]
        for s in steps {
            let top = layers.count - 1
            switch s {
            case .fill(let p, let color): layers[top].fill(p, with: .color(color))
            case .line(let p, let color, let style): layers[top].stroke(p, with: .color(color), style: style)
            case .clip(let p): var q = layers[top]; q.clip(to: p); layers.append(q)
            case .unclip: if top > 0 { layers.removeLast() }
            }
        }
    }
}

@MainActor enum Worlds {
    private(set) static var all: [Double: World] = [:]
    /// The first world, for the moment before the problem makers are ready.
    static let first = World(n: 1, name: "Equations", long: "Solving equations", band: "#19a5cf", sky: ["#05233a", "#083655", "#0b5078", "#1077a2", "#19a5cf", "#66d2e8", "#cdf5f8"], hill: ["#0a4163", "#041527"])
    /// Reading's first place, before there is a book.
    static let page = World(n: -1, name: "Snow trail", long: "Snow trail", band: "#2f5f9c", sky: ["#0e1d38", "#15294d", "#1d3b69", "#2b558c", "#4a7fbd", "#9ac5ee", "#eef7ff"], hill: ["#14284a", "#0a1428"])
    /// Every book opens onto its own place. The same title gets the same one on the website (PageArt.pick).
    static func place(_ title: String?) -> World {
        guard let title, !title.isEmpty else { return all[-1] ?? page }
        var h: UInt32 = 7; for c in title.utf16 { h = h &* 31 &+ UInt32(c) }
        let n = all.keys.filter { $0 < 0 }.count; return n == 0 ? page : all[-1 - Double(h % UInt32(n))] ?? page
    }

    private static var icons: [String: [Mark]] = [:]
    private static var made: [String: Sketch] = [:]

    static func load() {
        guard all.isEmpty else { return }
        for w in Engine.math.get([World].self, "worlds") ?? [] { all[w.n] = w }
        icons = Engine.math.get([String: [Mark]].self, "icons") ?? [:]
    }
    static func icon(_ id: String) -> [Mark] { icons[id] ?? [] }

    /// Where things are on the screen, so the picture is built around them.
    struct Box: Encodable { var ph = false, flat = false; var w = 0.0, h = 0.0, top = 0.0, ground = 0.0, tx = 0.0, ty = 0.0, fx = 0.0, fy = 0.0, s = 0.0
        var whole: Box { var b = self; let all: [WritableKeyPath<Box, Double>] = [\.w, \.h, \.top, \.ground, \.tx, \.ty, \.fx, \.fy, \.s]; for k in all { b[keyPath: k] = b[keyPath: k].rounded() }; return b }
    }
    private static func text<T: Encodable>(_ v: T) -> String { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return (try? e.encode(v)).flatMap { String(data: $0, encoding: .utf8) } ?? "" }
    private static func keep(_ key: String, _ make: () -> String) -> Sketch? {
        if let d = made[key] { return d }
        guard let d = Sketch(make()) else { return nil }
        if made.count > 60 { made.removeAll() }; made[key] = d; return d
    }
    static func scene(_ n: Double, _ box: Box, _ p: Palette) -> Sketch? {
        struct Theme: Encodable { var bg: String; var accent: String; var ink: String; var dark: Bool; var photo: Bool }
        let b = text(box.whole), t = p.world != nil || p.raw.count < 3 ? "" : text(Theme(bg: p.raw[0], accent: p.raw[1], ink: p.raw[2], dark: p.dark, photo: p.picture))
        return keep("\(n)|\(b)|\(t)") { Engine.math.raw("scene", [n, b, t]) }
    }
    struct Row: Encodable { var n: Double; var y: Double; var h: Double; var open = true; var cur: Bool }
    static func map(_ w: Double, _ h: Double, _ rows: [Row]) -> Sketch? {
        let r = text(rows); return keep("map|\(w)|\(h)|\(r)") { Engine.math.raw("map", [w, h, r]) }
    }
}

struct WorldPicture: View {
    let d: Sketch
    var body: some View { Canvas { c, _ in d.draw(c) }.allowsHitTesting(false).accessibilityHidden(true) }
}

/// The little picture on a topic: 64 by 40, two colors.
struct TopicIcon: View {
    let id: String, a: Color, b: Color
    var width: CGFloat = 58
    var body: some View {
        let list = Worlds.icon(id), z = width / 64
        Canvas { c, _ in
            c.scaleBy(x: z, y: z)
            for m in list {
                let color = (m.c == "@a" ? a : b).opacity(m.o ?? 1)
                if m.k == "l" || m.k == "o" { c.stroke(m.path, with: .color(color), style: m.style()) } else { c.fill(m.path, with: .color(color)) }
            }
        }.frame(width: width, height: width * 0.625).accessibilityHidden(true)
    }
}

/// Atom in a picture, turned the way he is flying. x and y are where the middle of him goes.
struct SceneAtom: View {
    let look: Look, size: CGFloat, turn: Double
    var part = AtomActor.Part(enter: "arrive")
    var body: some View {
        LiveAtom(look: look, part: { var p = part; if p.grow == 0 { p.grow = 1.06 }; return p }()).frame(width: size, height: size * 0.95).rotationEffect(.degrees(turn))
            .accessibilityElement(children: .ignore).accessibilityLabel(L("Atom"))
    }
}

// MARK: - The typeface

/// Archivo: one file with every weight and width. Signs it does not have (√ π ≤) come from the system by themselves.
enum Archivo {
    private static let made = NSCache<NSString, UIFont>()
    private static let weightTag = 0x7767_6874, widthTag = 0x7764_7468
    /// Small text follows the text size set in Settings, within reason. Headlines are big already.
    private static func grown(_ s: CGFloat) -> CGFloat { s >= 26 ? s : (s * min(1.22, max(0.92, UIFontMetrics(forTextStyle: .body).scaledValue(for: 100) / 100)) * 2).rounded() / 2 }
    static func ui(_ size: CGFloat, _ weight: CGFloat = 500, _ width: CGFloat = 100) -> UIFont {
        let z = grown(size), key = "\(z)|\(weight)|\(width)" as NSString
        if let f = made.object(forKey: key) { return f }
        let twist: [Int: CGFloat] = [weightTag: weight, widthTag: width]
        let d = UIFontDescriptor(fontAttributes: [.name: "Archivo-SemiBold", UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): twist])
        let f = UIFont(descriptor: d, size: z); made.setObject(f, forKey: key); return f
    }
    static func weight(_ w: Font.Weight) -> CGFloat {
        switch w { case .ultraLight, .thin, .light: return 400; case .regular: return 550; case .medium: return 600; case .semibold: return 700; case .bold: return 800; default: return 900 }
    }
}
extension Font {
    /// The app's typeface: size, weight (100 to 900), width (62 to 125).
    static func a(_ size: CGFloat, _ weight: CGFloat = 550, _ width: CGFloat = 100) -> Font { Font(Archivo.ui(size, weight, width) as CTFont) }
    static func a(_ size: CGFloat, _ weight: Font.Weight) -> Font { a(size, Archivo.weight(weight)) }
    /// Headlines.
    static func big(_ size: CGFloat) -> Font { a(size, 900, 113) }
}

// MARK: - Pieces the world screens share

/// Colors that mean the same thing in every world.
enum Tone {
    static let coral = Color(hex: "#ff5a4e"), sky = Color(hex: "#6fe3ff"), gold = Color(hex: "#ffd34d"), cream = Color(hex: "#fff6d8"), violet = Color(hex: "#b9a1ff"), mint = Color(hex: "#7ff0b0"), pink = Color(hex: "#ff9ed2"), peach = Color(hex: "#ff8a6b"), ink = Color(hex: "#1c0d22")
}

struct Done: View {
    var size: CGFloat = 22
    var tick = Tone.gold, disk = Tone.ink
    var body: some View { ZStack { Circle().fill(disk); Image(systemName: "checkmark").font(.system(size: size * 0.5, weight: .black)).foregroundStyle(tick) }.frame(width: size, height: size).accessibilityLabel(L("Done")) }
}

/// The boss's mask.
struct MaskMark: View {
    var size: CGFloat = 34
    var hole = Tone.coral
    var body: some View {
        Canvas { c, _ in
            c.scaleBy(x: size / 34, y: size / 34)
            var p = Path(); p.move(to: CGPoint(x: 3, y: 4)); p.addLine(to: CGPoint(x: 8, y: 10)); p.addLine(to: CGPoint(x: 26, y: 10)); p.addLine(to: CGPoint(x: 31, y: 4)); p.addLine(to: CGPoint(x: 31, y: 18))
            p.addCurve(to: CGPoint(x: 17, y: 29), control1: CGPoint(x: 31, y: 24), control2: CGPoint(x: 25, y: 29)); p.addCurve(to: CGPoint(x: 3, y: 18), control1: CGPoint(x: 9, y: 29), control2: CGPoint(x: 3, y: 24)); p.closeSubpath()
            c.fill(p, with: .color(Tone.ink))
            var e = Path(); e.move(to: CGPoint(x: 9, y: 15)); e.addLine(to: CGPoint(x: 15, y: 18)); e.move(to: CGPoint(x: 25, y: 15)); e.addLine(to: CGPoint(x: 19, y: 18))
            c.stroke(e, with: .color(hole), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
        }.frame(width: size, height: size * 30 / 34).accessibilityHidden(true)
    }
}

/// The robot who runs the week.
struct BossFace: View {
    var body: some View {
        GeometryReader { g in
            let z = min(g.size.width, g.size.height) / 64, dark = Color(hex: "#1c0508"), pink = Color(hex: "#ff6fb0")
            Canvas { c, _ in
                c.scaleBy(x: z, y: z)
                var a = Path(); a.move(to: CGPoint(x: 32, y: 5)); a.addLine(to: CGPoint(x: 32, y: 14)); c.stroke(a, with: .color(dark), lineWidth: 3)
                func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ k: Color) { c.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous), with: .color(k)) }
                func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ k: Color) { c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(k)) }
                dot(32, 5, 4, pink); box(10, 13, 44, 38, 10, dark); box(16, 20, 32, 20, 6, .white); dot(25, 30, 5, dark); dot(39, 30, 5, dark); box(22, 44, 20, 3, 1.5, .white)
                var e = Path(); e.move(to: CGPoint(x: 10, y: 24)); e.addLine(to: CGPoint(x: 5, y: 30)); e.addLine(to: CGPoint(x: 10, y: 36)); e.move(to: CGPoint(x: 54, y: 24)); e.addLine(to: CGPoint(x: 59, y: 30)); e.addLine(to: CGPoint(x: 54, y: 36))
                c.stroke(e, with: .color(pink), lineWidth: 3)
            }
        }.aspectRatio(1, contentMode: .fit).accessibilityHidden(true)
    }
}

/// A small dark button with round ends.
struct Pill: ButtonStyle {
    var tall: CGFloat = 44
    var fill: Color?, ink: Color?
    @Environment(\.palette) private var palette
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.a(16, 800)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(ink ?? palette.ink).padding(.horizontal, 18).frame(minHeight: tall)
            .background(fill ?? palette.night, in: Capsule()).contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1).animation(configuration.isPressed ? nil : .easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

/// How far to the next rank or level.
struct Meter: View {
    var value: Double, tall: CGFloat = 7
    @Environment(\.palette) private var palette
    var body: some View {
        GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(palette.ink.opacity(0.24)); Capsule().fill(palette.accent).frame(width: max(tall, g.size.width * min(1, max(0, value)))) } }.frame(height: tall).accessibilityHidden(true)
    }
}

struct RedCount: View {
    let n: Int
    var body: some View { Text("\(n)").font(.a(13, 800)).foregroundStyle(Color(hex: "#1c0508")).padding(.horizontal, 6).frame(minWidth: 22, minHeight: 22).background(Tone.coral, in: Capsule()) }
}

/// Where a piece of the screen ended up, for the picture behind it.
struct Places: PreferenceKey {
    static let defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) { value.merge(nextValue()) { _, b in b } }
}
extension View { func placed(_ name: String) -> some View { anchorPreference(key: Places.self, value: .bounds) { [name: $0] } } }

/// The bursting sun behind a win.
struct Sunburst: View {
    var at = UnitPoint(x: 0.5, y: 0.4)
    @Environment(\.palette) private var palette
    var body: some View {
        Canvas { c, s in
            let m = CGPoint(x: s.width * at.x, y: s.height * at.y), far = max(s.width, s.height) * 1.2, r = min(s.width * 0.53, s.height * 0.27)
            var rays = Path()
            for k in 0..<24 { let a = CGFloat(k) * .pi / 12, b = a + .pi / 27; rays.move(to: m); rays.addLine(to: CGPoint(x: m.x + far * cos(a), y: m.y + far * sin(a))); rays.addLine(to: CGPoint(x: m.x + far * cos(b), y: m.y + far * sin(b))); rays.closeSubpath() }
            c.fill(rays, with: .color(Tone.gold.opacity(0.9)))
            let rings: [(CGFloat, Color)] = [(1, Color(hex: "#ff8a3d")), (0.8, Color(hex: "#e23a57")), (0.61, Color(hex: "#5b1258"))]
            for (k, color) in rings { let q = r * k; c.fill(Path(ellipseIn: CGRect(x: m.x - q, y: m.y - q, width: q * 2, height: q * 2)), with: .color(color)) }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
