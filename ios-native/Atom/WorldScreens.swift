import SwiftUI

/// How much room a screen has. wide: sideways with room for two columns. low: short. big: a tall iPad.
struct Fit {
    let wide: Bool, low: Bool, big: Bool
    init(_ s: CGSize) { wide = s.width > 640 && s.width > s.height; low = s.height < 620; big = !wide && s.width >= 640 }
}

/// A thick colored tile that goes down when it is pressed.
struct TilePress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.96 : 1).brightness(configuration.isPressed ? -0.04 : 0).animation(configuration.isPressed ? nil : .easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

/// One game: a color, a sign and a name.
struct GameTile<Pic: View>: View {
    let color: Color, name: String
    var sub = "", done = false, big = false
    let go: () -> Void
    @ViewBuilder let art: Pic
    var body: some View {
        Button(action: go) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top) { art; Spacer(minLength: 0); if done { Done(size: big ? 28 : 22, tick: color) } }
                Spacer(minLength: 2)
                Tx(name).font(.a(big ? 20 : 15.5, 800)).lineLimit(1).minimumScaleFactor(0.75)
                if !sub.isEmpty { Tx(sub).font(.a(14, 700)).lineLimit(2).minimumScaleFactor(0.85).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true) }
            }
            .padding(.horizontal, big ? 16 : 12).padding(.vertical, big ? 14 : 11).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .foregroundStyle(Tone.ink).background(color, in: RoundedRectangle(cornerRadius: big ? 26 : 20, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(TilePress()).accessibilityElement(children: .ignore).accessibilityLabel(L([name, sub, done ? "done" : ""].filter { !$0.isEmpty }.joined(separator: ", "))).accessibilityAddTraits(.isButton)
    }
}
/// The signs on the game tiles.
struct Sign: View {
    let text: String
    var size: CGFloat = 28
    var body: some View { Tx(text).font(.a(size, 900)).kerning(-0.5).lineLimit(1).minimumScaleFactor(0.6).frame(height: size * 1.12) }
}
struct SignIcon: View {
    let name: String
    var size: CGFloat = 26
    var body: some View { Image(systemName: name).font(.system(size: size, weight: .heavy)).frame(height: size * 1.2) }
}

// MARK: - Home

