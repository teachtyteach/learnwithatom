import SwiftUI

/// A graph the student answers by moving points. The engine (DG in the website's code) makes and grades it; this draws it.
struct DragInfo: Decodable, Equatable {
    struct P: Decodable, Equatable { var x: Double; var y: Double; var l: String }
    struct End: Decodable, Equatable { var h: Int; var x: Double; var y: Double }
    struct L: Decodable, Equatable { var m: Double?; var b: Double }
    var box: [Double]; var h: [P]; var old: [P]; var ans: [P]; var fixed: [P]; var dots: [P]; var at: [P]?
    var poly: Bool; var group: Bool; var pivot: Bool; var star: Int; var line: [End]; var lines: [L]; var mirror: L?; var good: Bool
    var start: [CGPoint] { (at ?? h).map { CGPoint(x: $0.x, y: $0.y) } }
}

struct DragGraph: View {
    let d: DragInfo; @Binding var spots: [CGPoint]; let done: Bool; var tick: () -> Void = {}
    @Environment(\.palette) private var palette
    @State private var hold: Int?
    @State private var off = CGSize.zero
    @State private var last = 0
    private let edge: CGFloat = 17
    private let purple = Color(hex: "#7a5cf0")

    private struct Grid { let k: CGFloat, w: CGFloat, e: CGFloat, b: [Double]
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: e + (x - b[0]) * k, y: w - e - (y - b[2]) * k) }
        func at(_ p: CGPoint) -> CGPoint { at(p.x, p.y) } }
    private func grid(_ w: CGFloat) -> Grid { Grid(k: (w - 2 * edge) / (d.box[1] - d.box[0]), w: w, e: edge, b: d.box) }

    var body: some View {
        GeometryReader { (g: GeometryProxy) in
            paper(min(g.size.width, g.size.height)).frame(width: g.size.width, height: g.size.height)
        }
        .accessibilityElement(children: .contain).overlay { if !done { handles } }
    }
    private func paper(_ w: CGFloat) -> some View {
        let box = RoundedRectangle(cornerRadius: 16, style: .continuous), mask: GestureMask = done ? .none : .all
        return Canvas { (c: inout GraphicsContext, _: CGSize) in draw(c, grid(w)) }
            .frame(width: w, height: w).background(palette.ink.opacity(0.03), in: box)
            .contentShape(Rectangle()).gesture(drag(w), including: mask)
    }

    /// VoiceOver: every point can be nudged with swipes.
    private var handles: some View {
        HStack { ForEach(d.h.indices, id: \.self) { i in handle(i) } }.allowsHitTesting(false)
    }
    private func handle(_ i: Int) -> some View {
        let name: String = i == d.star ? "Star" : d.h[i].l.isEmpty ? "Point \(i + 1)" : d.h[i].l
        let p: CGPoint = spots.indices.contains(i) ? spots[i] : .zero
        return Color.clear.frame(width: 44, height: 44).accessibilityElement().accessibilityLabel(name).accessibilityValue("\(Int(p.x)), \(Int(p.y))")
            .accessibilityAction(named: "Right") { move(i, p.x + 1, p.y) }.accessibilityAction(named: "Left") { move(i, p.x - 1, p.y) }
            .accessibilityAction(named: "Up") { move(i, p.x, p.y + 1) }.accessibilityAction(named: "Down") { move(i, p.x, p.y - 1) }
    }

    private func drag(_ w: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { v in
                let g = grid(w); guard spots.count == d.h.count else { return }
                if hold == nil {
                    let q = v.startLocation, dist = spots.map { p in hypot(g.at(p).x - q.x, g.at(p).y - q.y) }
                    guard var i = dist.indices.min(by: { dist[$0] == dist[$1] ? $0 == last : dist[$0] < dist[$1] }) else { return }
                    // when points sit on top of each other, take one that has not been moved yet
                    if !d.group, let f = spots.indices.first(where: { spots[$0] == spots[i] && spots[$0] == CGPoint(x: d.h[$0].x, y: d.h[$0].y) }) { i = f }
                    if dist[i] > 38, !d.group { if spots.count > 1 { return }; off = .zero } else { let p = g.at(spots[i]); off = CGSize(width: p.x - q.x, height: p.y - q.y) }
                    hold = i; last = i; tick()
                }
                guard let i = hold else { return }
                let x = (v.location.x + off.width - edge) / g.k + d.box[0], y = (w - edge - (v.location.y + off.height)) / g.k + d.box[2]
                move(i, x.rounded(), y.rounded())
            }
            .onEnded { _ in hold = nil }
    }
    private func move(_ i: Int, _ x: Double, _ y: Double) {
        guard spots.indices.contains(i) else { return }
        let nx = min(max(x, d.box[0]), d.box[1]), ny = min(max(y, d.box[2]), d.box[3])
        if d.group {
            var dx = nx - spots[i].x, dy = ny - spots[i].y
            for p in spots { dx = min(max(dx, d.box[0] - p.x), d.box[1] - p.x); dy = min(max(dy, d.box[2] - p.y), d.box[3] - p.y) }
            if dx != 0 || dy != 0 { spots = spots.map { CGPoint(x: $0.x + dx, y: $0.y + dy) }; tick() }
        } else if spots[i] != CGPoint(x: nx, y: ny) { spots[i] = CGPoint(x: nx, y: ny); tick() }
    }

    // MARK: Drawing

    private func num(_ v: Double) -> String { v < 0 ? "−\(Int(-v))" : "\(Int(v))" }
    private func draw(_ c: GraphicsContext, _ g: Grid) {
        let b = d.box, mine = done ? (d.good ? palette.good : palette.accent) : palette.accent, fade = done && !d.good ? 0.35 : 1.0
        func seg(_ p: CGPoint, _ q: CGPoint, _ col: Color, _ w: CGFloat, dash: [CGFloat] = [], _ o: Double = 1) { var a = Path(); a.move(to: p); a.addLine(to: q); c.stroke(a, with: .color(col.opacity(o)), style: StrokeStyle(lineWidth: w, lineCap: .round, dash: dash)) }
        for i in stride(from: b[0], through: b[1], by: 1) { seg(g.at(i, b[2]), g.at(i, b[3]), i == 0 ? palette.ink.opacity(0.75) : palette.line, i == 0 ? 1.7 : 0.8) }
        for i in stride(from: b[2], through: b[3], by: 1) { seg(g.at(b[0], i), g.at(b[1], i), i == 0 ? palette.ink.opacity(0.75) : palette.line, i == 0 ? 1.7 : 0.8) }
        func say(_ t: String, _ p: CGPoint, _ size: CGFloat, _ col: Color, _ weight: Font.Weight = .semibold, _ a: UnitPoint = .center) { c.draw(Text(t).font(.system(size: size, weight: weight)).foregroundColor(col), at: p, anchor: a) }
        for i in stride(from: b[0], through: b[1], by: 2) where i != 0 { let p = g.at(i, 0); say(num(i), CGPoint(x: p.x, y: p.y + 9), 11, palette.muted) }
        for i in stride(from: b[2], through: b[3], by: 2) where i != 0 { let p = g.at(0, i); say(num(i), CGPoint(x: p.x - 5, y: p.y), 11, palette.muted, .semibold, .trailing) }
        /* a full line, cut off at the edge of the grid */
        func line(_ m: Double, _ k: Double, _ col: Color, _ w: CGFloat, dash: [CGFloat] = [], _ o: Double = 1) {
            c.drawLayer { l in l.clip(to: Path(CGRect(origin: g.at(b[0], b[3]), size: CGSize(width: (b[1] - b[0]) * g.k, height: (b[3] - b[2]) * g.k)))); var a = Path(); a.move(to: g.at(b[0] - 1, m * (b[0] - 1) + k)); a.addLine(to: g.at(b[1] + 1, m * (b[1] + 1) + k)); l.stroke(a, with: .color(col.opacity(o)), style: StrokeStyle(lineWidth: w, lineCap: .round, dash: dash)) }
        }
        func through(_ p: CGPoint, _ q: CGPoint, _ col: Color, _ o: Double = 1) { if p.x == q.x { if p.y != q.y { seg(g.at(p.x, b[2]), g.at(p.x, b[3]), col, 3, dash: [], o) } } else { let m = (q.y - p.y) / (q.x - p.x); line(m, p.y - m * p.x, col, 3, dash: [], o) } }
        func shape(_ L: [CGPoint], _ col: Color, dash: [CGFloat] = [], fill: Double = 0.16, _ o: Double = 1) { guard L.count > 2 else { return }; var a = Path(); a.addLines(L.map { g.at($0) }); a.closeSubpath(); c.fill(a, with: .color(col.opacity(fill * o))); c.stroke(a, with: .color(col.opacity(o)), style: StrokeStyle(lineWidth: 2.4, lineJoin: .round, dash: dash)) }
        func dot(_ p: CGPoint, _ r: CGFloat, _ col: Color) { c.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(col)) }
        func star(_ p: CGPoint, _ r: CGFloat) -> Path { var a = Path(); for i in 0..<10 { let q: CGFloat = i % 2 == 0 ? r : r * 0.45; let t: CGFloat = -CGFloat.pi / 2 + CGFloat(i) * CGFloat.pi / 5; let z = CGPoint(x: p.x + CoreGraphics.cos(t) * q, y: p.y + CoreGraphics.sin(t) * q); if i == 0 { a.move(to: z) } else { a.addLine(to: z) } }; a.closeSubpath(); return a }
        let pt = { (p: DragInfo.P) in CGPoint(x: p.x, y: p.y) }
        if let m = d.mirror { if let s = m.m { line(s, m.b, purple, 3, dash: [8, 7]) } else { seg(g.at(0, b[2]), g.at(0, b[3]), purple, 3, dash: [8, 7]) } }
        if d.pivot { dot(g.at(0, 0), 5, purple) }
        for l in d.lines { line(l.m ?? 0, l.b, palette.flame, 3) }
        for p in d.dots { dot(g.at(pt(p)), 5, palette.flame) }
        if !d.old.isEmpty {
            let L = d.old.map(pt), mid = CGPoint(x: L.map(\.x).reduce(0, +) / 3, y: L.map(\.y).reduce(0, +) / 3); shape(L, palette.ink, dash: [5, 5], fill: 0.08, 0.75)
            for (i, p) in L.enumerated() where !(spots.indices.contains(i) && spots[i] == p) { let v = CGVector(dx: p.x - mid.x, dy: p.y - mid.y), n = max(0.01, hypot(v.dx, v.dy)), z = g.at(p); say(["A", "B", "C"][i % 3], CGPoint(x: z.x + v.dx / n * 14, y: z.y - v.dy / n * 14), 15, palette.ink, .bold) }
        }
        func end(_ e: DragInfo.End, _ L: [CGPoint]) -> CGPoint? { e.h < 0 ? CGPoint(x: e.x, y: e.y) : L.indices.contains(e.h) ? L[e.h] : nil }
        if done, !d.good {
            let A = d.ans.map(pt); if d.poly { shape(A, palette.good) }
            if d.line.count == 2, let p = end(d.line[0], A), let q = end(d.line[1], A) { through(p, q, palette.good) }
            for (i, p) in A.enumerated() { if i == d.star { c.fill(star(g.at(p), 13), with: .color(palette.good)) } else { dot(g.at(p), 6, palette.good) } }
        }
        if d.poly { shape(spots, mine, dash: [], fill: 0.16, fade) }
        if d.line.count == 2, let p = end(d.line[0], spots), let q = end(d.line[1], spots) { through(p, q, mine, fade) }
        for f in d.fixed { let z = g.at(pt(f)); dot(z, 6, palette.ink); if !f.l.isEmpty { say(f.l, CGPoint(x: z.x - 12, y: z.y - 12), 15, palette.ink, .bold) } }
        if !(done && !d.good && d.poly) {
            for (i, p) in spots.enumerated() {
                let z = g.at(p), up = hold != nil && (d.group || hold == i)
                if up { dot(z, 24, palette.accent.opacity(0.2)) }
                if i == d.star { c.fill(star(z, 14), with: .color(Color(hex: "#f2b01e").opacity(fade))); c.stroke(star(z, 14), with: .color(palette.ink.opacity(fade)), lineWidth: 1.5) }
                else { dot(z, 11.5, palette.surface.opacity(fade)); dot(z, 9, mine.opacity(fade)) }
                if d.h.indices.contains(i), !d.h[i].l.isEmpty { say(d.h[i].l, CGPoint(x: z.x, y: z.y + (z.y < 30 ? 21 : -20)), 15, mine, .heavy) }
            }
        }
        if let i = hold, !done, spots.indices.contains(i) {
            let z = g.at(spots[i]), x = min(max(z.x, 42), g.w - 42), y = z.y < 74 ? z.y + 52 : z.y - 52, r = CGRect(x: x - 37, y: y - 15, width: 74, height: 30)
            c.fill(Path(roundedRect: r, cornerRadius: 10), with: .color(palette.ink)); say("(\(num(spots[i].x)), \(num(spots[i].y)))", CGPoint(x: x, y: y), 15, palette.surface, .bold)
        }
    }
}
