import SwiftUI

// The problem makers describe questions in a small set of tags. This file turns those into native text, tables and drawings.

indirect enum Node {
    case text(String)
    case tag(String, [String: String], [Node])

    var plain: String {
        switch self {
        case .text(let s): return s
        case .tag(let name, _, let kids): return name == "svg" ? "" : kids.map(\.plain).joined()
        }
    }
    var cls: String { if case .tag(_, let a, _) = self { return a["class"] ?? "" }; return "" }
    var kids: [Node] { if case .tag(_, _, let k) = self { return k }; return [] }
    var name: String { if case .tag(let n, _, _) = self { return n }; return "" }
    func attr(_ key: String) -> String? { if case .tag(_, let a, _) = self { return a[key] }; return nil }
}

enum Markup {
    private static let empty: Set<String> = ["br", "line", "circle", "rect", "path", "polygon", "polyline", "img", "hr"]
    private static let codes = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&nbsp;": "\u{a0}", "&quot;": "\"", "&#39;": "'", "&times;": "×", "&divide;": "÷", "&minus;": "−"]
    private static func clean(_ s: String) -> String { var s = s; if s.contains("&") { for (k, v) in codes { s = s.replacingOccurrences(of: k, with: v) } }; return s }

    static func parse(_ html: String) -> [Node] {
        let c = Array(html.unicodeScalars); var i = 0
        func list(until end: String?) -> [Node] {
            var out: [Node] = [], text = String.UnicodeScalarView()
            func flush() { if !text.isEmpty { out.append(.text(clean(String(text)))); text = .init() } }
            while i < c.count {
                guard c[i] == "<", i + 1 < c.count, c[i + 1] == "/" || c[i + 1].properties.isAlphabetic else { text.append(c[i]); i += 1; continue }
                flush()
                var j = i + 1, quote: Unicode.Scalar?
                while j < c.count { if let q = quote { if c[j] == q { quote = nil } } else if c[j] == "\"" || c[j] == "'" { quote = c[j] } else if c[j] == ">" { break }; j += 1 }
                var body = String(String.UnicodeScalarView(c[(i + 1)..<min(j, c.count)])); i = j + 1
                if body.hasPrefix("/") { let name = body.dropFirst().trimmingCharacters(in: .whitespaces); if name == end { return out }; continue }
                let closed = body.hasSuffix("/"); if closed { body.removeLast() }
                let name = String(body.prefix { !$0.isWhitespace })
                let a = attributes(String(body.dropFirst(name.count)))
                if closed || empty.contains(name) { out.append(.tag(name, a, [])) } else { out.append(.tag(name, a, list(until: name))) }
            }
            flush(); return out
        }
        return list(until: nil)
    }

    @MainActor private static var seen: [String: [Node]] = [:]
    /// A question is drawn again on every key a student types. It only gets taken apart once.
    @MainActor static func nodes(_ html: String) -> [Node] {
        if let done = seen[html] { return done }
        let made = parse(html); if seen.count > 400 { seen.removeAll() }
        seen[html] = made; return made
    }

    private static func attributes(_ s: String) -> [String: String] {
        var out: [String: String] = [:]; let c = Array(s); var i = 0
        while i < c.count {
            while i < c.count, c[i].isWhitespace { i += 1 }
            var key = ""; while i < c.count, c[i] != "=", !c[i].isWhitespace { key.append(c[i]); i += 1 }
            guard i < c.count, c[i] == "=" else { if !key.isEmpty { out[key] = "" }; if key.isEmpty { i += 1 }; continue }
            i += 1; var value = ""
            if i < c.count, c[i] == "\"" || c[i] == "'" { let q = c[i]; i += 1; while i < c.count, c[i] != q { value.append(c[i]); i += 1 }; i += 1 } else { while i < c.count, !c[i].isWhitespace { value.append(c[i]); i += 1 } }
            out[key] = clean(value)
        }
        return out
    }

    private static let blocks: Set<String> = ["div", "table", "svg", "ol", "ul", "p", "li"]
    static func isBlock(_ n: Node) -> Bool { blocks.contains(n.name) }
}