/// The first tab. Math and Reading each have their own.
struct HomeTab: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        NavigationStack { Group { if model.subject == "read" { ReadHomeView() } else { HomeView() } }.toolbar(.hidden, for: .navigationBar) }
    }
}

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var today = false
    @State private var picking = false
    @State private var checking = ""            // the starting check waits until its sheet is all the way down
    @State private var next: (() -> Void)?      // so does anything picked in the Today sheet
    @State private var me = false
    @State private var season = false
    @State private var unit: Double?

    private var world: Double { model.home?.world ?? 1 }
    private var place: World { Worlds.all[world] ?? Worlds.first }

    var body: some View {
        GeometryReader { g in if let h = model.home { page(h, Fit(g.size), g.size.width) } }
            .pageSides()
            .backgroundPreferenceValue(Places.self) { m in GeometryReader { g in backdrop(g, m) }.ignoresSafeArea() }
            .sheet(isPresented: $today, onDismiss: { let n = next; next = nil; n?() }) { TodaySheet(then: $next, season: $season).themed(palette).environmentObject(model) }
            .sheet(isPresented: $picking, onDismiss: { if !checking.isEmpty { let c = checking; checking = ""; model.start("pre", c) } }) { StartingCheckSheet(go: $checking).themed(palette).environmentObject(model) }
            .navigationDestination(isPresented: $me) { MeView() }
            .navigationDestination(isPresented: $season) { SeasonView() }
            .navigationDestination(item: $unit) { UnitView(n: $0) }
            #if DEBUG
            .onAppear { if ["me", "today"].contains(Demo.open) { let o = Demo.open; Demo.open = ""; if o == "me" { me = true } else { today = true } } }
            #endif
    }

    private func page(_ h: HomeInfo, _ f: Fit, _ width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if f.wide {
                HStack(alignment: .top, spacing: 12) { title(h, f).placed("title").frame(maxWidth: width * 0.5, alignment: .leading); Spacer(minLength: 0); top(h, f) }
            } else {
                top(h, f); title(h, f).placed("title").padding(.top, f.low ? 2 : 12)
            }
            Spacer(minLength: 16)
            deck(h, f).placed("deck")
        }.padding(.top, 4).padding(.bottom, f.low ? 8 : 14)
    }

    // MARK: the top row

    private func top(_ h: HomeInfo, _ f: Fit) -> some View {
        let open = h.missions.filter { !$0.done }.count
        return HStack(spacing: 10) {
            Button { me = true } label: {
                HStack(spacing: 9) {
                    ArtImage(name: h.img).frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 6) { Tx(h.rank).font(.a(18, 800)).lineLimit(1).minimumScaleFactor(0.7); Meter(value: h.hi > h.lo ? (h.rp - h.lo) / (h.hi - h.lo) : 1).frame(width: 104) }
                }.contentShape(Rectangle())
            }.buttonStyle(Press()).accessibilityLabel(L("\(h.rank). Open my stats"))
            if !f.wide { Spacer(minLength: 0) }
            Button { today = true } label: {
                HStack(spacing: 6) { Flame(size: 22); Tx("\(h.streak) day\(h.streak == 1 ? "" : "s")").font(.a(17, 800)).monospacedDigit() }
                    .padding(.leading, 11).padding(.trailing, 15).frame(height: 44).background(palette.night, in: Capsule())
                    .overlay(alignment: .topTrailing) { if open > 0, !model.prefs.simple { RedCount(n: open).offset(x: 5, y: -6) } }
            }.buttonStyle(Press()).accessibilityLabel(L("\(h.streak) day streak. \(open) missions left. Open today"))
        }
    }

    private func title(_ h: HomeInfo, _ f: Fit) -> some View {
        let u = model.unit(world), size: CGFloat = f.wide ? (f.low ? 44 : 86) : f.low ? 46 : f.big ? 92 : 60
        return Button { if u != nil { unit = world } } label: {
            VStack(alignment: .leading, spacing: 4) {
                Tx(place.name).font(.big(size)).kerning(-size * 0.02).lineLimit(1).minimumScaleFactor(0.4)
                Tx(u.map { "\($0.label). \($0.mastered) of \($0.topics.count) cleared." } ?? "Warm up the basics.").font(.a(f.big || f.wide && !f.low ? 21 : 17, 700))
            }.padding(.leading, 3).contentShape(Rectangle())
        }.buttonStyle(Press()).foregroundStyle(palette.ink).accessibilityHint(L("Opens this unit"))
    }

    // MARK: the buttons

    private func deck(_ h: HomeInfo, _ f: Fit) -> some View {
        VStack(alignment: .leading, spacing: f.low ? 8 : 12) {
            strip(h, f)
            if f.wide { HStack(alignment: .top, spacing: 14) { play(h, f).frame(maxWidth: .infinity); tiles(h, f).frame(maxWidth: .infinity) } } else { play(h, f); tiles(h, f) }
        }
    }
    @ViewBuilder private func strip(_ h: HomeInfo, _ f: Fit) -> some View {
        if h.pre == 1 { pill("Finish your starting check") { model.start("pre") }
        } else if h.pre == 2, !h.started { pill("Find your starting spot") { picking = true }
        } else if h.t10?.done != true, let g = h.go { pill((g.first ? "Start: " : "Topic: ") + g.name) { model.start("practice", g.topic) }
        } else if let p = h.pass { pill("\(p.name): \(p.have) of \(p.of)") { season = true } }
    }
    private func pill(_ t: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) { HStack(spacing: 8) { Tx(t); Image(systemName: "chevron.right").font(.system(size: 13, weight: .black)) } }.buttonStyle(Pill()).placed("strip")
    }
    /// The one big thing to do.
    private func play(_ h: HomeInfo, _ f: Fit) -> some View {
        let ten = h.t10, open = ten?.done == false && h.pre != 1, big = f.big || f.wide && !f.low, k = ten?.have ?? 0
        let name = open ? (k > 0 ? "Keep going" : "Today’s 10") : h.go == nil ? "10 more" : h.go?.first == true ? "Start" : "Keep going"
        return Button { if open { model.start("t10") } else if let g = h.go { model.start("practice", g.topic) } else { model.start("t10more") } } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: f.low ? 6 : 9) {
                    Tx(name).font(.big(big ? 36 : f.low ? 23 : 28)).lineLimit(1).minimumScaleFactor(0.6)
                    if open, let t = ten { HStack(spacing: 5) { ForEach(0..<t.of, id: \.self) { i in Capsule().fill(palette.btnInk.opacity(i < k ? 1 : 0.26)).frame(height: 8) } }.frame(maxWidth: big ? 420 : 250)
                    } else { Tx(h.go?.name ?? "Keep your skills sharp").font(.a(16, 700)).lineLimit(1).minimumScaleFactor(0.8) }
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill").font(.system(size: big ? 25 : f.low ? 16 : 20, weight: .black)).foregroundStyle(palette.btn).offset(x: 1.5).frame(width: big ? 66 : f.low ? 40 : 50, height: big ? 66 : f.low ? 40 : 50).background(palette.btnInk, in: Circle())
            }.padding(.leading, 22).padding(.trailing, 16).frame(height: big ? 112 : f.low ? 64 : 82)
        }.buttonStyle(Slab(radius: f.low ? 22 : 27)).accessibilityElement(children: .ignore).accessibilityLabel(L(open ? "\(name). \(k) of \(ten?.of ?? 10) done" : name)).accessibilityAddTraits(.isButton)
    }
    private func tiles(_ h: HomeInfo, _ f: Fit) -> some View {
        let big = f.big || f.wide && !f.low, s: CGFloat = big ? 36 : f.low ? 22 : 28
        return HStack(spacing: big ? 14 : 10) {
            GameTile(color: Tone.coral, name: "Boss Fight", done: h.boss.beat, big: big) { model.start("boss") } art: { MaskMark(size: s * 1.2) }
            GameTile(color: Tone.sky, name: "Speed Run", big: big) { model.start("rapid") } art: { Sign(text: ":60", size: s) }
            if h.mystery.isEmpty { GameTile(color: Tone.cream, name: "Mystery", big: big) { model.start("mystery") } art: { Sign(text: "x = ?", size: s) }
            } else { GameTile(color: Tone.cream, name: "Warm-up", done: h.warm, big: big) { model.start("warm") } art: { SignIcon(name: "sun.max.fill", size: s * 0.9) } }
        }.frame(height: big ? 117 : f.low ? 70 : 92)
    }

    // MARK: the world behind it

    private func backdrop(_ g: GeometryProxy, _ m: [String: Anchor<CGRect>]) -> some View {
        let W = g.size.width, H = g.size.height
        return ZStack {
            if let a = m["title"], let b = m["deck"] {
                let t = g[a], d = g[b], p = plan(W, H, t, d, m["strip"].map { g[$0] })
                if palette.picture {
                    ThemeBackground()
                    LinearGradient(stops: [.init(color: palette.bg.opacity(0.6), location: 0), .init(color: palette.bg.opacity(0), location: 0.3), .init(color: palette.bg.opacity(0), location: max(0.35, d.minY / H - 0.2)), .init(color: palette.bg.opacity(0.88), location: min(0.96, d.minY / H + 0.05)), .init(color: palette.bg, location: 1)], startPoint: .top, endPoint: .bottom)
                } else if let k = p.0 { k.base; WorldPicture(d: k) } else { palette.bg }
                if !model.prefs.simple, let s = p.1 { SceneAtom(look: model.look, size: s.size, turn: s.rot, part: .init(enter: "arrive", mood: AtomActor.mood(model.home?.streak ?? 0))).position(x: s.x, y: s.y) }
            } else { palette.bg }
        }.frame(width: W, height: H)
    }
    /// Fits the unit's picture between the title and the buttons.
    private func plan(_ W: CGFloat, _ H: CGFloat, _ t: CGRect, _ d: CGRect, _ strip: CGRect?) -> (Sketch?, Sketch.Spot?) {
        let wide = W > 700 && W > H, top = t.maxY + 4, ground = d.minY - (wide ? 40 : 22), room = max(60, ground - top), ww = d.width + 32, x0 = d.minX - 16
        var b = Worlds.Box(); b.w = W; b.h = H; b.top = top; b.ground = ground
        if wide { b.tx = W * 0.55; b.ty = 0; b.fx = x0 + ww * 0.7; b.fy = ground * 0.52; b.s = min(W * 0.36, ground * 0.74)
        } else { b.ph = true; b.tx = t.maxX + 10; b.ty = t.minY; b.fx = x0 + ww * 0.66; b.fy = top + room * 0.5; b.s = max(90, min(ww * 0.62, room * 0.92)) }
        guard let k = Worlds.scene(world, b, palette) else { return (nil, nil) }
        guard var a = k.atom else { return (k, nil) }
        let z: Double = max(74, a.size), floor = Double(ground) + 14, right = Double(d.maxX) + 16 - z * 0.5
        a.size = z; a.y = min(a.y, floor)
        if let r = strip, a.x - z * 0.55 < Double(r.maxX) { a.y = min(a.y, Double(r.minY) - z * 0.5) }
        a.y = max(z * 0.6, a.y); a.x = max(z * 0.5, min(right, a.x))
        return (k, a)
    }
}

