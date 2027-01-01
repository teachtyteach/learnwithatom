import PencilKit
import SwiftUI

// The calculator and the scratch pad. Both come up over the bottom of the screen, so the problem stays in view.

/// One small round tool under a problem.
struct ToolButton: View {
    let icon: String, name: String, go: () -> Void
    @Environment(\.palette) private var palette
    var body: some View {
        Button(action: go) { Group { if icon == "calc" { CalcMark().frame(width: 20, height: 24) } else { Image(systemName: icon).font(.system(size: 19, weight: .heavy)) } }.frame(width: 46, height: 46).background(palette.night, in: Circle()).contentShape(Circle()) }
            .buttonStyle(Press()).foregroundStyle(palette.ink).accessibilityLabel(L(name))
    }
}

/// A little calculator. Apple's own pictures do not have one.
struct CalcMark: View {
    var body: some View {
        Canvas { c, s in
            let w = s.width, h = s.height, ink = GraphicsContext.Shading.foreground
            c.stroke(Path(roundedRect: CGRect(x: 1.2, y: 1.2, width: w - 2.4, height: h - 2.4), cornerRadius: 4.5), with: ink, lineWidth: 2.4)
            c.fill(Path(roundedRect: CGRect(x: w * 0.25, y: h * 0.2, width: w * 0.5, height: h * 0.15), cornerRadius: 1.2), with: ink)
            for row in 0..<2 { for k in 0..<3 { let x = w * (0.3 + 0.2 * Double(k)), y = h * (0.54 + 0.2 * Double(row)); c.fill(Path(ellipseIn: CGRect(x: x - 1.5, y: y - 1.5, width: 3, height: 3)), with: ink) } }
        }.accessibilityHidden(true)
    }
}

/// Works out whole lines, with powers, roots and × 10 to a power. The math is the website's (P9.calc).
struct CalcPanel: View {
    let canUse: Bool
    let keyHeight: CGFloat
    let use: (String) -> Void
    let close: () -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var typed = ""
    @State private var last = 0.0
    @State private var shown = ""
    @State private var error = ""

    private struct Answer: Decodable { var text: String; var v: String?; var err: String }
    private func work(_ s: String) -> Answer { Engine.math.get(Answer.self, "calc", s, last) ?? Answer(text: "", v: nil, err: "") }
    private static let keys: [[String]] = [["(", ")", "²", "^", "√"], ["7", "8", "9", "÷", "del"], ["4", "5", "6", "×", "clear"], ["1", "2", "3", "−", "π"], ["0", ".", "E", "+", "∛"]]