/// Wraps pieces onto new lines, keeping fractions centered on the text around them.
struct Flow: Layout {
    var gap: CGFloat = 6, line: CGFloat = 6, center = false
    private func rows(_ width: CGFloat, _ views: Subviews) -> [(range: Range<Int>, w: CGFloat, h: CGFloat, sizes: [CGSize])] {
        var out: [(Range<Int>, CGFloat, CGFloat, [CGSize])] = [], start = 0, w: CGFloat = 0, h: CGFloat = 0, sizes: [CGSize] = []
        for (k, v) in views.enumerated() {
            var s = v.sizeThatFits(.unspecified); if s.width > width { s = v.sizeThatFits(.init(width: width, height: nil)) }
            if !sizes.isEmpty, w + gap + s.width > width { out.append((start..<k, w, h, sizes)); start = k; w = 0; h = 0; sizes = [] }
            w += (sizes.isEmpty ? 0 : gap) + s.width; h = max(h, s.height); sizes.append(s)
        }
        if !sizes.isEmpty { out.append((start..<views.count, w, h, sizes)) }
        return out.map { (range: $0.0, w: $0.1, h: $0.2, sizes: $0.3) }
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let r = rows(proposal.width ?? .infinity, subviews)
        return CGSize(width: r.map(\.w).max() ?? 0, height: r.map(\.h).reduce(0, +) + line * CGFloat(max(0, r.count - 1)))
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = b.minY
        for r in rows(b.width, subviews) {
            var x = b.minX + (center ? (b.width - r.w) / 2 : 0)
            for (k, s) in zip(r.range, r.sizes) { subviews[k].place(at: CGPoint(x: x, y: y + (r.h - s.height) / 2), proposal: ProposedViewSize(s)); x += s.width + gap }
            y += r.h + line
        }
    }
}

/// One sentence or formula: words, superscripts and fractions.
struct InlineMath: View {
    let nodes: [Node]
    var size: CGFloat = 19
    var weight: Font.Weight = .regular
    var serif = true
    var center = false
    var words = false
    @Environment(\.palette) private var palette

    private enum Bit { case word(AttributedString), frac([Node], [Node]) }
    private struct Chunk: Identifiable { let id: Int; var bits: [Bit] }

    private func font(_ s: CGFloat, _ w: Font.Weight) -> Font { .system(size: s, weight: w, design: serif ? .serif : .default) }
    private var hasFraction: Bool { func look(_ n: Node) -> Bool { n.cls.split(separator: " ").contains("fr") || n.kids.contains(where: look) }; return nodes.contains(where: look) }

    private func styled(_ text: String, bold: Bool, sup: Bool, italic: Bool) -> AttributedString {
        var a = AttributedString(text)
        var f = font(sup ? size * 0.66 : size, bold ? .bold : weight); if italic { f = f.italic() }
        a.font = f; if sup { a.baselineOffset = size * 0.38 }
        return a
    }
    /// Keeps short equations like 3 = −2 on one line.
    private static func together(_ s: String) -> String {
        guard s.contains(" = ") || s.contains(" + ") || s.contains(" − ") else { return s }
        var t = s; for op in ["=", "+", "−", "×", "÷", "<", ">", "≤", "≥"] { t = t.replacingOccurrences(of: " \(op) ", with: "\u{a0}\(op)\u{a0}") }
        return t
    }
    private func whole(_ list: [Node], bold: Bool = false, sup: Bool = false, italic: Bool = false) -> AttributedString {
        list.reduce(into: AttributedString()) { out, n in
            switch n {
            case .text(let s): out += styled(Self.together(s), bold: bold, sup: sup, italic: italic)
            case .tag("br", _, _): out += AttributedString("\n")
            case .tag(let name, _, let kids): out += whole(kids, bold: bold || name == "b" || name == "strong", sup: sup || name == "sup", italic: italic || name == "i" || name == "em")
            }
        }
    }
    private func chunks() -> [Chunk] {
        var out: [Chunk] = [], cur: [Bit] = []
        func push() { if !cur.isEmpty { out.append(Chunk(id: out.count, bits: cur)); cur = [] } }
        func walk(_ list: [Node], _ bold: Bool, _ sup: Bool) {
            for n in list {
                switch n {
                case .text(let s):
                    let pieces = s.split(separator: " ", omittingEmptySubsequences: false)
                    for (k, p) in pieces.enumerated() { if k > 0 { push() }; if !p.isEmpty { cur.append(.word(styled(String(p), bold: bold, sup: sup, italic: false))) } }
                case .tag(let name, _, let kids):
                    if n.cls.split(separator: " ").contains("fr"), kids.count >= 2 { cur.append(.frac(kids[0].kids, kids[1].kids)) } else if name == "br" { push() } else { walk(kids, bold || name == "b", sup || name == "sup") }
                }
            }
        }
        walk(nodes, false, false); push(); return out
    }