/// The big button's edge and how it goes down.
struct Slab: ButtonStyle {
    var radius: CGFloat = 26
    @Environment(\.palette) private var palette
    func makeBody(configuration: Configuration) -> some View {
        let face = RoundedRectangle(cornerRadius: radius, style: .continuous), down = configuration.isPressed
        configuration.label.foregroundStyle(palette.btnInk).background(palette.btn, in: face).offset(y: down ? 4 : 0).padding(.bottom, 5)
            .background { face.fill(palette.btnEdge).padding(.top, 10) }.animation(down ? nil : .easeOut(duration: 0.14), value: down).contentShape(face)
    }
}

/// The streak's fire.
struct Flame: View {
    var size: CGFloat = 22
    var body: some View {
        ZStack(alignment: .bottom) { Image(systemName: "flame.fill").font(.system(size: size, weight: .bold)).foregroundStyle(Color(hex: "#ff8a2b")); Image(systemName: "flame.fill").font(.system(size: size * 0.5, weight: .bold)).foregroundStyle(Color(hex: "#ffe08a")).padding(.bottom, size * 0.07) }.accessibilityHidden(true)
    }
}

// MARK: - Today

struct TodaySheet: View {
    @Binding var then: (() -> Void)?
    @Binding var season: Bool
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 14) {
            HStack { Tx("Today").font(.big(30)); Spacer(); CloseButton { dismiss() } }.padding(.top, 18)
            if let h = model.home {
                ScrollView {
                    VStack(spacing: 12) {
                        MissionCard(today: h.missions.map { ($0.text, $0.have, $0.of) }, week: (h.weekly.text, h.weekly.have, h.weekly.of), snug: false)
                        HStack(spacing: 10) {
                            GameTile(color: Tone.gold, name: "Warm-up", sub: h.warm ? "Done today" : "3 quick ones", done: h.warm) { go { model.start("warm") } } art: { SignIcon(name: "sun.max.fill") }
                            if h.mistakes > 0 { GameTile(color: Tone.peach, name: "Fix mistakes", sub: "\(h.mistakes) waiting") { go { model.start("mist") } } art: { SignIcon(name: "wrench.and.screwdriver.fill", size: 22) }
                            } else { GameTile(color: Tone.mint, name: "Mix it all", sub: h.canReview ? "Old topics, fast" : "After 10 right") { if h.canReview { go { model.start("review") } } else { model.say("Get 10 right first") } } art: { SignIcon(name: "arrow.triangle.2.circlepath") } }
                        }.frame(height: 112)
                        if h.ftest.ready { Button { go { model.practiceTest() } } label: { TestBar(t: h.ftest) }.buttonStyle(Press()) }
                        Button { go { season = true } } label: { SeasonBar(s: h.season, p: h.pass) }.buttonStyle(Press())
                    }.padding(.bottom, 20)
                }.scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
            }
        }
        .padding(.horizontal, 18).frame(maxHeight: .infinity, alignment: .top).background(palette.bg.ignoresSafeArea())
        .presentationDetents([.height(model.home?.ftest.ready == true ? 676 : 590), .large]).presentationCornerRadius(30)
    }
    private func go(_ f: @escaping () -> Void) { then = f; dismiss() }
}

/// The Practice Test in one line: everything the class has had, with no points on it.
struct TestBar: View {
    let t: HomeInfo.FullTest
    @Environment(\.palette) private var palette
    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: "checklist").font(.system(size: 21, weight: .black)).foregroundStyle(palette.btnInk).frame(width: 48, height: 48).background(palette.btn, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 2) { Tx(t.going ? "Finish the practice test" : "Practice test").font(.a(17, 800)).lineLimit(1).minimumScaleFactor(0.8); Tx(t.sub).font(.a(14, 550)).foregroundStyle(palette.muted).lineLimit(1) }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .black)).foregroundStyle(palette.muted)
        }.padding(12).background(palette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous)).contentShape(Rectangle())
    }
}

struct CloseButton: View {
    let go: () -> Void
    @Environment(\.palette) private var palette
    var body: some View { Button(action: go) { Image(systemName: "xmark").font(.system(size: 17, weight: .black)).frame(width: 46, height: 46).background(palette.surface, in: Circle()).contentShape(Circle()) }.buttonStyle(Press()).foregroundStyle(palette.ink).accessibilityLabel(L("Close")) }
}

/// The season pass in one line, and the holiday pass when one is on.
struct SeasonBar: View {
    let s: HomeInfo.Season
    var p: HomeInfo.Pass?
    @Environment(\.palette) private var palette
    var body: some View {
        HStack(spacing: 13) {
            Text("\(s.level)").font(.a(20, 900)).foregroundStyle(.white).frame(width: 48, height: 48).background(Color(hex: s.color), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 7) { Tx(s.name).font(.a(17, 800)).lineLimit(1); Meter(value: s.level >= 100 ? 1 : s.xp / max(1, s.need)) }
            if let p { HStack(spacing: 5) { EventMark(id: p.id, size: 28); Text("\(p.have)/\(p.of)").font(.a(14, 800)).monospacedDigit() }.accessibilityLabel(L("\(p.name): \(p.have) of \(p.of)")) }
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .black)).foregroundStyle(palette.muted)
        }.padding(12).background(palette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous)).contentShape(Rectangle()).accessibilityElement(children: .ignore).accessibilityLabel(L("Season \(s.name), level \(s.level)")).accessibilityAddTraits(.isButton)
    }
}

// MARK: - Map

struct MapView: View {
    @EnvironmentObject private var model: AppModel
    @State private var path: [Double] = []
    @State private var hon = false
    @State private var closed: MathUnit?
    private var honors: Bool { model.prefs.honors == true }
    private static let sky = Color(hex: "#0c0f33"), dark = Color(hex: "#160b2e")

