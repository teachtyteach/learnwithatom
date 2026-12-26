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
                if wide { HStack(spacing: 8) { SpaceStage(side: side, look: model.look) { if $0 == 1 { land() } }; words.frame(maxWidth: 400) }
                } else { VStack(spacing: 0) { SpaceStage(side: side, look: model.look) { if $0 == 1 { land() } }; words.padding(.top, -side * 0.09) } }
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
