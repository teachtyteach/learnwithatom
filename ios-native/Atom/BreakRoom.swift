import SwiftUI

// The Break room: word games, quiet scenes, and Wrapped. Ranks and unlocks come from Atom Reading's own code.

struct FunInfo: Decodable {
    struct Game: Decodable, Identifiable, Hashable { var id: String; var name: String; var sub: String; var need: String; var best: Int; var of: Int }
    struct Spot: Decodable, Identifiable, Hashable { var id: String; var name: String; var need: String }
    var day: Int; var goal: Int; var book: String; var need: String; var wrapNeed: String; var games: [Game]; var calm: [Spot]
    var ready: Bool { need.isEmpty && day >= goal }
}
struct FunNews: Decodable { var toasts: [String]; var celeb: Celebration? }

struct BreakView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var info: FunInfo?
    @State private var game: FunInfo.Game?
    @State private var spot: FunInfo.Spot?
    @State private var story = false
    private let icons = ["scramble": "shuffle", "missing": "character.cursor.ibeam", "match": "square.grid.2x2.fill"]

    var body: some View {
        ZStack {
            ThemeBackground()
            if let info {
                ViewThatFits(in: .vertical) {
                    page(info, false).frame(maxHeight: .infinity, alignment: .top)
                    page(info, true, 80).frame(maxHeight: .infinity, alignment: .top)
                    page(info, true).frame(maxHeight: .infinity, alignment: .top)
                    ScrollView { page(info, false) }.scrollIndicators(.hidden)
                }.frame(maxWidth: 760)
            }
        }
        .navigationTitle("Break room").navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
        .fullScreenCover(item: $game, onDismiss: load) { g in ArcadeScreen(game: g, book: info?.book ?? "").themed(palette).environmentObject(model) }
        .fullScreenCover(item: $spot) { s in CalmScreen(spot: s) }
        .fullScreenCover(isPresented: $story) { WrappedScreen().environmentObject(model) }
        #if DEBUG
        .task {
            load(); let want = Demo.open; Demo.open = ""
            if let g = info?.games.first(where: { "arc-" + $0.id == want }) { game = g }
            if let s = info?.calm.first(where: { "calm-" + $0.id == want }) { spot = s }
            if want.hasPrefix("wrap") { Demo.open = want; story = true }
        }
        #endif
    }
    private func load() { info = Engine.read.get(FunInfo.self, "fun") }

    private func page(_ f: FunInfo, _ snug: Bool, _ calmHigh: CGFloat = 54) -> some View {
        VStack(spacing: snug ? 8 : 12) {
            arcade(f, snug)
            Card(padding: snug ? 10 : 14) {
                VStack(alignment: .leading, spacing: snug ? 7 : 10) {
                    HStack { Text("Calm corner").font(.headline); Spacer(); Text("Always open").font(.footnote).foregroundStyle(palette.muted) }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: snug ? 7 : 10) { ForEach(f.calm) { s in calm(s, snug ? calmHigh : 92) } }
                }
            }
            wrapped(f, snug)
        }.pageSides().padding(.vertical, snug ? 2 : 6)
    }

    private func arcade(_ f: FunInfo, _ snug: Bool) -> some View {
        Card(padding: snug ? 10 : 14) {
            VStack(alignment: .leading, spacing: snug ? 6 : 10) {
                HStack { Text("Arcade").font(.headline); Spacer(); Text(status(f)).font(.footnote.monospacedDigit()).foregroundStyle(f.ready ? palette.good : palette.muted) }
                if f.need.isEmpty, !f.ready { Bar(value: Double(f.day) / Double(max(1, f.goal)), color: palette.flame, height: 7) }
                ForEach(f.games) { g in row(g, f, snug) }
            }
        }
    }
    private func status(_ f: FunInfo) -> String {
        if !f.need.isEmpty { return "Opens at \(f.need)" }
        return f.ready ? "Open" : "Read \((f.goal - f.day).formatted()) more words today"
    }
    private func row(_ g: FunInfo.Game, _ f: FunInfo, _ snug: Bool) -> some View {
        let on = f.ready && g.need.isEmpty
        return Button { if on { game = g } else { model.say(!g.need.isEmpty ? "\(g.name) opens at \(g.need)" : !f.need.isEmpty ? "The arcade opens at \(f.need)" : "Reach today’s goal to play") } } label: {
            HStack(spacing: 12) {
                Glyph(icon: icons[g.id] ?? "gamecontroller.fill", size: snug ? 34 : 40)
                VStack(alignment: .leading, spacing: 0) { Text(g.name).font(.subheadline.weight(.semibold)); Text(g.need.isEmpty ? g.sub : "Opens at \(g.need)").font(.caption).foregroundStyle(palette.muted) }
                Spacer(minLength: 0)
                if g.best > 0 { Text("Best \(g.best)/\(g.of)").font(.caption.monospacedDigit()).foregroundStyle(palette.muted) }
                Image(systemName: on ? "play.circle.fill" : "lock.fill").font(on ? .title2 : .footnote).foregroundStyle(on ? palette.accent : palette.muted.opacity(0.7)).frame(width: 28)
            }.opacity(on ? 1 : 0.7).contentShape(Rectangle())
        }.buttonStyle(Press())
    }
    private func calm(_ s: FunInfo.Spot, _ h: CGFloat) -> some View {
        Button { if s.need.isEmpty { spot = s } else { model.say("\(s.name) opens at \(s.need)") } } label: {
            CalmScene(kind: s.id, still: 5.2).frame(height: h).overlay { if !s.need.isEmpty { Color.black.opacity(0.45).overlay(alignment: .topTrailing) { Image(systemName: "lock.fill").font(.caption).opacity(0.85).padding(8) } } }
                .overlay(alignment: .bottomLeading) { Text(s.need.isEmpty ? s.name : s.need).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7).shadow(color: .black.opacity(0.5), radius: 3).padding(8) }
                .foregroundStyle(.white).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityLabel(s.need.isEmpty ? s.name : "\(s.name). Opens at \(s.need)")
    }
    private func wrapped(_ f: FunInfo, _ snug: Bool) -> some View {
        let c = Color(hex: model.reading?.season.color ?? "#c8281f")
        return Button { if f.wrapNeed.isEmpty { story = true } else { model.say("Wrapped opens at \(f.wrapNeed)") } } label: {
            HStack(spacing: 14) {
                Image(systemName: "gift.fill").font(.title2)
                VStack(alignment: .leading, spacing: 1) { Text("Atom Wrapped").font(.headline); Text(f.wrapNeed.isEmpty ? "Your reading story so far" : "Opens at \(f.wrapNeed)").font(.subheadline).opacity(0.85) }
                Spacer(minLength: 0); Image(systemName: f.wrapNeed.isEmpty ? "chevron.right" : "lock.fill").font(.footnote.weight(.bold)).opacity(0.8)
            }.foregroundStyle(.white).padding(.horizontal, 16).padding(.vertical, snug ? 8 : 16).background(LinearGradient(colors: [c, Color(hex: "#3a1d5c")], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 22, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(Press())
    }
}

// MARK: - Arcade

struct ArcadeScreen: View {
    let game: FunInfo.Game, book: String
    struct Round: Decodable { var word: String; var clue: String; var tiles: [String]; var gap: Int }
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Namespace private var space
    @State private var rounds: [Round] = []
    @State private var marks: [Bool] = []
    @State private var got: [Int] = []          // which letter tiles are used, in order
    @State private var picked: Int?
    @State private var result: Bool?
    @State private var shake = 0
    @State private var over = false
    @State private var best = 0
    @State private var run = 0
    private var r: Round? { marks.count < rounds.count ? rounds[marks.count] : nil }
    private var score: Int { marks.filter { $0 }.count }

    var body: some View {
        ZStack {
            ThemeBackground()
            if over { end } else if let r { VStack(spacing: 0) { top; Spacer(minLength: 8); play(r); Spacer(minLength: 8); foot(r) }.padding(.horizontal, 18).padding(.vertical, 10).frame(maxWidth: 620) } else { ProgressView("Picking words…") }
        }
        .task { best = game.best; await deal() }
    }

    private var top: some View {
        HStack(spacing: 14) {
            Button { dismiss() } label: { Image(systemName: "xmark").font(.body.weight(.bold)).frame(width: 40, height: 40).background(palette.ink.opacity(0.08), in: Circle()) }.accessibilityLabel("Close")
            HStack(spacing: 5) { ForEach(rounds.indices, id: \.self) { k in Capsule().fill(color(k)).frame(height: 7) } }
            Text("\(score)").font(.title3.weight(.bold).monospacedDigit()).contentTransition(.numericText()).frame(minWidth: 28)
        }
    }
    private func color(_ k: Int) -> Color {
        if k < marks.count { return marks[k] ? palette.good : palette.bad }
        if k == marks.count { return result == nil ? palette.accent : result == true ? palette.good : palette.bad }
        return palette.ink.opacity(0.12)
    }

    private func play(_ r: Round) -> some View {
        VStack(spacing: 30) {
            VStack(spacing: 8) {
                Text(game.name).font(.subheadline.weight(.semibold)).foregroundStyle(palette.muted)
                Text(r.clue.prefix(1).uppercased() + r.clue.dropFirst()).font(.system(.title2, design: .serif, weight: .semibold)).multilineTextAlignment(.center).lineLimit(5).minimumScaleFactor(0.7)
            }
            switch game.id {
            case "scramble": scramble(r)
            case "missing": missing(r)
            default: match(r)
            }
        }.id(marks.count).transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
    }

    private func tile(_ t: String, _ fill: Color, _ ink: Color) -> some View {
        Text(t.uppercased()).font(.system(size: 24, weight: .bold, design: .rounded)).minimumScaleFactor(0.5).foregroundStyle(ink)
            .frame(maxWidth: 58).frame(height: 54).frame(maxWidth: .infinity).background(fill, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }
    private func scramble(_ r: Round) -> some View {
        VStack(spacing: 22) {
            HStack(spacing: 6) {
                ForEach(r.tiles.indices, id: \.self) { k in
                    ZStack {
                        RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(palette.ink.opacity(0.18), style: StrokeStyle(lineWidth: 2, dash: [5, 4])).frame(height: 54)
                        if k < got.count {
                            Button { if result == nil { withAnimation(.snappy(duration: 0.22)) { _ = got.remove(at: k) } } } label: { tile(r.tiles[got[k]], result == true ? palette.good : result == false ? palette.bad : palette.accent, palette.onAccent) }
                                .buttonStyle(Press()).matchedGeometryEffect(id: got[k], in: space).accessibilityLabel("\(r.tiles[got[k]]), take back")
                        }
                    }.frame(maxWidth: 58)
                }
            }.modifier(Shake(times: Double(shake)))
            HStack(spacing: 6) {
                ForEach(r.tiles.indices, id: \.self) { k in
                    ZStack {
                        Color.clear.frame(height: 54)
                        if !got.contains(k) {
                            Button { add(k, r) } label: { tile(r.tiles[k], palette.surface, palette.ink) }.buttonStyle(Press()).matchedGeometryEffect(id: k, in: space).accessibilityLabel(r.tiles[k])
                        }
                    }.frame(maxWidth: 58)
                }
            }
        }
    }
    private func add(_ k: Int, _ r: Round) {
        guard result == nil, got.count < r.tiles.count else { return }
        withAnimation(.snappy(duration: 0.22)) { got.append(k) }
        if model.prefs.haptics { Haptic.play("tick") }
        guard got.count == r.tiles.count else { return }
        if got.map({ r.tiles[$0] }).joined() == r.word { settle(true); return }
        withAnimation(.linear(duration: 0.4)) { shake += 1 }; model.sound.play("bad"); if model.prefs.haptics { Haptic.play("bad") }
        let now = run, at = marks.count
        Task { try? await Task.sleep(for: .milliseconds(650)); if run == now, marks.count == at, result == nil { withAnimation(.snappy) { got = [] } } }
    }
    private func missing(_ r: Round) -> some View {
        let letters = Array(r.word).map(String.init)
        return VStack(spacing: 26) {
            HStack(spacing: 5) {
                ForEach(letters.indices, id: \.self) { k in
                    let hole = k == r.gap, show = !hole || result != nil
                    Text(show ? letters[k].uppercased() : " ").font(.system(size: 34, weight: .bold, design: .rounded)).minimumScaleFactor(0.5).foregroundStyle(hole ? (result == true ? palette.good : palette.bad) : palette.ink)
                        .frame(maxWidth: 40).frame(height: 52).overlay(alignment: .bottom) { if hole { Capsule().fill(palette.accent).frame(height: 4) } }
                }
            }.accessibilityElement(children: .ignore).accessibilityLabel(letters.indices.map { $0 == r.gap && result == nil ? "blank" : letters[$0] }.joined(separator: " "))
            HStack(spacing: 12) { ForEach(r.tiles.indices, id: \.self) { k in Button { choose(k, letters[r.gap], r) } label: { tile(r.tiles[k], fill(k, letters[r.gap], r), text(k, letters[r.gap], r)) }.buttonStyle(Press()).disabled(result != nil).accessibilityLabel(r.tiles[k]) } }.frame(maxWidth: 320)
        }
    }
    private func match(_ r: Round) -> some View {
        VStack(spacing: 10) {
            ForEach(r.tiles.indices, id: \.self) { k in
                Button { choose(k, r.word, r) } label: { Text(r.tiles[k]).font(.system(.title3, design: .serif, weight: .semibold)).foregroundStyle(text(k, r.word, r)).frame(maxWidth: .infinity, minHeight: 56).background(fill(k, r.word, r), in: RoundedRectangle(cornerRadius: 16, style: .continuous)) }
                    .buttonStyle(Press()).disabled(result != nil)
            }
        }.frame(maxWidth: 420)
    }
    private func fill(_ k: Int, _ right: String, _ r: Round) -> Color { result == nil ? palette.surface : r.tiles[k] == right ? palette.good : k == picked ? palette.bad : palette.surface }
    private func text(_ k: Int, _ right: String, _ r: Round) -> Color { result == nil || (r.tiles[k] != right && k != picked) ? palette.ink : palette.onAccent }
    private func choose(_ k: Int, _ right: String, _ r: Round) { guard result == nil else { return }; picked = k; settle(r.tiles[k] == right) }

    private func foot(_ r: Round) -> some View {
        VStack(spacing: 10) {
            Text(verdict(r)).font(.headline).foregroundStyle(result == true ? palette.good : palette.bad)
            if result == false { Button("Next", action: next).buttonStyle(PrimaryButton()) } else { Button("Skip") { settle(false) }.buttonStyle(QuietButton()).opacity(result == nil ? 1 : 0).disabled(result != nil) }
        }.frame(maxWidth: 420)
    }
    private func verdict(_ r: Round) -> String {
        guard let ok = result else { return " " }
        return ok ? "Yes!" : "The word is “\(r.word)”."
    }
    private func settle(_ ok: Bool) {
        guard result == nil else { return }
        withAnimation(.snappy) { result = ok }
        model.sound.play(ok ? "good" : "bad"); if model.prefs.haptics { Haptic.play(ok ? "good" : "bad") }
        guard ok else { return }
        let now = run, at = marks.count
        Task { try? await Task.sleep(for: .milliseconds(750)); if run == now, marks.count == at { next() } }
    }
    private func next() {
        guard let ok = result else { return }
        withAnimation(.snappy(duration: 0.3)) { marks.append(ok); got = []; picked = nil; result = nil }
        guard marks.count >= rounds.count else { return }
        if let n = Engine.read.get(FunNews.self, "played", game.id, score) { model.news(n.toasts, nil) }
        best = max(best, score); withAnimation(.easeOut(duration: 0.3)) { over = true }
        if score == rounds.count { model.sound.play("rank"); if model.prefs.haptics { Haptic.play("rank") } }
    }

    private var end: some View {
        let perfect = score == rounds.count
        return ZStack {
            VStack(spacing: 12) {
                if model.prefs.simple { Image(systemName: "star.fill").font(.system(size: 70)).foregroundStyle(palette.flame) } else { FlightView(look: model.look).id(run).frame(width: 220, height: 220).accessibilityHidden(true) }
                Text(perfect ? "Perfect!" : "You got \(score) of \(rounds.count)").font(.system(.largeTitle, design: .serif, weight: .bold))
                Text(cheer(perfect)).foregroundStyle(palette.muted)
                VStack(spacing: 10) { Button("Play again") { Task { await deal() } }.buttonStyle(PrimaryButton()); Button("Done") { dismiss() }.buttonStyle(QuietButton()) }.frame(maxWidth: 340).padding(.top, 10)
            }.padding(24).multilineTextAlignment(.center)
            if perfect, !model.prefs.simple { ConfettiView(emoji: model.look.celeb).ignoresSafeArea() }
        }
    }
    private func cheer(_ perfect: Bool) -> String {
        if perfect { return "Every word right. Atom is impressed." }
        if best > score { return "Your best is \(best). Go again?" }
        return score > 0 ? "That’s your best so far." : "Try another round?"
    }
    private func deal() async {
        await Shelf.readyDictionary()
        var piece = ""
        if let t = Shelf.text(book)?.text { piece = Self.slice(t) }
        if piece.utf8.count < 4000 {
            let shelf = await Shelf.classLibrary()
            if let b = shelf.prefix(8).randomElement() { piece += Self.slice(b.chapters.map(\.text).joined(separator: " ")) }
        }
        let fresh = Engine.read.get([Round].self, "arcade", game.id, piece) ?? []
        run += 1; got = []; picked = nil; result = nil; marks = []; rounds = fresh; over = false
        if fresh.isEmpty { model.say("The words didn’t load. Try again."); dismiss() }
    }
    /// A random stretch, so the words change every time.
    private static func slice(_ t: String) -> String {
        let n = 60_000; guard t.utf8.count > n else { return t }
        let at = t.index(t.startIndex, offsetBy: Int.random(in: 0...max(0, t.count - n)))
        return String(t[at...].prefix(n))
    }
}

// MARK: - Calm corner

struct CalmTap { var x: Double; var y: Double; var t: Double }

/// One quiet scene. Everything is worked out from the clock, so it never drifts or stutters.
struct CalmScene: View {
    let kind: String
    var still: Double?
    var taps: [CalmTap] = []
    var start = Date()
    var body: some View {
        if let still { Canvas { c, s in Self.draw(&c, s, still, kind, [], small: true) }
        } else { TimelineView(.animation) { t in Canvas { c, s in Self.draw(&c, s, t.date.timeIntervalSince(start), kind, taps, small: false) } } }
    }

    static func breath(_ e: Double) -> (Double, String) {
        let p = e.truncatingRemainder(dividingBy: 14)
        func ease(_ x: Double) -> Double { 0.5 - 0.5 * Foundation.cos(x * Double.pi) }
        if p < 4 { return (ease(p / 4), "Breathe in") }
        if p < 8 { return (1, "Hold") }
        return (1 - ease((p - 8) / 6), "Breathe out")
    }
    private static func rnd(_ i: Int, _ k: Int) -> Double { let a: Double = Double(i) * 127.1 + Double(k) * 311.7, v: Double = Foundation.sin(a) * 43758.5453; return v - Foundation.floor(v) }
    private static func fill(_ c: GraphicsContext, _ s: CGSize, _ a: String, _ b: String) {
        c.fill(Path(CGRect(origin: .zero, size: s)), with: .linearGradient(Gradient(colors: [Color(hex: a), Color(hex: b)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: s.height)))
    }
    private static func dot(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
    private static func ring(_ c: GraphicsContext, _ x: Double, _ y: Double, _ p: Double, _ rx: Double, _ ry: Double) {
        guard p > 0, p < 1 else { return }
        let grow = 1 - (1 - p) * (1 - p), box = CGRect(x: x - rx * grow, y: y - ry * grow, width: rx * grow * 2, height: ry * grow * 2)
        c.stroke(Path(ellipseIn: box), with: .color(Color(hex: "#bfe6ff").opacity((1 - p) * 0.9)), lineWidth: 2)
    }

    static func draw(_ c: inout GraphicsContext, _ s: CGSize, _ e: Double, _ kind: String, _ taps: [CalmTap], small: Bool) {
        let w = Double(s.width), h = Double(s.height), size = small ? 0.4 : 1.0
        switch kind {
        case "snow":
            fill(c, s, "#0b1630", "#2c4270")
            for k in 0..<3 {
                var hill = Path(); let y: Double = h * (0.8 + Double(k) * 0.06), up: Double = h * (0.07 - Double(k) * 0.015)
                hill.move(to: CGPoint(x: 0, y: h))
                for n in 0...20 { let x: Double = Double(n) / 20, bend: Double = Foundation.sin(x * 4.2 + Double(k) * 2.1); hill.addLine(to: CGPoint(x: x * w, y: y - up * bend)) }
                hill.addLine(to: CGPoint(x: w, y: h)); hill.closeSubpath(); c.fill(hill, with: .color(Color(hex: ["#48618f", "#7c93bd", "#c3d2ea"][k])))
            }
            for i in 0..<(small ? 34 : 130) {
                let speed: Double = 0.035 + rnd(i, 3) * 0.05, fall: Double = rnd(i, 1) + e * speed
                let y: Double = fall.truncatingRemainder(dividingBy: 1.06) - 0.03, turn: Double = e * 0.7 + rnd(i, 4) * 6
                let x: Double = rnd(i, 0) + Foundation.sin(turn) * 0.02, big: Double = rnd(i, 2), r: Double = (1.2 + big * 3) * (small ? 0.6 : 1)
                c.fill(dot(x * w, y * h, r), with: .color(Color.white.opacity(0.45 + big * 0.5)))
            }
        case "stars":
            fill(c, s, "#03060f", "#0c1230")
            for i in 0..<(small ? 70 : 240) {
                let far: Double = rnd(i, 2) + e * 0.035, z: Double = 1 - far.truncatingRemainder(dividingBy: 1), k: Double = 0.5 / max(0.02, z)
                let dx: Double = (rnd(i, 0) - 0.5) * w * k * 1.2, dy: Double = (rnd(i, 1) - 0.5) * h * k * 1.2, x: Double = w / 2 + dx, y: Double = h / 2 + dy
                guard x > -4, x < w + 4, y > -4, y < h + 4 else { continue }
                let shine: Double = 0.65 + 0.35 * Foundation.sin(e * 2 + Double(i)), r: Double = min(3.6, 0.5 + k * 0.5) * (small ? 0.7 : 1), seen: Double = min(1, (1 - z) * 2.4)
                c.fill(dot(x, y, r), with: .color(Color.white.opacity(seen * shine)))
            }
        case "lava":
            fill(c, s, "#1a0a2a", "#2b0c3c"); c.blendMode = .plusLighter
            let hues = [0.92, 0.05, 0.78, 0.03, 0.83, 0.1]
            for i in 0..<6 {
                let p: Double = rnd(i, 5) * 6, sx: Double = Foundation.sin(e * 0.25 + p), sy: Double = Foundation.sin(e * 0.19 + p * 2)
                let x: Double = (0.5 + 0.38 * sx) * w, y: Double = (0.5 + 0.42 * sy) * h, r: Double = (0.2 + rnd(i, 6) * 0.13) * max(w, h), col = Color(hue: hues[i], saturation: 0.85, brightness: 0.95)
                c.fill(dot(x, y, r), with: .radialGradient(Gradient(colors: [col.opacity(0.8), col.opacity(0)]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r))
            }
        case "ripples":
            fill(c, s, "#0a2a3a", "#0d4457")
            let gap = 1.5, life = 4.5, now = Int(Foundation.floor(e / gap))
            for n in 0..<4 {
                let i = now - n; if i < 0 { continue }
                let p: Double = (e - Double(i) * gap) / life, x: Double = rnd(i, 7) * w, y: Double = rnd(i, 8) * h, far: Double = 210 * size
                ring(c, x, y, p, far, far); ring(c, x, y, p - 0.12, far, far)
            }
            for t in taps { let p: Double = (e - t.t) / 3.4; for n in 0..<3 { ring(c, t.x, t.y, p - Double(n) * 0.12, 250, 250) } }
        case "rain":
            fill(c, s, "#0b1220", "#1c2a44")
            var lines = Path()
            for i in 0..<(small ? 26 : 110) {
                let speed: Double = 0.75 + rnd(i, 1) * 0.6, fall: Double = rnd(i, 2) + e * speed
                let y: Double = fall.truncatingRemainder(dividingBy: 1.15) - 0.08, x: Double = rnd(i, 0) * w, l: Double = (14 + rnd(i, 3) * 20) * size
                lines.move(to: CGPoint(x: x, y: y * h)); lines.addLine(to: CGPoint(x: x - 2.5 * size, y: y * h + l))
            }
            c.stroke(lines, with: .color(Color(hex: "#aac8ff").opacity(0.5)), lineWidth: small ? 0.8 : 1.3)
            for i in 0..<(small ? 5 : 16) {
                let q: Double = e / 1.1 + rnd(i, 4), turn = Int(Foundation.floor(q)), x: Double = rnd(i + turn * 31, 5) * w, low: Double = 0.8 + rnd(i + turn * 17, 6) * 0.18
                ring(c, x, h * low, q - Double(turn), 34 * size, 9 * size)
            }
            for t in taps { ring(c, t.x, t.y, (e - t.t) / 1.4, 90, 26) }
        default:
            fill(c, s, "#0b1020", "#1a2350")
            let b = breath(small ? 3.2 : e).0, m = min(w, h), r = m * (0.15 + 0.2 * b), at = CGPoint(x: w / 2, y: h / 2)
            for k in [3, 2, 1, 0] {
                let wide: Double = Double(k) * 0.28 * (0.4 + 0.6 * b), q: Double = r * (1 + wide)
                let glow = Gradient(colors: [Color(hex: "#8cc8ff").opacity(k == 0 ? 0.95 : 0.1), Color(hex: "#5078ff").opacity(k == 0 ? 0.55 : 0.08)])
                c.fill(dot(w / 2, h / 2, q), with: .radialGradient(glow, center: at, startRadius: 0, endRadius: q))
            }
        }
    }
}

struct CalmScreen: View {
    let spot: FunInfo.Spot
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var start = Date()
    @State private var taps: [CalmTap] = []
    @State private var hint = true
    var body: some View {
        ZStack {
            CalmScene(kind: spot.id, taps: taps, start: start).ignoresSafeArea()
                .onTapGesture(coordinateSpace: .global) { p in let now = Date().timeIntervalSince(start); taps = taps.filter { now - $0.t < 4 } + [CalmTap(x: p.x, y: p.y, t: now)]; withAnimation(.easeInOut(duration: 0.5)) { hint = false } }
            if spot.id == "breathe", !model.prefs.simple {     // he fills up and lets it go with you
                GeometryReader { g in let r = min(g.size.width, g.size.height); LiveAtom(look: model.look, part: .init(life: "still", enter: "arrive", taps: false), breathing: start).frame(width: r * 0.32, height: r * 0.36).position(x: g.size.width / 2, y: g.size.height / 2) }.ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
            }
            if spot.id == "breathe" {
                TimelineView(.periodic(from: start, by: 0.25)) { t in
                    Text(CalmScene.breath(t.date.timeIntervalSince(start)).1).font(.system(.title, design: .serif, weight: .semibold)).contentTransition(.opacity).animation(.easeInOut(duration: 0.5), value: CalmScene.breath(t.date.timeIntervalSince(start)).1)
                }.frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 90).allowsHitTesting(false)
            } else if hint, spot.id == "ripples" || spot.id == "rain" {
                Text("Touch the water").font(.subheadline.weight(.semibold)).opacity(0.75).frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 60).allowsHitTesting(false)
            }
        }
        .overlay(alignment: .topLeading) { Button { dismiss() } label: { Image(systemName: "xmark").font(.body.weight(.bold)).frame(width: 42, height: 42).background(.white.opacity(0.14), in: Circle()) }.padding(16).accessibilityLabel("Close") }
        .foregroundStyle(.white).background(Color(hex: "#0b1020").ignoresSafeArea()).statusBarHidden().persistentSystemOverlays(.hidden).preferredColorScheme(.dark)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }.onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

// MARK: - Wrapped

struct WrapInfo: Decodable {
    struct Slide: Decodable { var top: String; var big: String; var sub: String }
    var empty: Bool; var slides: [Slide]; var color: String; var when: String; var name: String; var words: String; var time: String; var days: String; var run: String; var book: String
}

/// The story of a season: tap to go on, tap the left side to go back. The last page is a card to save or send.
struct WrappedScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var info: WrapInfo?
    @State private var at = 0
    @State private var all = false
    @State private var card: Image?
    private var count: Int { (info?.slides.count ?? 0) + (info?.empty == false ? 1 : 0) }

    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(colors: [Color(hex: info?.color ?? "#c8281f"), Color(hex: "#3a1d5c"), Color(hex: "#0d0d12")], startPoint: UnitPoint(x: Double(at % 3) * 0.5, y: 0), endPoint: UnitPoint(x: 1 - Double(at % 3) * 0.5, y: 1)).ignoresSafeArea().animation(.easeInOut(duration: 0.6), value: at)
                Color.clear.contentShape(Rectangle()).onTapGesture(coordinateSpace: .local) { p in move(p.x < g.size.width * 0.3 ? -1 : 1) }
                VStack(spacing: 12) {
                    HStack(spacing: 5) { ForEach(0..<max(1, count), id: \.self) { k in Capsule().fill(.white.opacity(k <= at ? 0.95 : 0.28)).frame(height: 4) } }.animation(.easeOut(duration: 0.2), value: at).accessibilityHidden(true)
                    HStack {
                        Menu { Button("This season") { all = false; load() }; Button("All time") { all = true; load() } } label: { HStack(spacing: 5) { Text(all ? "All time" : "This season").font(.subheadline.weight(.semibold)); Image(systemName: "chevron.down").font(.caption.weight(.bold)) }.padding(.horizontal, 14).frame(height: 38).background(.white.opacity(0.16), in: Capsule()) }
                        Spacer()
                        Button { dismiss() } label: { Image(systemName: "xmark").font(.body.weight(.bold)).frame(width: 38, height: 38).background(.white.opacity(0.16), in: Circle()) }.accessibilityLabel("Close")
                    }
                    if let info { if at < info.slides.count { slide(info.slides[at], g.size) } else { last(info, g.size) } }
                }.padding(.horizontal, 20).padding(.vertical, 10).frame(maxWidth: 640)
            }
        }
        .foregroundStyle(.white).preferredColorScheme(.dark).onAppear(perform: load)
        .accessibilityAction(named: "Next") { move(1) }.accessibilityAction(named: "Back") { move(-1) }
    }

    private func slide(_ s: WrapInfo.Slide, _ size: CGSize) -> some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)
            Text(s.top).font(.title3.weight(.semibold)).opacity(0.85)
            if !s.big.isEmpty { Text(s.big).font(.system(size: s.big.count > 9 ? 52 : 82, weight: .bold, design: .serif)).lineLimit(3).minimumScaleFactor(0.4) }
            Text(s.sub).font(.title3).opacity(0.85)
            Spacer(minLength: 0)
            AtomView(look: model.look, float: !model.prefs.simple, part: .init(enter: "arrive", mood: "happy", taps: false), beat: at).frame(height: min(180, size.height * 0.24))
            Text(at == 0 && count > 1 ? "Tap to keep going" : " ").font(.footnote.weight(.semibold)).opacity(0.7).padding(.top, 6)
        }
        .multilineTextAlignment(.center).frame(maxWidth: .infinity).allowsHitTesting(false)
        .id("\(at)\(all)").transition(.asymmetric(insertion: .scale(scale: 0.92).combined(with: .opacity), removal: .opacity)).accessibilityElement(children: .combine)
    }
    private func last(_ i: WrapInfo, _ size: CGSize) -> some View {
        let k = min(1, (size.width - 40) / 360, (size.height - 210) / 450)
        return VStack(spacing: 18) {
            Spacer(minLength: 0)
            WrapCard(i: i, look: model.look).scaleEffect(k).frame(width: 360 * k, height: 450 * k).shadow(color: .black.opacity(0.35), radius: 18, y: 8).allowsHitTesting(false)
            if let card { ShareLink(item: card, preview: SharePreview(i.name, image: card)) { Label("Save or send", systemImage: "square.and.arrow.up").font(.body.weight(.bold)).foregroundStyle(Color(hex: "#1b2550")).frame(maxWidth: 300, minHeight: 50).background(.white, in: Capsule()) } }
            Spacer(minLength: 0)
        }
        .id("card\(all)").transition(.scale(scale: 0.92).combined(with: .opacity))
        .onAppear { let r = ImageRenderer(content: WrapCard(i: i, look: model.look)); r.scale = 3; if let u = r.uiImage { card = Image(uiImage: u) } }
    }
    private func move(_ d: Int) { let n = at + d; guard n >= 0, n < count else { return }; if model.prefs.haptics { Haptic.play("tick") }; withAnimation(.easeOut(duration: 0.3)) { at = n } }
    private func load() {
        info = Engine.read.get(WrapInfo.self, "wrapped", all ? "all" : "season"); card = nil; at = 0
        #if DEBUG
        if Demo.open == "wrapcard" { at = max(0, count - 1) }; Demo.open = ""
        #endif
    }
}