    private struct Plan { var rows: [Worlds.Row]; var total: CGFloat; var head: CGFloat }
    private func plan(_ s: CGSize) -> Plan {
        let up = hon && honors, mine = model.units.filter { $0.honors == up }, spot = model.home?.world ?? 1
        let cur = (spot > 10) == up ? spot : (mine.first { $0.mastered < $0.topics.count } ?? mine.first)?.n ?? 1, list = mine.reversed().map(\.n), low = s.height < 620, head: CGFloat = low ? 74 : 94
        let parts = CGFloat(list.count) + (list.contains(cur) ? 1.9 : 0), one = max(37, (s.height - head) / max(1, parts))
        var y = head, rows: [Worlds.Row] = []
        for n in list { let h = n == cur ? one * 2.9 : one; rows.append(.init(n: n, y: y, h: h, cur: n == cur)); y += h }
        return Plan(rows: rows, total: y, head: head)
    }

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { g in
                let p = plan(g.size)
                if p.total > g.size.height + 1 { ScrollView { map(p, g) }.scrollIndicators(.hidden).scrollClipDisabled() } else { map(p, g) }
            }
            .background { Self.sky.ignoresSafeArea() }.foregroundStyle(.white).toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Double.self) { UnitView(n: $0) }
            .onAppear { if let w = model.home?.world, honors { hon = w > 10 } }
            .sheet(item: $closed) { u in LockedUnit(u: u) { s in path = [s.unit] }.environmentObject(model) }
            #if DEBUG
            .onAppear { if Demo.open == "honors" { Demo.open = ""; hon = true }; if Demo.open == "volume" { Demo.open = ""; closed = model.unit(10) }; if Demo.open.hasPrefix("unit") { let n = Double(Demo.open.dropFirst(4)) ?? 4; Demo.open = ""; path = [n] } }
            #endif
        }
    }

    @ViewBuilder private var mapPill: some View {
        if let t = model.home?.ftest, t.ready { Button(L(t.going ? "Finish the test" : "Practice test")) { model.practiceTest() } } else { Button(L("Mix it all")) { if model.home?.canReview == true { model.start("review") } else { model.say("Get 10 right first") } } }
    }
    private func map(_ p: Plan, _ g: GeometryProxy) -> some View {
        let e = g.safeAreaInsets, W = g.size.width + e.leading + e.trailing, H = p.total + e.top + e.bottom + 40
        let d = Worlds.map(W.rounded(), H.rounded(), p.rows.map { var r = $0; r.y = (r.y + e.top).rounded(); r.h = r.h.rounded(.up); return r })
        return ZStack(alignment: .topLeading) {
            if let d {
                WorldPicture(d: d).frame(width: W, height: H).offset(x: -e.leading, y: -e.top)
                if !model.prefs.simple, let a = d.atom {
                    let z = CGFloat(a.size), x = min(CGFloat(a.x) - e.leading, g.size.width - z * 0.5), y = CGFloat(a.y) - e.top
                    SceneAtom(look: model.look, size: z, turn: a.rot, part: .init(taps: false)).position(x: x, y: y).frame(width: g.size.width, height: p.total).allowsHitTesting(false)
                }
            }
            VStack(spacing: 0) {
                HStack(spacing: 8) { if honors { half("Grade 8", false); half("Honors", true) } else { Tx("Map").font(.big(40)) }; Spacer(minLength: 0); mapPill.buttonStyle(Pill(fill: Color(hex: "#262c70"), ink: .white)) }
                    .pageSides().frame(height: 60).frame(height: p.head, alignment: .top)
                ForEach(p.rows, id: \.n) { r in row(r) }
            }.frame(width: g.size.width)
        }.frame(width: g.size.width, height: p.total, alignment: .topLeading)
    }

    private func half(_ name: String, _ h: Bool) -> some View {
        Button { withAnimation(.snappy(duration: 0.25)) { hon = h } } label: { Tx(name).font(.a(15, 800)).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(hon == h ? Self.dark : .white).padding(.horizontal, 14).frame(height: 44).background(hon == h ? .white : Color(hex: "#262c70"), in: Capsule()).contentShape(Capsule()) }
            .buttonStyle(Press()).accessibilityAddTraits(hon == h ? .isSelected : [])
    }
    @ViewBuilder private func row(_ r: Worlds.Row) -> some View {
        if let u = model.unit(r.n) {
            let w = Worlds.all[r.n] ?? Worlds.first
            Button { if u.open == false { closed = u } else { path.append(r.n) } } label: {
                Group { if r.cur { here(u, w, r.h) } else { line(u, w) } }.pageSides().frame(maxWidth: .infinity, alignment: .leading).frame(height: r.h).contentShape(Rectangle())
            }.buttonStyle(RowPress()).foregroundStyle(r.n <= 5 && !r.cur ? Self.dark : .white)
                .accessibilityElement(children: .ignore).accessibilityLabel(L("\(u.label), \(w.long). \(u.open == false ? "Locked" : u.passed ? "Test passed" : "\(u.mastered) of \(u.topics.count) cleared")\(r.cur ? ". You are here" : "")")).accessibilityAddTraits(.isButton)
        }
    }
    private func line(_ u: MathUnit, _ w: World) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: u.number).font(.a(u.number.count < 3 ? 22 : 19, 900)).frame(width: 40, alignment: .leading)
            Tx(w.long).font(.a(17, 700)).lineLimit(1)
            if u.open == false { Image(systemName: "lock.fill").font(.system(size: 15, weight: .black)) } else if u.passed { Done(size: 20, tick: u.perfect ? Tone.gold : .white, disk: Self.dark) } else if u.flags > 0 { Tx("\(u.flags) to review").font(.a(14, 700)) } else if u.mastered > 0 { Tx("\(u.mastered) of \(u.topics.count)").font(.a(14, 700)) }
            Spacer(minLength: 0)
        }.padding(.leading, 4)
    }
    private func here(_ u: MathUnit, _ w: World, _ h: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Spacer(minLength: 0)
            Text(verbatim: u.number).font(.big(h < 118 ? 32 : 46)); Tx(w.name).font(.a(h < 118 ? 21 : 25, 900, 104)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: u.n == 11 ? 134 : .infinity, alignment: .leading); Tx("\(u.mastered) of \(u.topics.count) cleared").font(.a(15, 700))
        }.padding(.leading, 4).padding(.bottom, 12).shadow(color: .black.opacity(0.25), radius: 5)
    }
    private struct RowPress: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.background(.white.opacity(configuration.isPressed ? 0.14 : 0)).animation(configuration.isPressed ? nil : .easeOut(duration: 0.25), value: configuration.isPressed) } }
}