    var body: some View {
        if hasFraction {
            Flow(gap: size * 0.26, line: 6, center: center) {
                ForEach(chunks()) { chunk in
                    HStack(spacing: 1) {
                        ForEach(Array(chunk.bits.enumerated()), id: \.offset) { _, bit in
                            switch bit {
                            case .word(let a): Text(a).fixedSize()
                            case .frac(let top, let bottom):
                                VStack(spacing: 2) {
                                    InlineMath(nodes: top, size: size * 0.8, weight: weight, serif: serif)
                                    Rectangle().frame(height: 1.6)
                                    InlineMath(nodes: bottom, size: size * 0.8, weight: weight, serif: serif)
                                }.fixedSize().padding(.horizontal, 2)
                            }
                        }
                    }
                }
            }
            .accessibilityElement(children: .ignore).accessibilityLabel(nodes.map(\.plain).joined())
        } else {
            Text(words ? Glossary.link(whole(nodes), ink: palette.ink, dots: palette.accent) : whole(nodes)).lineSpacing(3).multilineTextAlignment(center ? .center : .leading).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Math words students can tap to see what they mean.
@MainActor enum Glossary {
    private static let pattern: NSRegularExpression? = {
        guard let list = try? JSONDecoder().decode([String].self, from: Data(Engine.math.raw("words").utf8)), !list.isEmpty else { return nil }
        return try? NSRegularExpression(pattern: "\\b(" + list.map(NSRegularExpression.escapedPattern).joined(separator: "|") + ")(?:s|es)?\\b", options: .caseInsensitive)
    }()
    private struct Hit { var at: Int; var count: Int; var url: URL? }
    private static var seen: [String: [Hit]] = [:]
    private static func hits(_ plain: String) -> [Hit] {
        if let done = seen[plain] { return done }
        guard let pattern else { return [] }
        let list: [Hit] = pattern.matches(in: plain, range: NSRange(plain.startIndex..., in: plain)).compactMap { m in
            guard let r = Range(m.range, in: plain), let word = String(plain[r]).addingPercentEncoding(withAllowedCharacters: .alphanumerics) else { return nil }
            return Hit(at: plain.distance(from: plain.startIndex, to: r.lowerBound), count: plain.distance(from: r.lowerBound, to: r.upperBound), url: URL(string: "atomword:" + word))
        }
        if seen.count > 400 { seen.removeAll() }
        seen[plain] = list; return list
    }
    static func link(_ text: AttributedString, ink: Color, dots: Color) -> AttributedString {
        var out = text
        for h in hits(String(text.characters)) {
            let a = out.index(out.startIndex, offsetByCharacters: h.at), b = out.index(a, offsetByCharacters: h.count)
            out[a..<b].link = h.url; out[a..<b].underlineStyle = Text.LineStyle(pattern: .dot, color: dots); out[a..<b].foregroundColor = ink
        }
        return out
    }
}

/// Anything a question can contain, stacked from top to bottom.
struct RichView: View {
    let nodes: [Node]
    var size: CGFloat = 19
    var weight: Font.Weight = .regular
    var serif = true
    var center = false
    var words = false

    init(_ html: String, size: CGFloat = 19, weight: Font.Weight = .regular, serif: Bool = true, center: Bool = false, words: Bool = false) {
        nodes = Markup.nodes(html); self.size = size; self.weight = weight; self.serif = serif; self.center = center; self.words = words
    }
    init(nodes: [Node], size: CGFloat, weight: Font.Weight, serif: Bool, center: Bool, words: Bool = false) {
        self.nodes = nodes; self.size = size; self.weight = weight; self.serif = serif; self.center = center; self.words = words
    }

    private var groups: [(Int, [Node], Bool)] {
        var out: [(Int, [Node], Bool)] = [], line: [Node] = []
        func flush() { if !line.map(\.plain).joined().trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { out.append((out.count, line, false)) }; line = [] }
        for n in nodes { if Markup.isBlock(n) { flush(); out.append((out.count, [n], true)) } else { line.append(n) } }
        flush(); return out
    }

    var body: some View {
        if nodes.contains(where: Markup.isBlock) {
            VStack(alignment: center ? .center : .leading, spacing: 8) {
                ForEach(groups, id: \.0) { _, list, block in
                    if block { BlockView(node: list[0], size: size, weight: weight, serif: serif, center: center) } else { InlineMath(nodes: list, size: size, weight: weight, serif: serif, center: center, words: words) }
                }
            }
        } else { InlineMath(nodes: nodes, size: size, weight: weight, serif: serif, center: center, words: words) }
    }
}

private struct BlockView: View {
    let node: Node; let size: CGFloat; let weight: Font.Weight; let serif: Bool; let center: Bool
    @Environment(\.palette) private var palette
    var body: some View {
        switch node.name {
        case "svg": Drawing(svg: node)
        case "table": DataTable(table: node, size: min(size, 18))
        case "ol", "ul":
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(node.kids.filter { $0.name == "li" }.enumerated()), id: \.offset) { k, li in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(k + 1)").font(.footnote.weight(.bold).monospacedDigit()).foregroundStyle(palette.accent).frame(minWidth: 14)
                        InlineMath(nodes: li.kids.filter { !$0.cls.contains("wst") }, size: min(size, 18), serif: serif)
                    }
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        default:
            if node.cls.contains("work") { WorkView(node: node) }
            else if node.cls.contains("lnnote") { InlineMath(nodes: node.kids, size: 15, serif: false, center: true).foregroundStyle(palette.muted) }
            else if node.cls.contains("lnfin") { InlineMath(nodes: node.kids, size: size, weight: .bold, center: true).foregroundStyle(palette.good).fixedSize().padding(.horizontal, 16).padding(.vertical, 5).background(palette.good.opacity(0.14), in: Capsule()) }
            else { AnyView(RichView(nodes: node.kids, size: size, weight: weight, serif: serif, center: center || node.cls.contains("ask"))) }
        }
    }
}

private struct DataTable: View {
    let table: Node; let size: CGFloat
    @Environment(\.palette) private var palette
    private func rows(_ n: Node) -> [Node] { n.kids.flatMap { $0.name == "tr" ? [$0] : rows($0) } }
    var body: some View {
        let list = rows(table)
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(Array(list.enumerated()), id: \.offset) { _, tr in
                GridRow {
                    ForEach(Array(tr.kids.filter { $0.name == "td" || $0.name == "th" }.enumerated()), id: \.offset) { _, cell in
                        InlineMath(nodes: cell.kids, size: size, weight: cell.name == "th" ? .bold : .regular, center: true)
                            .padding(.horizontal, 9).padding(.vertical, 7).frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(cell.name == "th" ? palette.accent.opacity(0.13) : .clear).border(palette.line, width: 0.75)
                            .gridCellColumns(Int(cell.attr("colspan") ?? "") ?? 1)
                    }
                }
            }
        }
        .fixedSize(horizontal: list.first.map { $0.kids.count <= 6 } ?? true, vertical: true)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(palette.line, lineWidth: 1.2))
    }
}

