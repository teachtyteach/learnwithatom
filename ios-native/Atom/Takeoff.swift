import SwiftUI
import UIKit

/// The loading screen: Atom dives in, burns a checkmark behind him and springs to a stop.
/// It plays while the problem makers load, and waits on him if they need longer. A tap skips it.
struct TakeoffView: View {
    var ready: Bool
    var landed: () -> Void      // time to build the first screen, hidden behind this one
    var done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var name = false
    @State private var stage = 0        // 0 flying, 1 landed, 2 finished

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, g.size.height * 0.66, 560), crop = side < g.size.width - 1
            ZStack {
                Color("Night")
                RadialGradient(stops: [.init(color: Color(hex: "#212e5e"), location: 0), .init(color: Color(hex: "#141d40"), location: 0.6), .init(color: Color(hex: "#0c132c"), location: 1)], center: UnitPoint(x: 0.55, y: 0.42), startRadius: 0, endRadius: max(g.size.width, g.size.height) * 0.7)
                    .opacity(name || still ? 1 : 0)
                VStack(spacing: 0) {
                    Player(still: still) { stage = max(stage, $0) }
                        .frame(width: side, height: side)
                        .mask(LinearGradient(stops: [.init(color: crop ? .clear : .black, location: 0), .init(color: .black, location: 0.14)], startPoint: .leading, endPoint: .trailing))
                    Text("Atom\(Text(".").foregroundColor(Color(hex: "#ff5a45")))").font(.system(size: 44, weight: .bold, design: .serif)).foregroundStyle(.white)
                        .opacity(name ? 1 : 0).offset(y: name ? 0 : 8).padding(.top, -side * 0.1)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { if stage > 0 || ready { stage = 2; next() } }
        .onAppear { withAnimation(.easeOut(duration: 0.5).delay(still ? 0 : 0.45)) { name = true } }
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

    private struct Player: UIViewRepresentable {
        var still: Bool
        var stage: (Int) -> Void
        func makeUIView(context: Context) -> TakeoffPlayer { TakeoffPlayer(still: still, stage: stage) }
        func updateUIView(_ view: TakeoffPlayer, context: Context) { view.stage = stage }
        static func dismantleUIView(_ view: TakeoffPlayer, coordinator: ()) { view.stop() }
    }
}

final class TakeoffPlayer: UIView {
    var stage: (Int) -> Void
    /// 60 pictures a second in flight, then every other one while he settles.
    private static let list = Array(0..<56) + Array(stride(from: 56, through: 96, by: 2))
    private var ready: [Int: CGImage] = [:]
    private var link: CADisplayLink?
    private var start: CFTimeInterval = 0
    private var said = 0, shown = -1, count = 0, stopped = false
    private let work = DispatchQueue(label: "atom.takeoff", qos: .userInteractive)

    init(still: Bool, stage: @escaping (Int) -> Void) {
        self.stage = stage
        super.init(frame: .zero)
        layer.contentsGravity = .resizeAspect; isUserInteractionEnabled = false
        if still {
            layer.contents = Art.image("tk_096")?.cgImage
            DispatchQueue.main.async { stage(1) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.stage(2) }
            return
        }
        work.async { [weak self] in
            for n in Self.list {
                guard let url = Bundle.main.url(forResource: String(format: "tk_%03d", n), withExtension: "webp"), let image = UIImage(contentsOfFile: url.path)?.preparingForDisplay()?.cgImage else { continue }
                let go: Bool = DispatchQueue.main.sync { guard let self, !self.stopped else { return false }; self.ready[n] = image; if n == 6 { self.play() }; return true }
                if !go { return }
            }
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    private func play() {
        let l = CADisplayLink(target: self, selector: #selector(tick)); l.add(to: .main, forMode: .common); link = l
    }

    @objc private func tick(_ l: CADisplayLink) {
        if start == 0 { start = l.timestamp }
        var t = l.timestamp - start
        #if DEBUG
        if Demo.keep { t = min(t, 0.55) }
        #endif
        let raw = min(96, Int(t * 60)), n = raw < 56 ? raw : raw / 2 * 2
        if n > shown, let k = ready.keys.filter({ $0 <= n }).max(), k > shown {
            CATransaction.begin(); CATransaction.setDisableActions(true); layer.contents = ready[k]; CATransaction.commit()
            shown = k; count += 1
            for old in ready.keys where old < k { ready[old] = nil }
        }
        if t > 1.12, said < 1 { said = 1; stage(1) }
        if t > 1.5, said < 2 {
            said = 2; NSLog("ATOM takeoff showed %d of %d pictures", count, Self.list.count); stage(2); stop()
            let sway = CABasicAnimation(keyPath: "transform.translation.y"); sway.byValue = -6; sway.duration = 1.5; sway.autoreverses = true; sway.repeatCount = .infinity; sway.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            layer.add(sway, forKey: "sway")     // only seen if loading needs longer
        }
    }

    func stop() { stopped = true; link?.invalidate(); link = nil }
}