// MARK: - A unit

struct UnitView: View {
    let n: Double
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let p = model.palette(scheme, at: n)
        if let u = model.unit(n) { UnitPage(u: u).environment(\.palette, p).tint(p.accent).foregroundStyle(p.ink).navigationBarTitleDisplayMode(.inline).toolbarBackground(.hidden, for: .navigationBar) }
    }
}

struct UnitPage: View {
    let u: MathUnit
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    private var place: World { Worlds.all[u.n] ?? Worlds.first }
    private var next: String { u.topics.first { !$0.mastered }?.id ?? "" }

    var body: some View {
        GeometryReader { g in
            let f = Fit(g.size), cols = f.wide ? (u.topics.count > 8 ? 5 : 4) : f.big && u.topics.count > 10 ? 3 : 2, rows = (u.topics.count + cols - 1) / cols
            let head: CGFloat = f.low ? 58 : f.big || f.wide ? 108 : 88, free = g.size.height - head - 78 - CGFloat(rows - 1) * 10, tall = free / CGFloat(max(1, rows))
            VStack(alignment: .leading, spacing: 0) {
                top(f).frame(height: head, alignment: .top)
                Group { if tall < 64 { ScrollView { grid(cols, 84).padding(.bottom, 6) }.scrollIndicators(.hidden).clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous)) } else { grid(cols, min(f.big ? 250 : f.wide ? 190 : 136, tall)) } }.placed("tops")
                Spacer(minLength: 10)
                test
            }.frame(maxHeight: .infinity, alignment: .top)
        }
        .pageSides().padding(.bottom, 8)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { model.start("practice", "mix", u.n) } label: { Tx("Mix them").font(.a(16, 800)).foregroundStyle(palette.ink) }.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(palette.night) } }
        .backgroundPreferenceValue(Places.self) { m in GeometryReader { g in backdrop(g, m["tops"].map { g[$0] }) }.ignoresSafeArea() }
    }
    private func top(_ f: Fit) -> some View {
        VStack(alignment: .leading, spacing: f.low ? 0 : 4) {
            Tx(place.name).font(.big(f.low ? 30 : f.big || f.wide ? 60 : 44)).lineLimit(1).minimumScaleFactor(0.5).padding(.leading, 2).padding(.trailing, f.wide ? 0 : u.n == 2 ? 130 : 90)
            Tx("\(u.label). \(u.mastered) of \(u.topics.count) cleared.").font(.a(16, 700)).padding(.leading, 3)
        }
    }
    private func grid(_ cols: Int, _ tall: CGFloat) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: cols), spacing: 10) { ForEach(u.topics) { t in tile(t, tall < 98, tall > 150).frame(height: tall) } }
    }
    private func tile(_ t: Topic, _ low: Bool, _ roomy: Bool) -> some View {
        let now = t.id == next && !t.flag, a: Color = t.flag || t.mastered ? palette.btnInk : now ? (palette.world == nil ? palette.bg : palette.night) : palette.ink
        let fill: Color = t.flag ? Tone.peach : t.mastered ? palette.btn : now ? palette.ink : palette.soft, b: Color = t.flag ? .white : t.mastered ? Color(hex: "#c0265c") : now ? palette.band : palette.world == nil ? palette.accent : Color(hex: "#8fe9ff")
        let ink = t.flag ? Tone.ink : a, long = low && L(t.name).count > (Lang.now.es ? 19 : 21)
        return Button { model.start("practice", t.id) } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    TopicIcon(id: t.id, a: ink, b: b, width: long ? 34 : low ? 42 : roomy ? 78 : 54); Spacer(minLength: 0)
                    if t.flag { Tx("Review").font(.a(13, 800)) } else if t.mastered { Done(size: 22, tick: palette.btn, disk: palette.btnInk) } else if now { Image(systemName: "play.fill").font(.system(size: 11, weight: .black)).foregroundStyle(.white).offset(x: 1).frame(width: 27, height: 27).background(palette.band, in: Circle()) }
                }
                Spacer(minLength: 0)
                Tx(t.name).font(.a(long ? 13.5 : roomy ? 19 : 15.5, 800)).lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: long)
                if !t.mastered, t.have > 0 { GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(ink.opacity(0.2)); Capsule().fill(ink).frame(width: max(5, g.size.width * CGFloat(t.have) / CGFloat(max(1, t.need)))) } }.frame(height: 5) }
            }.padding(.horizontal, 13).padding(.vertical, long ? 8 : 11).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).foregroundStyle(ink).background(fill, in: RoundedRectangle(cornerRadius: 20, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(TilePress()).contextMenu { Button { model.start("lesson", t.id) } label: { Label(L("Open the lesson"), systemImage: "book") } }
            .accessibilityElement(children: .ignore).accessibilityLabel(L("\(t.name), \(t.mastered ? "mastered" : t.flag ? "missed on the test" : "\(t.have) of \(t.need) right")")).accessibilityAddTraits(.isButton)
    }
    private var test: some View {
        let left = u.topics.count - u.mastered, open = u.ready && !u.wait || u.testing
        let text = u.testing ? "Finish it" : u.wait ? "Try again tomorrow" : u.perfect ? "100%" : u.passed ? "Passed, \(u.best)%" : u.ready ? "\(u.test) questions" : "\(left) topic\(left == 1 ? "" : "s") to go"
        return Button { if open { model.start("test", u.n) } else { model.say(u.wait ? "Practice today. Try again tomorrow." : "Master every topic to open the test") } } label: {
            HStack { Text(Lang.now.es ? "Examen" : "Unit test").font(.big(20)).lineLimit(1); Spacer(); Tx(text).font(.a(15, 800)) }.padding(.horizontal, 20).frame(height: 58).foregroundStyle(open ? palette.btnInk : palette.ink)
                .background { let r = RoundedRectangle(cornerRadius: 20, style: .continuous); if open { r.fill(palette.btn) } else { r.fill(palette.bg.opacity(0.5)); r.strokeBorder(palette.btn, lineWidth: 2.5) } }.contentShape(Rectangle())
        }.buttonStyle(TilePress()).accessibilityLabel(L("Unit test, \(text)"))
    }
    private func backdrop(_ g: GeometryProxy, _ tops: CGRect?) -> some View {
        let W = g.size.width, H = g.size.height, wide = W > 700 && W > H, gy = (tops?.minY ?? 200) - 8, s = wide ? min(W * 0.3, gy * 1.5) : max(110, W * 0.36)
        var b = Worlds.Box(); b.w = W; b.h = H; b.ground = gy - s * 0.16; b.tx = W * 0.6; b.fx = (tops?.maxX ?? W) + 16 - W * (wide ? 0.2 : 0.19); b.fy = gy * 0.52; b.s = s
        return ZStack {
            if palette.picture { ThemeBackground() } else if tops != nil, let k = Worlds.scene(u.n, b, palette) { k.base; WorldPicture(d: k) } else { palette.bg }
        }.frame(width: W, height: H)
    }
}