/// An equation solved the way it is written on the board: each inverse operation sits under the term it cancels.
struct WorkView: View {
    let node: Node
    var size: CGFloat = 19
    @Environment(\.palette) private var palette
    private func rows(_ n: Node) -> [Node] { n.kids.flatMap { $0.name == "tr" ? [$0] : rows($0) } }
    private func has(_ n: Node, _ c: String) -> Bool { n.cls.split(separator: " ").contains(Substring(c)) }

    @ViewBuilder private func tokens(_ list: [Node]) -> some View {
        HStack(spacing: 5) {
            ForEach(Array(list.enumerated()), id: \.offset) { _, t in
                if has(t, "tk"), let ghost = t.kids.first(where: { has($0, "gh") }) {
                    AnyView(tokens(flat(ghost.kids)).hidden().overlay { if let op = t.kids.first(where: { has($0, "opl") }) { InlineMath(nodes: op.kids, size: size, weight: .semibold).fixedSize().foregroundStyle(palette.accent) } })
                } else if has(t, "gh") { AnyView(tokens(flat(t.kids)).hidden())
                } else if has(t, "opx") { InlineMath(nodes: t.kids, size: size, weight: .semibold).fixedSize().foregroundStyle(palette.accent)
                } else if has(t, "mulf") { InlineMath(nodes: t.kids, size: size, weight: .semibold).fixedSize().foregroundStyle(palette.accent)
                } else { InlineMath(nodes: has(t, "tk") ? t.kids : [t], size: size, weight: .semibold).fixedSize() }
            }
        }
    }
    /// Spans that only group other tokens are opened up.
    private func flat(_ list: [Node]) -> [Node] { list.filter { !$0.plain.trimmingCharacters(in: .whitespaces).isEmpty || $0.name == "span" } }

