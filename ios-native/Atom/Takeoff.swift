import SwiftUI
import UIKit

/// Atom's flight, drawn by Tyler: he dives in, burns a checkmark behind him, lands and grins.
/// "fy" has no background and works on any theme. "sp" is the space flight, made for the painting behind it.
final class FlightPlayer: UIView {
    /// Drawn at 24 a second while he flies, then at 12.
    static let times: [Double] = {
        var list: [Double] = []
        for i in 0..<28 { list.append(Double(i) / 24) }
        for i in 0..<29 { list.append(Double(28) / 24 + Double(i) / 12) }
        return list
    }()
    var stage: (Int) -> Void
    private let set: String
    private var ready: [Int: CGImage] = [:]
    private var link: CADisplayLink?
    private var start: CFTimeInterval = 0
    private var said = 0, shown = -1, stopped = false
    private let work = DispatchQueue(label: "atom.flight", qos: .userInteractive)

    /// stage 1: he has landed. stage 2: a beat later.
    init(_ set: String, still: Bool, stage: @escaping (Int) -> Void) {
        self.set = set; self.stage = stage
        super.init(frame: .zero)
        layer.contentsGravity = .resizeAspect; isUserInteractionEnabled = false; layer.minificationFilter = .trilinear
        if still {
            layer.contents = Self.picture(set, Self.times.count - 1)?.cgImage
            DispatchQueue.main.async { stage(1) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.stage(2) }
            return
        }
        work.async { [weak self] in
            for n in Self.times.indices {
                guard let image = Self.picture(set, n)?.preparingForDisplay()?.cgImage else { continue }
                let go: Bool = DispatchQueue.main.sync { guard let self, !self.stopped else { return false }; self.ready[n] = image; if n == 4 { self.play() }; return true }
                if !go { return }
            }
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    private static func picture(_ set: String, _ n: Int) -> UIImage? { Bundle.main.url(forResource: String(format: "%@_%03d", set, n), withExtension: "webp").flatMap { UIImage(contentsOfFile: $0.path) } }

    private func play() { let l = CADisplayLink(target: self, selector: #selector(tick)); l.add(to: .main, forMode: .common); link = l }

    @objc private func tick(_ l: CADisplayLink) {
        if start == 0 { start = l.timestamp }
        var t = l.timestamp - start
        #if DEBUG
        if Demo.keep { t = min(t, 0.55) }
        #endif
        let n = (Self.times.firstIndex { $0 > t } ?? Self.times.count) - 1
        if n > shown, let k = ready.keys.filter({ $0 <= n }).max(), k > shown {
            CATransaction.begin(); CATransaction.setDisableActions(true); layer.contents = ready[k]; CATransaction.commit()
            shown = k; for old in ready.keys where old < k { ready[old] = nil }
        }
        if t > 0.95, said < 1 { said = 1; stage(1) }
        if t > 1.5, said < 2 { said = 2; stage(2) }
        if shown == Self.times.count - 1 {
            stop()
            let sway = CABasicAnimation(keyPath: "transform.translation.y"); sway.byValue = -5; sway.duration = 1.6; sway.autoreverses = true; sway.repeatCount = .infinity; sway.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            layer.add(sway, forKey: "sway")
        }
    }

    func stop() { stopped = true; link?.invalidate(); link = nil }
}

struct FlightView: UIViewRepresentable {
    var set = "fy"
    var stage: (Int) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var still
    func makeUIView(context: Context) -> FlightPlayer { FlightPlayer(set, still: still, stage: stage) }
    func updateUIView(_ view: FlightPlayer, context: Context) { view.stage = stage }
    static func dismantleUIView(_ view: FlightPlayer, coordinator: ()) { view.stop() }
}

/// The painted sky with his flight in the middle. The painting is three flights wide, so it fills any screen.
struct SpaceStage: View {
    let side: CGFloat
    var stage: (Int) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var near = true
    var body: some View {
        FlightView(set: "sp", stage: stage).frame(width: side, height: side)
            .background {
                if let sky = Art.image("space_bg") {
                    Image(uiImage: sky).resizable().frame(width: side * 3, height: side * 3)
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.09), .init(color: .black, location: 0.91), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
                        .animation(.timingCurve(0.45, 0, 0.3, 1, duration: 0.62).delay(0.42)) { v in v.scaleEffect(near && !still ? 1.2 : 1).offset(x: near && !still ? side * 0.08 : 0, y: near && !still ? side * 0.03 : 0) }
                }
            }
            .onAppear { near = false }      // only the painting is animated, never the layout
            .accessibilityHidden(true)
    }
}

/// The loading screen. It plays while the problem makers load, and waits on him if they need longer. A tap skips it.
struct TakeoffView: View {
    var ready: Bool
    var landed: () -> Void      // time to build the first screen, hidden behind this one
    var done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var name = false
    @State private var stage = 0        // 0 flying, 1 landed, 2 finished

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, g.size.height * 0.62, 560)
            ZStack {
                Color("Night")
                VStack(spacing: 0) {
                    SpaceStage(side: side) { stage = max(stage, $0) }
                    Text("Atom\(Text(".").foregroundColor(Color(hex: "#ff5a45")))").font(.system(size: 46, weight: .bold, design: .serif)).foregroundStyle(.white)
                        .animation(.easeOut(duration: 0.45).delay(still ? 0 : 0.8)) { v in v.opacity(name ? 1 : 0).offset(y: name ? 0 : 8) }.padding(.top, -side * 0.08)
                }
            }
            .frame(width: g.size.width, height: g.size.height).clipped()
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { if stage > 0 || ready { stage = 2; next() } }
        .onAppear { name = true }
        .onChange(of: stage) { next() }
        .onChange(of: ready) { next() }
        .accessibilityElement(children: .ignore).accessibilityLabel("Atom is getting ready")
    }

    private func next() {
        #if DEBUG
        if Demo.keep { return }
        #endif
        guard ready else { return }
        if stage >= 1 { landed() }
        if stage >= 2 { DispatchQueue.main.async { done() } }
    }
}

/// A big win, full screen, in space: a new rank tier, a passed unit test, a finished book.
struct BigWin: View {
    var kick: String, title: String, sub = "", mark = "", list: [String] = [], button = "Continue"
    var done: () -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var here = false
    var body: some View {
        GeometryReader { g in
            let wide = g.size.width > g.size.height * 1.25, side = wide ? min(g.size.width * 0.52, g.size.height * 0.98, 640) : min(g.size.width, g.size.height * 0.56, 560)
            ZStack {
                Color(hex: "#2B3879")
                if wide { HStack(spacing: 8) { SpaceStage(side: side) { if $0 == 1 { land() } }; words.frame(maxWidth: 400) }
                } else { VStack(spacing: 0) { SpaceStage(side: side) { if $0 == 1 { land() } }; words.padding(.top, -side * 0.09) } }
                if here, !model.prefs.simple { ConfettiView(emoji: model.look.celeb) }
            }
            .frame(width: g.size.width, height: g.size.height).clipped()
        }
        .ignoresSafeArea().foregroundStyle(.white).accessibilityAddTraits(.isModal)
    }
    private func land() { guard !here else { return }; model.sound.play("rank"); if model.prefs.haptics { Haptic.play("rank") }; withAnimation(.easeOut(duration: 0.45)) { here = true } }
    private var words: some View {
        VStack(spacing: 8) {
            if !mark.isEmpty { ArtImage(name: mark).frame(width: 84, height: 84) }
            Text(kick.uppercased()).font(.footnote.weight(.bold)).kerning(1.6).foregroundStyle(Color(hex: "#FBE7A6"))
            Text(title).font(.system(size: 36, weight: .bold, design: .serif)).lineLimit(3).minimumScaleFactor(0.6)
            if !sub.isEmpty { Text(sub).font(.body.weight(.medium)).foregroundStyle(Color(hex: "#D9E2FB")) }
            if !list.isEmpty {
                VStack(spacing: 5) { ForEach(list.prefix(4), id: \.self) { Text($0).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 13).padding(.vertical, 5).background(.white.opacity(0.14), in: Capsule()) } }.padding(.top, 2)
            }
            Button { withAnimation(.easeOut(duration: 0.3)) { done() } } label: { Text(button).font(.body.weight(.bold)).foregroundStyle(Color(hex: "#1B2550")).padding(.horizontal, 34).frame(minWidth: 190, minHeight: 52).background(.white, in: Capsule()) }.buttonStyle(Press()).padding(.top, 12)
        }
        .multilineTextAlignment(.center).padding(.horizontal, 26)
        .background { RadialGradient(colors: [Color(hex: "#2B3879"), Color(hex: "#2B3879").opacity(0)], center: .center, startRadius: 60, endRadius: 230).padding(-40) }
        .opacity(here ? 1 : 0).offset(y: here ? 0 : 12)
    }
}