// MARK: - Games

struct GamesView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    var body: some View {
        GeometryReader { g in
            if let h = model.home {
                let f = Fit(g.size), s: CGFloat = f.low && !f.wide ? 24 : 32, gap: CGFloat = f.low ? 8 : 12
                VStack(alignment: .leading, spacing: gap) {
                    if !(f.wide && f.low) { Tx("Games").font(.big(f.low ? 32 : 40)).padding(.leading, 3).frame(height: f.low ? 46 : 58) }
                    let way = f.wide ? AnyLayout(HStackLayout(spacing: gap)) : AnyLayout(VStackLayout(spacing: gap))
                    way {
                        boss(h, f).frame(maxHeight: f.wide ? .infinity : f.big ? 300 : 190).layoutPriority(f.wide ? 0 : 1)
                        VStack(spacing: gap) {
                            HStack(spacing: gap) {
                                GameTile(color: Tone.sky, name: "Speed Run", sub: h.best > 0 ? "Best: \(h.best)" : "How many can you get?", big: true) { model.start("rapid") } art: { Sign(text: ":60", size: s) }
                                GameTile(color: Tone.cream, name: "Mystery", sub: h.mystery.isEmpty ? "One try a day" : h.mystery == "win" ? "Solved. New one tomorrow." : "New one tomorrow", done: h.mystery == "win", big: true) { model.start("mystery") } art: { Sign(text: "x = ?", size: s) }
                            }
                            HStack(spacing: gap) {
                                GameTile(color: Tone.gold, name: "Warm-up", sub: h.warm ? "Done today" : "3 quick ones", done: h.warm, big: true) { model.start("warm") } art: { SignIcon(name: "sun.max.fill", size: s * 0.95) }
                                GameTile(color: Tone.mint, name: "Mix it all", sub: h.canReview ? "Old topics, fast" : "Get 10 right first", big: true) { if h.canReview { model.start("review") } else { model.say("Get 10 right first") } } art: { SignIcon(name: "arrow.triangle.2.circlepath", size: s * 0.95) }
                            }
                            if h.mistakes > 0 { GameTile(color: Tone.pink, name: "Fix my mistakes", sub: "\(h.mistakes) waiting", big: true) { model.start("mist") } art: { SignIcon(name: "wrench.and.screwdriver.fill", size: s * 0.8) }.frame(maxHeight: f.wide ? .infinity : 118) }
                        }
                    }
                }.padding(.bottom, 12)
            }
        }.pageSides().background { ThemeBackground() }
    }
    private func boss(_ h: HomeInfo, _ f: Fit) -> some View {
        let where_ = h.boss.unit.flatMap { Worlds.all[$0]?.name }
        return Button { model.start("boss") } label: {
            VStack(alignment: .leading, spacing: 5) {
                Tx(h.boss.beat ? "Beaten this week" : "Boss of the week").font(.a(16, 800))
                Tx(h.boss.name).font(.big(f.wide && !f.low || f.big ? 44 : f.low ? 26 : 34)).lineLimit(2).minimumScaleFactor(0.6).multilineTextAlignment(.leading)
                Tx(h.boss.beat ? "New boss Monday" : where_.map { $0 + " problems" } ?? "8 problems, 3 hearts").font(.a(16, 700))
            }
            .padding(.leading, 20).padding(.vertical, 14).padding(.trailing, f.wide ? 20 : 150).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: f.wide && !f.low ? .topLeading : .leading)
            .background { RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Tone.coral).overlay(alignment: .bottomTrailing) { BossFace().frame(maxWidth: f.wide && !f.low ? 260 : f.big ? 230 : 150, maxHeight: f.wide && !f.low ? 260 : f.big ? 230 : 150).offset(x: -8, y: f.wide && !f.low ? 34 : 14) }.clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous)) }
            .foregroundStyle(Color(hex: "#1c0508")).contentShape(Rectangle())
        }.buttonStyle(TilePress()).accessibilityElement(children: .ignore).accessibilityLabel(L("Boss of the week: \(h.boss.name)\(h.boss.beat ? ", beaten" : "")")).accessibilityAddTraits(.isButton)
    }
}

// MARK: - Locker