    @ViewBuilder private func side(_ td: Node) -> some View {
        if let d = td.kids.first(where: { has($0, "dvb") }), let ghost = d.kids.first(where: { has($0, "gh2") }), let n = d.kids.first(where: { has($0, "dvn") }) {
            VStack(spacing: 3) {
                AnyView(tokens(flat(ghost.kids)).frame(height: 0).hidden())
                Rectangle().frame(height: 1.6)
                InlineMath(nodes: n.kids, size: size, weight: .semibold).fixedSize()
            }.fixedSize().foregroundStyle(palette.accent)
        } else { tokens(flat(td.kids)) }
    }

    var body: some View {
        let list = rows(node), labels = list.contains { $0.kids.last?.kids.contains { has($0, "wst") } ?? false }
        Grid(horizontalSpacing: 10, verticalSpacing: 7) {
            ForEach(Array(list.enumerated()), id: \.offset) { _, tr in
                let cells = tr.kids.filter { $0.name == "td" }
                if has(tr, "wrule") { Rectangle().fill(palette.ink.opacity(0.22)).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                } else if has(tr, "wnote") { InlineMath(nodes: cells.first?.kids ?? [], size: 15, serif: false).foregroundStyle(palette.muted)
                } else if cells.count >= 3 {
                    GridRow {
                        side(cells[0]).gridColumnAlignment(.trailing)
                        Text(cells[1].plain).font(.system(size: size, weight: .semibold, design: .serif))
                        side(cells[2]).gridColumnAlignment(.leading)
                        if labels { Text(cells.count > 3 ? cells[3].plain : "").font(.caption.weight(.bold)).foregroundStyle(palette.muted).fixedSize() }
                    }
                }
            }
        }
        .fixedSize().frame(maxWidth: .infinity).accessibilityElement(children: .ignore).accessibilityLabel(list.filter { $0.cls.isEmpty }.map(\.plain).joined(separator: ". Then "))
    }
}

// MARK: - Graphs and shapes

private struct RoomKey: EnvironmentKey { static let defaultValue = CGSize(width: 310, height: 300) }
extension EnvironmentValues {
    /// The most space a picture may take. Screens lower it when things are tight.
    var pictureRoom: CGSize { get { self[RoomKey.self] } set { self[RoomKey.self] = newValue } }
}

struct Drawing: View {
    let svg: Node
    @Environment(\.pictureRoom) private var room
    @Environment(\.palette) private var palette

