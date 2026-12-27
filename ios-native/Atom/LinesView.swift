import SwiftUI

/// Line-by-line solving and the story coach. The engine (LN in the website's code) decides every step; this only draws it.
struct LineInfo: Decodable, Equatable {
    struct Pick: Decodable, Equatable { var h: String; var off: Bool; var es: String? }
    struct Seg: Decodable, Equatable { var h: String?; var i: Int? }
    struct Box: Decodable, Equatable { var ok: Bool; var typed: String; var tag: String }
    struct StorySeg: Decodable, Equatable { var h: String; var n: Int; var on: Bool; var at: Bool }
    struct Row: Decodable, Equatable { var k: String; var v: String; var on: Bool }
    struct Story: Decodable, Equatable { var segs: [StorySeg]; var rows: [Row]; var es: String? }
    var kind: String; var done: Bool; var step: Int; var blocks: [String]; var prompt: String; var sub: String; var msg: String; var mk: String; var t: String
    var picks: [Pick]; var l: [Seg]; var r: [Seg]; var boxes: [Box]; var story: Story?
    var promptES: String?; var subES: String?; var msgES: String?
}

/// The word problem, with every number tappable. A sentence can be lit up, and "Story" opens the whole thing again.
struct StoryText: View {
    let segs: [LineInfo.StorySeg]; let size: CGFloat; let live: Bool
    @Environment(\.palette) private var palette
    private var text: AttributedString {
        var out = AttributedString()
        for s in segs {
            var p = AttributedString(s.n < 0 ? s.h : "\u{2009}" + s.h + "\u{2009}")
            if s.n >= 0, live {
                p.link = URL(string: "atomnum:\(s.n)"); p.font = .system(size: size, weight: .bold, design: .serif)
                p.foregroundColor = s.at ? palette.onAccent : palette.ink
                if s.at { p.backgroundColor = palette.accent } else if !s.on { p.backgroundColor = palette.accent.opacity(0.16) } else { p.underlineStyle = .single }
                if s.n == 99 { p.font = .system(size: size - 3, weight: .semibold) }
            } else if s.at, live { p.backgroundColor = palette.accent.opacity(0.17) }
            out += p
        }
        return out
    }
    var body: some View { Text(text).font(.system(size: size, design: .serif)).lineSpacing(3).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading) }
}

/// Constant, Rate, Variable and Total, filled in as the student sorts the numbers.
struct StoryRows: View {
    let rows: [LineInfo.Row]
    @Environment(\.palette) private var palette
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7)], spacing: 7) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                HStack(spacing: 6) {
                    Text(r.k).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.65)
                    Spacer(minLength: 2)
                    Text(r.v.isEmpty ? "?" : r.v).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
                }
                .foregroundStyle(r.on ? palette.ink : palette.muted).padding(.horizontal, 11).padding(.vertical, 7)
                .background(r.on ? palette.accent.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(r.on ? palette.accent : palette.line, style: StrokeStyle(lineWidth: 1.2, dash: r.on ? [] : [4, 3])))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// The question and the message for this step, with the line to type.
struct LineStep: View {
    let ln: LineInfo; let vals: [String]; @Binding var at: Int; let snug: Bool
    @Environment(\.palette) private var palette
    private var spanish: String { [ln.promptES, ln.subES].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ") }
    private func box(_ i: Int, _ size: CGFloat) -> some View {
        let b = ln.boxes[i], v = b.ok ? b.typed : (vals.indices.contains(i) ? vals[i] : ""), me = i == at && !b.ok
        return VStack(spacing: 2) {
            Text(v.isEmpty ? " " : v).font(.system(size: size, weight: .semibold, design: .serif)).lineLimit(1).fixedSize()
                .frame(minWidth: size * 1.5, minHeight: snug ? 38 : 44).padding(.horizontal, 7)
                .background(b.ok ? palette.good.opacity(0.14) : palette.ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(b.ok ? palette.good : me ? palette.accent : palette.line, lineWidth: me ? 2.5 : 1.3))
            if !b.tag.isEmpty { Text(b.tag).font(.caption2.weight(.semibold)).foregroundStyle(palette.muted) }
        }
        .contentShape(Rectangle()).onTapGesture { if !b.ok { at = i } }
        .accessibilityElement(children: .ignore).accessibilityLabel(b.tag.isEmpty ? "Box \(i + 1)" : b.tag).accessibilityValue(v.isEmpty ? "empty" : v).accessibilityAddTraits(.isButton)
    }
    private func segs(_ list: [LineInfo.Seg], _ size: CGFloat) -> some View {
        ForEach(Array(list.enumerated()), id: \.offset) { _, s in
            if let i = s.i { box(i, size) } else { RichView((s.h ?? "").trimmingCharacters(in: .whitespaces), size: size, weight: .semibold).fixedSize().frame(minHeight: snug ? 38 : 44) }
        }
    }
    private func line(_ size: CGFloat) -> some View {
        HStack(alignment: .top, spacing: size * 0.24) {
            segs(ln.l, size)
            if !ln.r.isEmpty { Text("=").font(.system(size: size, weight: .semibold, design: .serif)).frame(minHeight: snug ? 38 : 44).padding(.horizontal, 2); segs(ln.r, size) }
        }
    }
    var body: some View {
        VStack(spacing: snug ? 7 : 10) {
            VStack(spacing: 2) {
                Text(ln.prompt).font(snug ? .subheadline.weight(.bold) : .headline)
                if !ln.sub.isEmpty, ln.msg.isEmpty || !snug { Text(ln.sub).font(.footnote).foregroundStyle(palette.muted) }
                if !spanish.isEmpty { Text(spanish).font(.footnote).foregroundStyle(palette.muted) }
            }.multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if !ln.msg.isEmpty {
                VStack(spacing: 2) { RichView(ln.msg, size: 16, serif: false, center: true); if let e = ln.msgES, !e.isEmpty { Text(e).font(.footnote).foregroundStyle(palette.muted).multilineTextAlignment(.center) } }.padding(.horizontal, 12).padding(.vertical, 8).frame(maxWidth: .infinity)
                    .background((ln.mk == "bad" ? palette.bad : palette.accent).opacity(0.13), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
            }
            if ln.t == "type" { ViewThatFits(in: .horizontal) { line(24); line(20); line(17); line(14) } }
        }.frame(maxWidth: .infinity)
    }
}

/// The moves a student can choose from.
struct LinePicks: View {
    let picks: [LineInfo.Pick]; let snug: Bool; let tap: (Int) -> Void
    @Environment(\.palette) private var palette
    var body: some View {
        let long = picks.contains { Markup.nodes($0.h).map(\.plain).joined().count > 13 }, n = long ? 1 : picks.count == 4 || picks.count == 2 ? 2 : 3
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: n), spacing: 8) {
            ForEach(Array(picks.enumerated()), id: \.offset) { k, p in
                Button { tap(k) } label: {
                    VStack(spacing: 1) { RichView(p.h, size: long ? 18 : 21, weight: .semibold, center: true).minimumScaleFactor(0.6); if let e = p.es, !e.isEmpty { RichView(e, size: 14, serif: false, center: true).foregroundStyle(palette.muted) } }.padding(.horizontal, 8).padding(.vertical, 4).frame(maxWidth: .infinity, minHeight: snug ? 46 : 54)
                        .background(palette.surface.opacity(0.96), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(palette.line, lineWidth: 1)).contentShape(Rectangle()).opacity(p.off ? 0.35 : 1)
                }.buttonStyle(Press()).disabled(p.off)
            }
        }
    }
}