/// Atom on his stand, and everything he can wear.
struct LockerView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var cat = "fire"
    @State private var items: [RewardItem] = []
    @State private var trying: RewardItem?
    @State private var locked: RewardItem?
    @State private var all = false
    private static let rings: [(CGFloat, Int)] = [(330, 1), (240, 2), (165, 3), (105, 4)]
    private static let cats = [("fire", "Boosters"), ("hat", "Hats"), ("face", "Faces"), ("neck", "Neck"), ("theme", "Scenes")]

    /// What he looks like on the stand: his own things, or the one being tried on.
    private var shown: Look {
        var l = model.look; guard let t = trying else { return l }
        switch cat { case "fire": l.fire = t.img.hasPrefix("bo_") ? String(t.img.dropFirst(3)) : ""; if l.fire == "classic" { l.fire = "" }; case "hat": l.hat = t.img; case "face": l.face = t.img; case "neck": l.neck = t.img; default: break }
        return l
    }
    var body: some View {
        NavigationStack {
            GeometryReader { g in
                let f = Fit(g.size)
                if f.wide {
                    HStack(spacing: 0) { VStack(spacing: 0) { top.pageSides().zIndex(1); stage.frame(maxHeight: .infinity) }.frame(width: g.size.width * 0.42); panel(f, true) }
                } else { VStack(spacing: 0) { top.pageSides().zIndex(1); stage.frame(height: max(150, min(420, g.size.height * (f.low ? 0.29 : 0.35)))); panel(f, false) } }
            }
            .background { back }.toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $all) { RewardsView() }
            .onAppear(perform: load).onChange(of: cat) { _, _ in trying = nil; load() }.onChange(of: model.look) { _, _ in load() }
            .sheet(item: $locked) { i in LockedSheet(cat: cat, item: i).presentationDetents([.height(350)]).presentationDragIndicator(.visible).themed(palette).environmentObject(model) }
            #if DEBUG
            .onAppear { if ["season", "badges", "rewards", "stats"].contains(Demo.open) { all = true } else if ["fire", "hat", "face", "neck", "theme"].contains(Demo.open) { cat = Demo.open; Demo.open = "" } }
            #endif
        }
    }
    private func load() { items = model.engine.get([RewardItem].self, "items", cat) ?? [] }
    private var top: some View {
        HStack { Tx("Locker").font(.big(40)).lineLimit(1).minimumScaleFactor(0.7).padding(.leading, 3); Spacer(); Button(L("All rewards")) { all = true }.buttonStyle(Pill()) }.frame(height: 60)
    }
    @ViewBuilder private var back: some View {
        if palette.picture || palette.world == nil { ThemeBackground() } else { palette.bg.ignoresSafeArea() }
    }
    private var stage: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height, foot = h - 34, tall = min(h * 0.86, h - 42, 330)
            ZStack {
                if palette.world != nil || !palette.picture {
                    Canvas { c, s in
                        let m = CGPoint(x: s.width / 2, y: s.height / 2 + 40), k = max(s.height - 80, 230) / 300, shades = palette.world.flatMap { Worlds.all[$0]?.sky ?? ($0 < 0 ? Worlds.page.sky : nil) }?.map { Color(hex: $0) } ?? [palette.bg, palette.surface, palette.soft, palette.hi, palette.hi]
                        for (r, n) in Self.rings { let q = r * k; c.fill(Path(ellipseIn: CGRect(x: m.x - q, y: m.y - q, width: q * 2, height: q * 2)), with: .color(shades[n])) }
                    }.padding(.top, -170).padding(.horizontal, -140).allowsHitTesting(false)
                }
                Ellipse().fill(palette.night).frame(width: min(w * 0.62, 280), height: 34).position(x: w / 2, y: foot + 8)
                Ellipse().fill(palette.band.opacity(0.85)).frame(width: min(w * 0.62, 280), height: 34).position(x: w / 2, y: foot)
                Ellipse().fill(palette.night).frame(width: min(w * 0.52, 236), height: 24).position(x: w / 2, y: foot)
                AtomView(look: shown, float: true, part: .init(life: "dress", enter: "arrive")).frame(height: tall).position(x: w / 2, y: foot - tall * 0.52)
                if let t = trying {
                    VStack(spacing: 5) {
                        Tx(t.name).font(.a(17, 900)); Tx(t.need).font(.a(13.5, 700)).multilineTextAlignment(.center).lineLimit(2)
                        if t.of > 0 { HStack(spacing: 8) { Meter(value: t.have / t.of).frame(width: 110); Tx("\(Int(t.have)) of \(Int(t.of))").font(.a(12.5, 800)).monospacedDigit() } }
                    }.padding(.horizontal, 16).padding(.vertical, 9).background(palette.night, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).frame(maxWidth: 270).position(x: w / 2, y: h - 36).transition(.opacity)
                }
            }
        }
    }
    private func chips(_ size: CGFloat, _ pad: CGFloat, _ gap: CGFloat) -> some View {
        HStack(spacing: gap) {
            ForEach(Self.cats, id: \.0) { c in
                let on = c.0 == cat
                Button { if !on { cat = c.0 } } label: { Tx(c.1).font(.a(size, 800)).lineLimit(1).fixedSize().foregroundStyle(on ? (palette.dark ? palette.night : palette.surface) : palette.ink).padding(.horizontal, pad).frame(height: 44).background(on ? palette.ink : palette.soft, in: Capsule()).contentShape(Capsule()) }.buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
            }
        }.padding(.horizontal, 14)
    }
    private func panel(_ f: Fit, _ side: Bool) -> some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) { chips(15.5, 15, 7); chips(14.5, 10.5, 5); chips(13, 7.5, 4); chips(11.5, 5, 3) }.frame(maxWidth: .infinity).padding(.vertical, 12)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: f.big ? 140 : f.wide && !f.low ? 118 : 100, maximum: 190), spacing: 10)], spacing: 10) { ForEach(items.filter(\.on) + items.filter { !$0.on }.sorted { part($0) > part($1) }) { tile($0) } }.padding(.horizontal, 16).padding(.bottom, 16)
            }.id(cat).scrollIndicators(.hidden).environment(\.patient, true)
        }
        .background { UnevenRoundedRectangle(topLeadingRadius: 28, bottomLeadingRadius: side ? 28 : 0, topTrailingRadius: side ? 0 : 28, style: .continuous).fill(palette.night).ignoresSafeArea(edges: [.bottom, .horizontal]) }
    }
    private func part(_ i: RewardItem) -> Double { i.of > 0 ? i.have / i.of : 0 }
    private func tap(_ i: RewardItem) {
        if i.on { trying = nil; if cat == "theme" { Fade.over { model.equip(cat, i.id) } } else { model.equip(cat, i.id) }
        } else if cat == "theme" { locked = i } else { withAnimation(.easeOut(duration: 0.2)) { trying = trying == i ? nil : i }; if model.prefs.haptics { Haptic.play("key") } }
    }
    private func tile(_ i: RewardItem) -> some View {
        let lit = trying == i || i.use && trying == nil
        return Button { tap(i) } label: {
            VStack(alignment: .leading, spacing: 5) {
                RewardPicture(cat: cat, id: i.id, img: i.img, colors: i.c).frame(height: 78).frame(maxWidth: .infinity).background(palette.soft.opacity(0.55)).clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous)).opacity(i.on ? 1 : 0.6)
                    .overlay(alignment: .topTrailing) { if !i.on { Image(systemName: "lock.fill").font(.system(size: 11, weight: .bold)).padding(6).background(palette.night, in: Circle()).padding(4) } }
                Tx(i.name).font(.a(13.5, 800)).lineLimit(1).minimumScaleFactor(Lang.now.es ? 0.6 : 0.75)
                Tx(i.use ? "Wearing it" : i.on ? "Yours" : i.need).font(.a(11.5, 650)).foregroundStyle(i.use ? palette.accent : palette.muted).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
            }.padding(8).frame(maxWidth: .infinity, alignment: .leading).background(palette.bg, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(lit ? palette.accent : .clear, lineWidth: 3)).contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityElement(children: .ignore).accessibilityLabel(L("\(i.name). \(i.use ? "In use" : i.on ? "Unlocked" : "Locked. " + i.need)")).accessibilityAddTraits(.isButton)
    }
}

// MARK: - Me