    private var box: CGRect {
        let v = (svg.attr("viewBox") ?? "0 0 300 200").split(whereSeparator: { $0 == " " || $0 == "," }).compactMap { Double($0) }
        let view = v.count == 4 ? CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) : CGRect(x: 0, y: 0, width: 300, height: 200)
        // a label at the very edge gets a little more room instead of being cut off
        var need = view
        func look(_ n: Node) {
            if n.name == "text", n.attr("transform") == nil {
                let size = CGFloat(n.attr("font-size").flatMap(Double.init) ?? 12), wide = CGFloat(n.plain.count) * size * 0.56, x = num(n, "x"), y = num(n, "y")
                let left = n.attr("text-anchor") == "middle" ? x - wide / 2 : n.attr("text-anchor") == "end" ? x - wide : x
                need = need.union(CGRect(x: left, y: y - size, width: wide, height: size * 1.25))
            }
            if n.name != "g" || n.attr("transform") == nil { n.kids.forEach(look) }
        }
        svg.kids.forEach(look)
        return need.intersection(view.insetBy(dx: -24, dy: -24))
    }
    private func color(_ s: String?) -> Color? {
        guard let s, s != "none", !s.isEmpty else { return nil }
        if s.hasPrefix("#") { return Color(hex: s) }
        if s.contains("accent-soft") { return palette.accent.opacity(0.14) }
        if s.contains("--accent") { return palette.accent }
        if s.contains("--ink") { return palette.ink }
        if s.contains("--muted") { return palette.muted }
        if s.contains("--line") { return palette.line }
        if s.contains("--flame") { return palette.flame }
        if s.contains("--card") || s.contains("--bg") || s.contains("--surface") || s.contains("--paper") { return palette.surface }
        if s.contains("--good") { return palette.good }
        if s.contains("--bad") { return palette.bad }
        return s == "currentColor" ? palette.ink : s == "white" ? .white : palette.ink
    }

    var body: some View {
        let box = box, width = min(box.width * (room.width > 400 ? 1.7 : 1.2), room.width, room.height * box.width / box.height)
        Canvas { ctx, size in
            let k = min(size.width / box.width, size.height / box.height)
            ctx.translateBy(x: (size.width - box.width * k) / 2 - box.minX * k, y: (size.height - box.height * k) / 2 - box.minY * k); ctx.scaleBy(x: k, y: k)
            var clips: [String: CGRect] = [:]
            func collect(_ n: Node) { if n.name == "clipPath", let id = n.attr("id"), let r = n.kids.first(where: { $0.name == "rect" }) { clips[id] = rect(r) }; n.kids.forEach(collect) }
            collect(svg)
            for n in svg.kids { draw(n, ctx, clips) }
        }
        .frame(width: width, height: width * box.height / box.width)
        .accessibilityLabel(svg.attr("aria-label") ?? "Picture for this problem")
    }

    private func num(_ n: Node, _ k: String) -> CGFloat { CGFloat(Double(n.attr(k) ?? "") ?? 0) }
    private func rect(_ n: Node) -> CGRect { CGRect(x: num(n, "x"), y: num(n, "y"), width: num(n, "width"), height: num(n, "height")) }

    private func draw(_ n: Node, _ base: GraphicsContext, _ clips: [String: CGRect]) {
        var ctx = base
        if let c = n.attr("clip-path"), let id = c.split(separator: "#").last?.dropLast(), let r = clips[String(id)] { ctx.clip(to: Path(r)) }
        if let t = n.attr("transform") { transform(t, &ctx) }
        if let o = n.attr("opacity").flatMap(Double.init) { ctx.opacity *= o }
        var path: Path?
        switch n.name {
        case "g": n.kids.forEach { draw($0, ctx, clips) }; return
        case "line": path = Path { $0.move(to: CGPoint(x: num(n, "x1"), y: num(n, "y1"))); $0.addLine(to: CGPoint(x: num(n, "x2"), y: num(n, "y2"))) }
        case "circle": let r = num(n, "r"); path = Path(ellipseIn: CGRect(x: num(n, "cx") - r, y: num(n, "cy") - r, width: r * 2, height: r * 2))
        case "ellipse": let a = num(n, "rx"), b = num(n, "ry"); path = Path(ellipseIn: CGRect(x: num(n, "cx") - a, y: num(n, "cy") - b, width: a * 2, height: b * 2))
        case "rect": path = Path(roundedRect: rect(n), cornerRadius: num(n, "rx"))
        case "polygon", "polyline":
            let v = (n.attr("points") ?? "").split(whereSeparator: { $0 == " " || $0 == "," || $0 == "\n" }).compactMap { Double($0) }
            let pts = stride(from: 0, to: v.count - 1, by: 2).map { CGPoint(x: v[$0], y: v[$0 + 1]) }
            path = Path { $0.addLines(pts); if n.name == "polygon" { $0.closeSubpath() } }
        case "path": path = SVGPath.path(n.attr("d") ?? "")
        case "text": text(n, ctx); return
        default: return
        }
        guard let path else { return }
        if n.name != "line", n.name != "polyline" || n.attr("fill") != nil, let f = color(n.attr("fill") ?? "currentColor") { ctx.fill(path, with: .color(f.opacity(n.attr("fill-opacity").flatMap(Double.init) ?? 1))) }
        if let s = color(n.attr("stroke")) {
            let dash = (n.attr("stroke-dasharray") ?? "").split(whereSeparator: { $0 == " " || $0 == "," }).compactMap { Double($0) }.map { CGFloat($0) }
            ctx.stroke(path, with: .color(s.opacity(n.attr("stroke-opacity").flatMap(Double.init) ?? 1)), style: StrokeStyle(lineWidth: n.attr("stroke-width").flatMap(Double.init).map { CGFloat($0) } ?? 1, lineCap: n.name == "line" && dash.isEmpty ? .butt : .round, lineJoin: .round, dash: dash))
        }
    }

    private func text(_ n: Node, _ ctx: GraphicsContext) {
        let size = n.attr("font-size").flatMap(Double.init) ?? 12
        let weight: Font.Weight = (Int(n.attr("font-weight") ?? "") ?? (n.attr("font-weight") == "bold" ? 700 : 400)) >= 600 ? .bold : .regular
        var font = Font.system(size: size, weight: weight); if n.attr("font-style") == "italic" { font = .system(size: size, weight: weight, design: .serif).italic() }
        let words = n.plain, at = CGPoint(x: num(n, "x"), y: num(n, "y"))
        func put(_ c: Color, _ d: CGSize) {
            let t = ctx.resolve(Text(words).font(font).foregroundColor(c)), s = t.measure(in: CGSize(width: 1000, height: 1000)), base = t.firstBaseline(in: s)
            let x = n.attr("text-anchor") == "middle" ? at.x - s.width / 2 : n.attr("text-anchor") == "end" ? at.x - s.width : at.x
            ctx.draw(t, in: CGRect(x: x + d.width, y: at.y - base + d.height, width: s.width, height: s.height))
        }
        if n.attr("stroke") != nil, let halo = color(n.attr("stroke")) { for a in stride(from: 0.0, to: 6.28, by: 0.785) { put(halo, CGSize(width: cos(a) * 1.8, height: sin(a) * 1.8)) } }
        put(color(n.attr("fill")) ?? palette.ink, .zero)
    }

    private func transform(_ s: String, _ ctx: inout GraphicsContext) {
        for part in s.split(separator: ")") {
            let bits = part.split(separator: "("); guard bits.count == 2 else { continue }
            let v = bits[1].split(whereSeparator: { $0 == " " || $0 == "," }).compactMap { Double($0) }.map { CGFloat($0) }
            switch bits[0].trimmingCharacters(in: CharacterSet(charactersIn: " ,")) {
            case "translate": ctx.translateBy(x: v.first ?? 0, y: v.count > 1 ? v[1] : 0)
            case "scale": ctx.scaleBy(x: v.first ?? 1, y: v.count > 1 ? v[1] : v.first ?? 1)
            case "rotate": if v.count == 3 { ctx.translateBy(x: v[1], y: v[2]); ctx.rotate(by: .degrees(v[0])); ctx.translateBy(x: -v[1], y: -v[2]) } else { ctx.rotate(by: .degrees(v.first ?? 0)) }
            default: break
            }
        }
    }
}

