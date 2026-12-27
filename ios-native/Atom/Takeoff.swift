import SwiftUI
import UIKit

/// Atom's flight, from Tyler's own drawings: he dives in, burns a checkmark behind him, lands and grins. It is played live, so he wears what the student picked.
/// stage 1: he has landed. stage 2: a beat later.
struct FlightView: View {
    var look: Look
    var stage: ((Int) -> Void)?
    var body: some View { LiveAtom(look: look, part: .init(flight: "fy", taps: stage == nil), stage: stage) }
}

/// The painted sky with his flight in the middle. The painting is three flights wide, so it fills any screen, and it moves with his camera.
struct SpaceStage: View {
    let side: CGFloat
    var look: Look
    var stage: (Int) -> Void = { _ in }
    var body: some View { LiveAtom(look: look, part: .init(flight: "sp", taps: false), sky: true, stage: stage).frame(width: side, height: side).accessibilityHidden(true) }
}

/// The loading screen. It plays while the problem makers load, and waits on him if they need longer. A tap skips it.
struct TakeoffView: View {
    var ready: Bool
    var landed: () -> Void      // time to build the first screen, hidden behind this one
    var done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var name = false
    @State private var look = Look.worn
    @State private var calm = false
    @State private var waiting = false
    @State private var stage = 0        // 0 flying, 1 landed, 2 finished

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, g.size.height * 0.62, 560)
            ZStack {
                Color("Night")
                VStack(spacing: 0) {
                    SpaceStage(side: side, look: look) { stage = max(stage, $0) }
                    Text("Atom\(Text(".").foregroundColor(Color(hex: "#ff5a45")))").font(.system(size: 46, weight: .bold, design: .serif)).foregroundStyle(.white)
                        .animation(.easeOut(duration: 0.45).delay(still ? 0 : 0.8)) { v in v.opacity(name ? 1 : 0).offset(y: name ? 0 : 8) }.padding(.top, -side * 0.08)
                }
            }
            .frame(width: g.size.width, height: g.size.height).clipped()
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { if stage > 0 || ready { stage = 2; next() } }
        .onAppear { name = true; Puppet.wait = true }
        .onDisappear { Puppet.wait = false }
        .onChange(of: stage) { next() }
        .onChange(of: ready) { next() }
        .accessibilityElement(children: .ignore).accessibilityLabel("Atom is getting ready")
    }

    private func next() {
        #if DEBUG
        if Demo.keep { return }
        #endif
        guard ready else { return }
        // building the first screen takes a moment. It waits until he has landed and is only looking at his check, so nothing stops halfway
        if stage >= 1, !calm { if !waiting { waiting = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) { calm = true; next() } }; return }
        if calm { landed() }
        if stage >= 2, calm { DispatchQueue.main.async { Puppet.wait = false; done() } }
    }
}

/// A big win, full screen, in space: a new rank tier, a passed unit test, a finished book.
/// He burns his check, it breaks up into sparks, the sparks rush into the badge, and the badge slams in. A tap jumps ahead.
struct BigWin: View {
    var kick: String, title: String, sub = "", mark = "", old = "", cover: UIImage? = nil, count: Int? = nil, prizes: [Prize] = [], big = 1, button = "Continue"
    var done: () -> Void
    @EnvironmentObject private var model: AppModel
    @State private var here = false
    @State private var pan: CGSize?
    @State private var skips = 0
    @State private var on: [String: String] = [:]
    @State private var said = ""
    #if DEBUG
    static var plain: Bool { Demo.open == "plain" }
    #else
    static let plain = false
    #endif
    private var cards: [Prize] { Array(prizes.prefix(prizes.count > 4 ? 3 : 4)) }