    var body: some View {
        VStack(spacing: 7) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .trailing, spacing: 0) {
                    line.font(.a(30, 800)).lineLimit(1).minimumScaleFactor(0.4).frame(maxWidth: .infinity, alignment: .trailing)
                    Tx(error.isEmpty ? soFar : error).font(.a(16, 700)).foregroundStyle(error.isEmpty ? palette.muted : palette.bad).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity, minHeight: 20, alignment: .trailing)
                }.accessibilityElement(children: .combine)
                CloseButton(go: close)
            }.padding(.horizontal, 6)
            ForEach(Self.keys, id: \.self) { row in
                HStack(spacing: 6) { ForEach(row, id: \.self) { k in key(k) } }
            }
            HStack(spacing: 6) {
                key("Ans")
                if canUse { Button { useIt() } label: { Tx("Use it").font(.a(18, 800)).frame(maxWidth: .infinity, minHeight: keyHeight).background(palette.hi, in: RoundedRectangle(cornerRadius: 13, style: .continuous)) }.buttonStyle(Press()) }
                Button { press("eq") } label: { Text("=").font(.a(24, 900)).foregroundStyle(palette.btnInk).frame(maxWidth: .infinity, minHeight: keyHeight).background(palette.btn, in: RoundedRectangle(cornerRadius: 13, style: .continuous)) }.buttonStyle(Press()).accessibilityLabel(L("Equals"))
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9).foregroundStyle(palette.ink).background(palette.night, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(palette.ink.opacity(0.12), lineWidth: 1))
    }

    private func key(_ k: String) -> some View {
        let number = k == "." || Int(k) != nil
        return Button { press(k) } label: {
            face(k).font(.a(number ? 23 : k == "√" || k == "∛" ? 24 : 19, 800)).foregroundStyle(number ? palette.keyInk : palette.ink).frame(maxWidth: .infinity, minHeight: keyHeight)
                .background(number ? palette.key : palette.soft, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        }.buttonStyle(Press()).accessibilityLabel(L(Self.names[k] ?? k))
    }
    private static let names = ["²": "Squared", "^": "To a power", "√": "Square root", "∛": "Cube root", "del": "Delete", "clear": "Clear", "E": "Times 10 to a power", "÷": "Divide", "×": "Times", "−": "Minus", "+": "Plus"]
    private func up(_ base: String) -> Text { Text(base) + Text("n").font(.a(13, 800)).baselineOffset(8) }
    private func face(_ k: String) -> Text {
        switch k {
        case "²": return Text("x²")
        case "^": return up("x")
        case "E": return up("×10")
        case "del": return Text(Image(systemName: "delete.left.fill"))
        case "clear": return Text("C")
        default: return Text(k)
        }
    }
    /// The line being typed, with powers raised.
    private var line: Text {
        if typed.isEmpty { return Text(shown.isEmpty ? "0" : shown) }
        var out = Text(""), high = false
        for c in typed {
            if c == "E" { out = out + Text("×10"); high = true; continue }
            if c == "^" { high = true; continue }
            if high, c.isNumber || c == "−" || c == "." { out = out + Text(String(c)).font(.a(19, 800)).baselineOffset(12); continue }
            high = false; out = out + Text(String(c))
        }
        return out
    }
    private var soFar: String {
        guard typed.contains(where: { !$0.isNumber && $0 != "." && $0 != "−" }) else { return " " }
        let r = work(typed); return r.v == nil ? " " : "= " + r.text
    }

    private func press(_ k: String) {
        if model.prefs.haptics { Haptic.play("key") }
        error = ""
        switch k {
        case "del": if typed.hasSuffix("Ans") { typed.removeLast(3) } else if !typed.isEmpty { typed.removeLast() }
        case "clear": typed = ""; shown = ""
        case "eq":
            if typed.isEmpty { return }
            let r = work(typed)
            if let v = r.v, let d = Double(v) { last = d; shown = r.text; typed = "" } else { error = r.err.isEmpty ? "Check what you typed" : r.err }
        default:
            if typed.isEmpty, !shown.isEmpty, "+−×÷²^".contains(k) { typed = "Ans" }
            shown = ""; if typed.count < 60 { typed += k }
        }
    }
    /// Puts the number in the answer box.
    private func useIt() {
        if !typed.isEmpty { press("eq") }
        guard error.isEmpty, !shown.isEmpty else { return }
        let plain = shown.contains("×") ? String(last) : shown
        use(plain.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: "-", with: "−")); close()
    }
}

// MARK: - Scratch pad

/// The paper itself. It is made the first time it is needed, and kept until the next problem.
@MainActor final class PadBox: ObservableObject {
    private(set) lazy var view: PKCanvasView = {
        let v = PKCanvasView(); v.drawingPolicy = .anyInput; v.backgroundColor = .clear; v.isOpaque = false; v.isScrollEnabled = false; v.overrideUserInterfaceStyle = .light
        v.isAccessibilityElement = true; v.accessibilityLabel = L("Scratch pad"); used = true; return v
    }()
    private var used = false
    func wipe() { if used { view.drawing = PKDrawing() } }
    func undo() {
        if let u = view.undoManager, u.canUndo { u.undo(); return }
        var d = view.drawing; if !d.strokes.isEmpty { d.strokes.removeLast(); view.drawing = d }
    }
    func hold(_ color: Color, rub: Bool) { if rub { view.tool = PKEraserTool(.bitmap, width: 26) } else { view.tool = PKInkingTool(.pen, color: UIColor(color), width: 4) } }
}

private struct PadPaper: UIViewRepresentable {
    let box: PadBox
    func makeUIView(context: Context) -> PKCanvasView { box.view }
    func updateUIView(_ v: PKCanvasView, context: Context) {}
}