enum SVGPath {
    static func path(_ d: String) -> Path {
        var items: [(Character, [CGFloat])] = [], number = "", nums: [CGFloat] = [], cmd: Character?
        func endNumber() { if let v = Double(number) { nums.append(CGFloat(v)) }; number = "" }
        func endCommand() { endNumber(); if let c = cmd { items.append((c, nums)) }; nums = [] }
        for ch in d {
            if ch.isLetter && ch != "e" { endCommand(); cmd = ch
            } else if ch == "-" && !number.isEmpty && number.last != "e" { endNumber(); number = "-"
            } else if ch == "." && number.contains(".") { endNumber(); number = "."
            } else if ch == " " || ch == "," || ch == "\n" { endNumber() } else { number.append(ch) }
        }
        endCommand()
        var p = Path(), at = CGPoint.zero, start = CGPoint.zero
        for (c, v) in items {
            let rel = c.isLowercase, o = { rel ? at : .zero }
            func pt(_ i: Int) -> CGPoint { CGPoint(x: v[i] + o().x, y: v[i + 1] + o().y) }
            var i = 0
            switch Character(c.uppercased()) {
            case "M": while i + 1 < v.count { let q = pt(i); if i == 0 { p.move(to: q); start = q } else { p.addLine(to: q) }; at = q; i += 2 }
            case "L": while i + 1 < v.count { let q = pt(i); p.addLine(to: q); at = q; i += 2 }
            case "H": for x in v { at = CGPoint(x: x + (rel ? at.x : 0), y: at.y); p.addLine(to: at) }
            case "V": for y in v { at = CGPoint(x: at.x, y: y + (rel ? at.y : 0)); p.addLine(to: at) }
            case "C": while i + 5 < v.count { let a = pt(i), b = pt(i + 2), q = pt(i + 4); p.addCurve(to: q, control1: a, control2: b); at = q; i += 6 }
            case "Q": while i + 3 < v.count { let a = pt(i), q = pt(i + 2); p.addQuadCurve(to: q, control: a); at = q; i += 4 }
            case "A": while i + 6 < v.count { let q = pt(i + 5); arc(&p, from: at, to: q, rx: abs(v[i]), ry: abs(v[i + 1]), turn: v[i + 2] * .pi / 180, large: v[i + 3] != 0, sweep: v[i + 4] != 0); at = q; i += 7 }
            case "Z": p.closeSubpath(); at = start
            default: break
            }
        }
        return p
    }