    var body: some View {
        GeometryReader { g in
            let wide = g.size.width > g.size.height * 1.25, big = min(g.size.width, g.size.height) > 640, few = prizes.isEmpty
            let side = wide ? min(g.size.width * 0.5, g.size.height * 0.94, 640) : min(g.size.width, g.size.height * (few ? 0.58 : g.size.height < 640 ? 0.42 : 0.49), 620)
            ZStack {
                Color(hex: "#2B3879")
                if wide { HStack(spacing: 14) { stage(side); words(big).frame(maxWidth: big ? 520 : 420) }.padding(.horizontal, 10) } else { VStack(spacing: 0) { stage(side); words(big).padding(.top, -side * 0.07) } }
                if here, !model.prefs.simple, !Self.plain { ConfettiView(emoji: model.look.celeb) }
            }
            .frame(width: g.size.width, height: g.size.height).coordinateSpace(.named("win")).clipped()
        }
        .ignoresSafeArea().foregroundStyle(.white).contentShape(Rectangle()).onTapGesture { if !here { skips += 1 } }.accessibilityAddTraits(.isModal)
    }

    private func stage(_ side: CGFloat) -> some View {
        LiveAtom(look: model.look, part: .init(flight: "sp", taps: false, win: AtomActor.Win(badge: cover ?? Art.image(mark), old: Art.image(old), big: big)), sky: true, pan: pan ?? .zero, skips: skips) { n in
            if n >= 2, n < 5, !here, model.prefs.haptics { Haptic.play("key") }
            if n >= 5 { land() }
        }
        .frame(width: side, height: side).opacity(pan == nil ? 0 : 1).accessibilityHidden(true)
        .onGeometryChange(for: CGSize.self) { p in
            // the middle of the screen, seen from here. Both come from the same moment, so a screen that is still finding its size can't throw it off
            guard let b = p.bounds(of: .named("win")) else { return .zero }
            return CGSize(width: b.midX - p.size.width / 2, height: b.minY + b.height * 0.47 - p.size.height / 2)
        } action: { pan = $0 }
        .overlay { if let count, here { CountUp(to: count, size: side < 300 ? 22 : side < 460 ? 30 : 38).position(x: side * 0.465, y: side * 0.82) } }
    }
    private func land() {
        guard !here else { return }
        #if DEBUG
        let t = CACurrentMediaTime(); defer { Trace.add(String(format: "land %.0f ms", (CACurrentMediaTime() - t) * 1000)) }
        #endif
        here = true; model.sound.play("rank"); if model.prefs.haptics { Haptic.play("rank") }
    }