struct WrapCard: View {
    let i: WrapInfo, look: Look
    var body: some View {
        VStack(spacing: 0) {
            Text(i.name).font(.system(size: 28, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.6)
            Text(i.when).font(.system(size: 15, weight: .medium)).opacity(0.8).padding(.top, 3)
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: 0) { num(i.words, "words"); num(i.time, "reading") }
            HStack(alignment: .top, spacing: 0) { num(i.days, "days read"); num(i.run, "day streak") }.padding(.top, 18)
            Spacer(minLength: 0)
            if !i.book.isEmpty { VStack(spacing: 3) { Text("Top book").font(.system(size: 14, weight: .medium)).opacity(0.8); Text(i.book).font(.system(size: 20, weight: .bold, design: .serif)).lineLimit(2).minimumScaleFactor(0.7) } }
            HStack(spacing: 8) { AtomView(look: look).frame(width: 46, height: 50); Text("Atom Reading").font(.system(size: 15, weight: .semibold)).opacity(0.9) }.padding(.top, 12)
        }
        .multilineTextAlignment(.center).foregroundStyle(.white).padding(.horizontal, 22).padding(.vertical, 26).frame(width: 360, height: 450)
        .background(LinearGradient(colors: [Color(hex: i.color), Color(hex: "#3a1d5c"), Color(hex: "#14101f")], startPoint: .topLeading, endPoint: .bottomTrailing)).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
    private func num(_ v: String, _ t: String) -> some View { VStack(spacing: 1) { Text(v).font(.system(size: v.count > 7 ? 28 : 36, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.6).frame(height: 44); Text(t).font(.system(size: 15, weight: .medium)).opacity(0.8) }.frame(maxWidth: .infinity) }
}