    /// An SVG arc drawn as short curves.
    private static func arc(_ p: inout Path, from a: CGPoint, to b: CGPoint, rx: CGFloat, ry: CGFloat, turn: CGFloat, large: Bool, sweep: Bool) {
        guard rx > 0, ry > 0, a != b else { p.addLine(to: b); return }
        var rx = rx, ry = ry
        let dx = (a.x - b.x) / 2, dy = (a.y - b.y) / 2, x1 = cos(turn) * dx + sin(turn) * dy, y1 = -sin(turn) * dx + cos(turn) * dy
        let grow = x1 * x1 / (rx * rx) + y1 * y1 / (ry * ry); if grow > 1 { rx *= sqrt(grow); ry *= sqrt(grow) }
        let top = max(0, rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1), k = (large == sweep ? -1 : 1) * sqrt(top / (rx * rx * y1 * y1 + ry * ry * x1 * x1))
        let cx1 = k * rx * y1 / ry, cy1 = -k * ry * x1 / rx
        let cx = cos(turn) * cx1 - sin(turn) * cy1 + (a.x + b.x) / 2, cy = sin(turn) * cx1 + cos(turn) * cy1 + (a.y + b.y) / 2
        let t0 = atan2((y1 - cy1) / ry, (x1 - cx1) / rx); var dt = atan2((-y1 - cy1) / ry, (-x1 - cx1) / rx) - t0
        if sweep && dt < 0 { dt += 2 * .pi } else if !sweep && dt > 0 { dt -= 2 * .pi }
        let n = max(2, Int(abs(dt) / 0.15))
        for i in 1...n { let t = t0 + dt * CGFloat(i) / CGFloat(n), x = rx * cos(t), y = ry * sin(t); p.addLine(to: i == n ? b : CGPoint(x: cx + cos(turn) * x - sin(turn) * y, y: cy + sin(turn) * x + cos(turn) * y)) }
    }
}