/// Paper over the bottom of the problem. He can write on the problem too.
struct PadPanel: View {
    let box: PadBox
    let from: CGFloat          // where the paper starts
    let close: () -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var pen = 0
    @State private var rub = false
    private var pens: [Color] { (palette.dark ? ["#ffffff", "#ffd34d", "#6fe3ff"] : ["#1b1b1f", "#1f6fe0", "#c2352b"]).map { Color(hex: $0) } }

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) { Color.clear.frame(height: from); paper }
            PadPaper(box: box)
            bar.padding(.bottom, 8)
        }
        .onAppear { box.hold(pens[pen], rub: rub) }
    }
    private var paper: some View {
        let top = UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
        return Canvas { c, s in
            var p = Path(); var x: CGFloat = 26; while x < s.width { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: s.height)); x += 26 }
            var y: CGFloat = 26; while y < s.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: s.width, y: y)); y += 26 }
            c.stroke(p, with: .color(palette.ink.opacity(0.09)), lineWidth: 1)
        }.background(palette.night).clipShape(top).ignoresSafeArea(edges: .bottom).accessibilityHidden(true)
    }
    private var bar: some View {
        HStack(spacing: 7) {
            ForEach(pens.indices, id: \.self) { k in
                Button { pen = k; rub = false; box.hold(pens[k], rub: false) } label: {
                    Circle().fill(pens[k]).frame(width: 26, height: 26).padding(6).overlay { if pen == k, !rub { Circle().strokeBorder(palette.ink, lineWidth: 2.5) } }.frame(width: 40, height: 44).contentShape(Rectangle())
                }.buttonStyle(Press()).accessibilityLabel(L("Pen \(k + 1)")).accessibilityAddTraits(pen == k && !rub ? .isSelected : [])
            }
            tool("eraser.fill", "Eraser", on: rub) { rub = true; box.hold(pens[pen], rub: true) }
            tool("arrow.uturn.backward", "Undo") { box.undo() }
            tool("trash.fill", "Clear") { box.wipe() }
            Button(action: close) { Tx("Done").font(.a(16, 800)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(palette.btnInk).padding(.horizontal, 14).frame(height: 42).background(palette.btn, in: Capsule()) }.buttonStyle(Press())
        }
        .padding(.horizontal, 10).frame(height: 56).foregroundStyle(palette.ink).background(palette.surface, in: Capsule()).shadow(color: .black.opacity(0.25), radius: 10, y: 3)
    }
    private func tool(_ icon: String, _ name: String, on: Bool = false, _ go: @escaping () -> Void) -> some View {
        Button { if model.prefs.haptics { Haptic.play("key") }; go() } label: { Image(systemName: icon).font(.system(size: 17, weight: .bold)).frame(width: 38, height: 42).background(on ? palette.ink.opacity(0.2) : .clear, in: Capsule()).contentShape(Rectangle()) }
            .buttonStyle(Press()).accessibilityLabel(L(name))
    }
}

// MARK: - Picking a practice test

/// 10 questions or 30.
struct TestChoice: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Tx("Practice test").font(.big(28)).lineLimit(1).minimumScaleFactor(0.7); Spacer(); CloseButton { model.choosing = false } }.padding(.top, 18)
            row("10", "Mini test", "About 10 minutes", first: true) { pick(1) }
            row("30", "Full test", "You can pause and finish later", first: false) { pick(0) }
            Tx("Everything you have learned so far. One try each. It never changes your rank.").font(.a(15, 550)).foregroundStyle(palette.muted).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18).foregroundStyle(palette.ink).background(palette.bg.ignoresSafeArea()).presentationDetents([.height(350)]).presentationCornerRadius(30)
    }
    private func pick(_ mini: Int) { model.testKind = mini; model.choosing = false }
    private func row(_ n: String, _ name: String, _ sub: String, first: Bool, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack(spacing: 16) {
                Text(n).font(.big(38)).frame(width: 62, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) { Tx(name).font(.a(19, 900, 104)); Tx(sub).font(.a(14.5, 600)).opacity(0.8) }.lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }.padding(.horizontal, 18).frame(height: 78).foregroundStyle(first ? palette.btnInk : palette.ink).background(first ? palette.btn : palette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(TilePress()).accessibilityElement(children: .ignore).accessibilityLabel(L(name) + ". " + L(sub)).accessibilityAddTraits(.isButton)
    }
}

/// What opens a unit that is still closed.
struct LockedUnit: View {
    let u: MathUnit
    let go: (MathUnit.Need) -> Void
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) { Image(systemName: "lock.fill").font(.system(size: 20, weight: .black)); Tx(Worlds.all[u.n]?.name ?? u.name).font(.big(28)).lineLimit(1).minimumScaleFactor(0.7); Spacer(); CloseButton { dismiss() } }.padding(.top, 18)
            Tx("Two things open it:").font(.a(17, 700)).foregroundStyle(palette.muted)
            ForEach(u.steps ?? [], id: \.text) { s in
                Button { if !s.done { dismiss(); go(s) } } label: {
                    HStack(spacing: 12) {
                        Image(systemName: s.done ? "checkmark.circle.fill" : "circle").font(.system(size: 22, weight: .bold)).foregroundStyle(s.done ? palette.good : palette.muted)
                        Tx(s.text).font(.a(17, 800)).multilineTextAlignment(.leading); Spacer(minLength: 0)
                        if !s.done { Image(systemName: "chevron.right").font(.system(size: 14, weight: .black)).foregroundStyle(palette.muted) }
                    }.padding(.horizontal, 16).frame(minHeight: 62).background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous)).contentShape(Rectangle())
                }.buttonStyle(TilePress()).accessibilityElement(children: .combine)
            }
            Spacer(minLength: 0)
        }.padding(.horizontal, 18).foregroundStyle(palette.ink).background(palette.bg.ignoresSafeArea()).presentationDetents([.height(300)]).presentationCornerRadius(30)
    }
}