    /// Everything that comes in once the badge is there, one after the other.
    private func words(_ big: Bool) -> some View {
        VStack(spacing: big ? 9 : 6) {
            Text(kick.uppercased()).font(big ? .callout.weight(.bold) : .footnote.weight(.bold)).kerning(1.6).foregroundStyle(Color(hex: "#FBE7A6")).modifier(Pop(on: here, wait: 0, from: 1, rise: 10))
            Text(title).font(.system(size: title.count > 22 ? (big ? 42 : 27) : big ? 56 : 38, weight: .bold, design: .serif)).lineLimit(2).minimumScaleFactor(0.6).modifier(Pop(on: here, wait: 0.05, from: 1.9, rise: 0))
            if !sub.isEmpty { Text(sub).font(big ? .title3.weight(.medium) : .body.weight(.medium)).foregroundStyle(Color(hex: "#D9E2FB")).modifier(Pop(on: here, wait: 0.24, from: 1, rise: 10)) }
            if !prizes.isEmpty {
                HStack(spacing: big ? 14 : 8) {
                    ForEach(Array(cards.enumerated()), id: \.element.key) { k, p in card(p, big).modifier(Deal(on: here, wait: 0.32 + Double(k) * 0.11)) }
                    if prizes.count > 4 { VStack(spacing: 2) { Text("+\(prizes.count - 3)").font(.title2.weight(.heavy)); Text("more").font(.caption.weight(.semibold)) }.frame(width: big ? 122 : 82).frame(maxHeight: .infinity).background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous)).modifier(Deal(on: here, wait: 0.65)) }
                }
                .fixedSize(horizontal: false, vertical: true).padding(.top, big ? 14 : 6)
                Text(said.isEmpty ? "Tap one to put it on" : said + " is on").font(big ? .callout : .footnote).foregroundStyle(Color(hex: "#C6D2F6")).contentTransition(.opacity).padding(.top, 2).modifier(Pop(on: here, wait: 0.85, from: 1, rise: 6))
            }
            Button { withAnimation(.easeOut(duration: 0.3)) { done() } } label: { Text(button).font(big ? .title3.weight(.bold) : .body.weight(.bold)).foregroundStyle(Color(hex: "#1B2550")).padding(.horizontal, 34).frame(minWidth: big ? 230 : 180, minHeight: big ? 60 : 50).background(.white, in: Capsule()) }
                .buttonStyle(Press()).padding(.top, big ? 18 : 10).modifier(Pop(on: here, wait: 0.6, from: 1, rise: 10))
        }
        .multilineTextAlignment(.center).padding(.horizontal, 18)
        .background { RadialGradient(colors: [Color(hex: "#2B3879").opacity(0.92), Color(hex: "#2B3879").opacity(0)], center: .center, startRadius: 70, endRadius: 250).padding(-40).animation(.easeOut(duration: 0.5).delay(0.35)) { $0.opacity(here ? 1 : 0) } }
        .allowsHitTesting(here).accessibilityHidden(!here)
    }
    private func card(_ p: Prize, _ big: Bool) -> some View {
        let wide: CGFloat = big ? 122 : prizes.count < 4 ? 104 : 82, tall: CGFloat = big ? 84 : prizes.count < 4 ? 68 : 54, lit = on[p.cat] == p.id
        return Button { model.equip(p.cat, p.id); withAnimation(.snappy(duration: 0.2)) { on[p.cat] = p.id; said = p.name } } label: {
            VStack(spacing: 5) {
                RewardPicture(cat: p.cat, id: p.id, img: p.img, colors: p.c).frame(height: tall).frame(maxWidth: .infinity).background(Color(hex: "#F5F3EC")).clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous)).environment(\.palette, Palette.make("light"))
                Text(p.name).font(big ? .subheadline.weight(.semibold) : .caption.weight(.semibold)).lineLimit(2, reservesSpace: true).minimumScaleFactor(0.8).foregroundStyle(.white)
            }
            .padding(6).frame(width: wide).background(.white.opacity(lit ? 0.26 : 0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(lit ? Color(hex: "#FBE7A6") : .white.opacity(0.18), lineWidth: lit ? 2.5 : 1.5)).contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityLabel("Put on \(p.name)").accessibilityAddTraits(lit ? .isSelected : [])
    }
}

/// Comes in once, from bigger or from a little lower.
private struct Pop: ViewModifier {
    let on: Bool, wait: Double, from: CGFloat, rise: CGFloat
    @Environment(\.accessibilityReduceMotion) private var still
    func body(content: Content) -> some View {
        content.animation(still ? nil : from > 1 ? Animation.spring(duration: 0.42, bounce: 0.35).delay(wait) : Animation.easeOut(duration: 0.3).delay(wait)) { v in v.scaleEffect(on || still ? 1 : from).offset(y: on || still ? 0 : rise).opacity(on ? 1 : 0) }
    }
}
/// A card that is dealt onto the table.
private struct Deal: ViewModifier {
    let on: Bool, wait: Double
    @Environment(\.accessibilityReduceMotion) private var still
    func body(content: Content) -> some View {
        content.animation(still ? nil : Animation.spring(duration: 0.5, bounce: 0.28).delay(wait)) { v in v.scaleEffect(on || still ? 1 : 0.8).rotation3DEffect(.degrees(on || still ? 0 : -88), axis: (x: 0, y: 1, z: 0), perspective: 0.5).offset(y: on || still ? 0 : 46).opacity(on ? 1 : 0) }
    }
}
/// The score, counting up on the medal.
private struct CountUp: View {
    let to: Int, size: CGFloat
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { t in
            let k = still ? 1 : min(1, t.date.timeIntervalSince(start) / 0.9)
            Text("\(Int((Double(to) * (1 - pow(1 - k, 3))).rounded()))%").font(.system(size: size, weight: .heavy, design: .rounded)).monospacedDigit().padding(.horizontal, size * 0.5).padding(.vertical, size * 0.16)
                .background(Color(hex: "#1B2550"), in: Capsule()).overlay(Capsule().strokeBorder(Color(hex: "#FBE7A6"), lineWidth: 3))
        }
    }
}