/// Rank, numbers, the week and the unit tests. Settings live here too.
struct MeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var s: StatsInfo?
    @State private var more = false
    @State private var settings = false
    var body: some View {
        GeometryReader { g in
            let f = Fit(g.size)
            VStack(alignment: .leading, spacing: 0) {
                if let s, let h = model.home {
                    if f.wide { HStack(alignment: .top, spacing: 18) { VStack(spacing: 14) { rank(h, f); numbers(s, h); tests }.frame(maxWidth: .infinity); WeekChart(streak: h.streak, week: s.week).frame(maxHeight: 420) }.frame(maxHeight: .infinity)
                    } else { VStack(spacing: f.low ? 10 : 16) { rank(h, f); numbers(s, h); WeekChart(streak: h.streak, week: s.week).frame(maxHeight: f.big ? 420 : 250); tests; Spacer(minLength: 0) } }
                }
            }
        }
        .pageSides().padding(.bottom, 10).background { ThemeBackground() }.navigationBarTitleDisplayMode(.inline).toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button { more = true } label: { Tx("More stats").font(.a(16, 800)) } }
            ToolbarItem(placement: .topBarTrailing) { Button { settings = true } label: { Image(systemName: "gearshape.fill") }.accessibilityLabel(L("Settings and backup")) }
        }
        .onAppear { s = Engine.math.get(StatsInfo.self, "stats") }
        .navigationDestination(isPresented: $more) { StatsView() }
        .navigationDestination(isPresented: $settings) { SettingsView() }
        #if DEBUG
        .onAppear { if Demo.after == "stats" { Demo.after = ""; more = true } else if Demo.after == "settings" { Demo.after = ""; settings = true } }
        #endif
    }
    private func rank(_ h: HomeInfo, _ f: Fit) -> some View { RankTop(rank: h.rank, img: h.img, value: h.hi > h.lo ? (h.rp - h.lo) / (h.hi - h.lo) : 1, text: h.nextRank.isEmpty ? "Top rank" : "\(Int(h.hi - h.rp)) RP to \(h.nextRank)", low: f.low) }
    private func numbers(_ s: StatsInfo, _ h: HomeInfo) -> some View {
        HStack(spacing: 10) { BigNumber(value: s.right.formatted(), text: "right answers", color: Tone.sky) { more = true }; BigNumber(value: Int(h.rp).formatted(), text: "RP earned", color: Tone.peach) { more = true } }
    }
    private var tests: some View {
        VStack(alignment: .leading, spacing: 9) {
            Tx("Unit tests passed").font(.a(18, 900, 104)); passed(model.units.filter { !$0.honors })
            if model.prefs.honors == true { Tx("Honors tests passed").font(.a(18, 900, 104)); passed(model.units.filter(\.honors)) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func passed(_ list: [MathUnit]) -> some View {
        let row = model.prefs.honors == true ? Array(repeating: GridItem(.flexible(), spacing: 5), count: 11) : [GridItem(.adaptive(minimum: 42, maximum: 60), spacing: 8)]
        return LazyVGrid(columns: row, alignment: .leading, spacing: 8) {
                ForEach(list) { u in
                    Text(verbatim: u.number).font(.a(u.number.count < 3 ? 17 : 14, 900)).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(u.passed ? (u.n <= 5 ? Tone.ink : .white) : palette.muted).frame(maxWidth: .infinity, minHeight: 42)
                        .background(u.passed ? Color(hex: Worlds.all[u.n]?.band ?? u.color) : palette.soft.opacity(0.8), in: RoundedRectangle(cornerRadius: 13, style: .continuous)).overlay(alignment: .topTrailing) { if u.perfect { Image(systemName: "star.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(Tone.gold).offset(x: 4, y: -4) } }
                        .accessibilityLabel(L("\(u.label) \(u.passed ? u.perfect ? "passed with 100 percent" : "passed" : "not yet")"))
                }
            }
    }
}

/// The rank, big, with how far the next one is.
struct RankTop: View {
    let rank: String, img: String, value: Double, text: String, low: Bool
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 9) { Tx(rank).font(.big(low ? 32 : 42)).lineLimit(2).minimumScaleFactor(0.5).multilineTextAlignment(.leading); Meter(value: value, tall: 11); Tx(text).font(.a(16, 700)).lineLimit(1).minimumScaleFactor(0.7) }
            Spacer(minLength: 0); ArtImage(name: img).frame(width: low ? 92 : 132, height: low ? 92 : 132)
        }
    }
}
struct BigNumber: View {
    let value: String, text: String, color: Color, go: () -> Void
    var body: some View {
        Button(action: go) {
            VStack(alignment: .leading, spacing: 1) { Tx(value).font(.big(36)).lineLimit(1).minimumScaleFactor(0.5); Tx(text).font(.a(15, 800)) }
                .padding(.horizontal, 16).padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(Tone.ink).background(color, in: RoundedRectangle(cornerRadius: 22, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(TilePress()).accessibilityElement(children: .combine)
    }
}
/// The last seven days as fat bars.
struct WeekChart: View {
    let streak: Int, week: [StatsInfo.Day]
    private func short(_ n: Int) -> String { n >= 10_000 ? "\(n / 1000)k" : n >= 1000 ? String(format: "%.1fk", Double(n) / 1000) : "\(n)" }
    var body: some View {
        let top = CGFloat(max(8, week.map(\.n).max() ?? 0)), sum = week.map(\.n).reduce(0, +)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) { Tx(streak > 0 ? "\(streak) day\(streak == 1 ? "" : "s") in a row" : "This week").font(.a(20, 900, 106)).lineLimit(1).minimumScaleFactor(0.7); Spacer(minLength: 6); Tx("\(sum.formatted()) this week").font(.a(14.5, 800)) }
            GeometryReader { g in
                HStack(alignment: .bottom, spacing: 9) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, d in
                        VStack(spacing: 5) {
                            Tx(d.n > 0 ? short(d.n) : " ").font(.a(12.5, 800)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Tone.ink.opacity(d.n > 0 ? 1 : 0.2)).frame(height: max(5, (g.size.height - 46) * CGFloat(d.n) / top))
                            Tx(d.d).font(.a(14, 800))
                        }.frame(maxWidth: .infinity).accessibilityElement(children: .ignore).accessibilityLabel(L("\(d.d): \(d.n)"))
                    }
                }.frame(maxHeight: .infinity, alignment: .bottom)
            }.frame(minHeight: 90)
        }.padding(16).foregroundStyle(Tone.ink).background(Tone.gold, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}
