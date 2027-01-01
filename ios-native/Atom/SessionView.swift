import SwiftUI

/// Runs a whole practice session: questions, lessons, tests, games and their results.
struct SessionScreen: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        ZStack {
            ThemeBackground()
            if let s = model.session ?? model.lastSession {      // stays while the screen slides away
                switch s.screen {
                case "lesson": if let l = s.lesson { LessonScreen(lesson: l) }
                case "count": CountdownView()
                case "result": if let r = s.result { ResultScreen(r: r).transition(.scale(scale: 0.96).combined(with: .opacity)) }
                default:
                    QuestionScreen(s: s)
                }
            }
        }
        .animation(.snappy(duration: 0.28), value: (model.session ?? model.lastSession)?.screen)
        .overlay(alignment: .top) { ToastView(notes: model.notes, look: model.look, under: 58) }
        .overlay { ZStack { if let c = model.celebration { CelebrationView(c: c).transition(.opacity) } }.animation(.easeOut(duration: 0.25), value: model.celebration) }
    }
}

private struct CountdownView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var n = 3
    var body: some View {
        VStack(spacing: 14) {
            Tx("Speed Run").font(.a(17, 800)).foregroundStyle(palette.muted)
            Text("\(n)").font(.a(130, 900)).foregroundStyle(palette.accent).contentTransition(.numericText(countsDown: true))
            Tx("60 seconds. One try each.").font(.a(20, 550))
            Button(L("Cancel")) { model.leave() }.padding(.top, 10)
        }
        .task {
            for k in [2, 1] { try? await Task.sleep(for: .seconds(0.8)); if Task.isCancelled { return }; withAnimation(.snappy) { n = k }; model.sound.play("tick") }
            try? await Task.sleep(for: .seconds(0.8)); if !Task.isCancelled { model.call("begin") }
        }
    }
}

struct QuestionScreen: View {
    let s: SessionView
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var a = ""
    @State private var b = ""
    @State private var second = false
    @State private var picked: Int?
    @State private var picks: Set<Int> = []       // Select ALL
    @State private var crossed: Set<Int> = []
    @State private var word: WordInfo?
    @State private var tools = false
    @State private var asking = false
    @State private var shake = 0.0
    @State private var vals: [String] = []
    @State private var at = 0
    @State private var spots: [CGPoint] = []
    @State private var tool = ""                  // "calc" or "pad", up over the bottom of the screen
    @StateObject private var paper = PadBox()
    @Environment(\.horizontalSizeClass) private var width

    private var q: Question { s.q ?? Question(ask: "", askES: "", eq: "", eq2: "", vis: "", type: "num", fmt: "", choices: [], choicesES: [], topic: "", right: -1, show: "") }
    private var done: Bool { s.done ?? false }
    private var multi: Bool { q.type == "multi" }
    private var typed: Bool { q.type != "choice" && !multi }
    private var game: Bool { s.mode == "rapid" || s.mode == "boss" }
    private var tests: Bool { ["test", "pre", "warm"].contains(s.mode ?? "") }

    var body: some View {
        GeometryReader { g in
            let wide = g.size.width > 700 && g.size.width > g.size.height
            let snug = g.size.height < 700      // iPhone SE and a closed iPhone Duo
            let large = !wide && g.size.width > 700 && g.size.height > 880      // an iPad held upright
            VStack(spacing: snug ? 8 : 10) {
                header
                if wide {
                    // an open iPhone Duo or a wide iPad: the problem is on the left, and everything you do about it is on the right
                    let side = min(430, g.size.width * 0.44)
                    HStack(alignment: .top, spacing: 14) {
                        ZStack(alignment: .top) {
                            panel.environment(\.pictureRoom, CGSize(width: min(560, g.size.width - side - 90), height: max(170, min(420, g.size.height - 330)))).id(s.id ?? 0)
                                .transition(.asymmetric(insertion: .offset(x: 46).combined(with: .opacity), removal: .offset(x: -46).combined(with: .opacity)))
                        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        VStack(spacing: 12) {
                            ViewThatFits(in: .vertical) { beside; ScrollView { beside }.scrollIndicators(.hidden).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)) }.frame(maxHeight: .infinity, alignment: .top)
                            bottom(tall: g.size.height > 560, key: g.size.height > 600 ? 64 : 54)
                        }.frame(width: side)
                    }.frame(maxHeight: 780)
                } else if large, s.drag == nil, s.ln == nil { centered; bottom(tall: true, key: 72)
                } else { turning(snug); bottom(tall: g.size.height > 740) }
            }
            .pageSides().padding(.top, 4).padding(.bottom, 8).frame(maxWidth: wide ? 1100 : large ? 780 : 640).frame(maxWidth: .infinity)
            .accessibilityHidden(tool == "pad")
            .overlay(alignment: wide ? .bottomTrailing : .bottom) {
                if tool == "calc" {
                    CalcPanel(canUse: typed && s.drag == nil && !done, keyHeight: wide ? min(50, max(33, (g.size.height - 150) / 6)) : min(42, max(33, (g.size.height * 0.55 - 120) / 6)), use: fillIn, close: shut)
                        .frame(maxWidth: wide ? min(430, g.size.width * 0.46) : 520).padding(.horizontal, 12).padding(.bottom, 6).transition(.move(edge: .bottom).combined(with: .opacity))
                } else if tool == "pad" {
                    PadPanel(box: paper, from: g.size.height * (wide ? 0.3 : large ? 0.54 : snug ? 0.4 : 0.42), close: shut).transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .onChange(of: s.id, initial: true) { _, _ in fresh(); paper.wipe() }
        .onChange(of: done) { _, d in if d, tool == "calc" { shut() } }
        #if DEBUG
        .onAppear { if Demo.open == "calc" || Demo.open == "pad" { tool = Demo.open; Demo.open = "" } }
        .onAppear { if Demo.open == "formulas" { Demo.open = ""; tools = true } }
        #endif
        .onChange(of: s.ln, initial: true) { old, new in fill(old, new) }
        .onChange(of: s.fb) { _, f in
            guard let f else { return }
            if f.kind == "bad", !f.final { if let p = picked { crossed.insert(p); picked = nil }; a = ""; b = ""; second = false }
            if f.kind == "bad" { withAnimation(.linear(duration: 0.35)) { shake += 1 } }
        }
        .task(id: "\(s.id ?? 0)-\(done)") {
            if s.mode == "rapid", done { try? await Task.sleep(for: .milliseconds(s.fb?.kind == "good" ? 260 : 1200)); if !Task.isCancelled { move("next") } }
        }
        .sheet(item: $word) { WordSheet(w: $0).presentationDetents([.height(260)]).presentationDragIndicator(.visible).themed(palette) }
        .sheet(isPresented: $tools) { ToolsSheet(forms: s.fm == true, only: s.mode == "test").presentationDetents([.large]).themed(palette) }
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme == "atomnum", let n = Int(url.absoluteString.dropFirst("atomnum:".count)) { withAnimation(.snappy) { model.call("lnTap", n) }; return .handled }
            guard url.scheme == "atomword" else { return .systemAction }
            let w = url.absoluteString.dropFirst("atomword:".count).removingPercentEncoding ?? ""
            if var info = Engine.math.get(WordInfo.self, "word", w), !info.def.isEmpty { info.word = w; word = info }
            return .handled
        })
        .confirmationDialog(L(s.mode == "test" || s.mode == "pre" ? "Your place is saved." : "Stop here?"), isPresented: $asking, titleVisibility: .visible) {
            Button(L(s.mode == "test" || s.mode == "pre" ? "Finish later" : "Stop"), role: s.mode == "test" || s.mode == "pre" ? nil : .destructive) { model.leave() }
            Button(L("Keep going"), role: .cancel) {}
        }
    }

    /// Goes to a new question. Everything typed for the old one is cleared in the same step, so it never flashes on the new one.
    private func move(_ name: String) { withAnimation(.snappy(duration: 0.3)) { model.call(name); fresh() } }
    private func fresh() {
        a = ""; b = ""; second = false; picked = nil; picks = []; crossed = []; tool = ""
        spots = model.session?.drag?.start ?? []
        if let l = model.session?.ln { vals = l.boxes.map(\.typed); at = l.boxes.firstIndex { !$0.ok } ?? 0 } else { vals = [] }
    }

    private func open(_ t: String) { withAnimation(.snappy(duration: 0.28)) { tool = tool == t ? "" : t } }
    private func shut() { withAnimation(.snappy(duration: 0.25)) { tool = "" } }
    /// The calculator's answer goes into the box that is waiting for one.
    private func fillIn(_ t: String) {
        let t = String(t.prefix(14))
        if let l = s.ln, !l.boxes.isEmpty { if vals.indices.contains(at) { vals[at] = t } } else if second { b = t } else { a = t }
    }
    /// The scratch pad and the calculator, when this problem allows them.
    @ViewBuilder private var tray: some View {
        if s.pad == true, !done { ToolButton(icon: "pencil", name: "Scratch pad") { open("pad") } }
        if s.calc == true, !done { ToolButton(icon: "calc", name: "Calculator") { open("calc") } }
    }

    // MARK: Top

    private var header: some View {
        VStack(spacing: 11) {
            HStack(spacing: 12) {
                Button { if s.mode == "practice" || s.mode == "mystery" || s.mode == "lesson" { model.leave() } else { asking = true } } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .black)).frame(width: 44, height: 44).background(palette.night, in: Circle()).contentShape(Circle())
                }.buttonStyle(Press()).accessibilityLabel(L("Close"))
                VStack(alignment: .leading, spacing: 1) {
                    let boss = s.mode == "boss"      // the boss's name is short, the topic may not be
                    Tx(boss ? (s.title ?? "") : (s.sub ?? "").isEmpty ? (s.unit ?? "") : (s.sub ?? "")).font(.a(13.5, 700)).foregroundStyle(palette.muted).lineLimit(1)
                    Tx(boss ? (s.sub ?? "") : s.mode == "test" || s.mode == "pre" ? (s.unit ?? "") : (s.title ?? "")).font(.a(21, 900, 106)).lineLimit(1).minimumScaleFactor(0.62)
                }
                Spacer(minLength: 0)
                if s.mode == "rapid" { TimerPill(until: s.until ?? 0, total: 60, stopped: false) { model.call("timeUp") }; Text("\(s.score ?? 0)").font(.big(30)).monospacedDigit().contentTransition(.numericText())
                } else if s.mode == "boss" {
                    HStack(spacing: 3) { ForEach(0..<3, id: \.self) { Image(systemName: $0 < (s.lives ?? 0) ? "heart.fill" : "heart").foregroundStyle(Tone.coral) } }.font(.system(size: 16, weight: .bold)).accessibilityLabel(L("\(s.lives ?? 0) hearts left"))
                    TimerPill(until: s.until ?? 0, total: 40, stopped: done) { model.call("timeUp") }.id(s.id)
                } else {
                    if (s.streak ?? 0) >= 2, s.mode == "practice" { HStack(spacing: 4) { Flame(size: 17); Text("\(s.streak ?? 0)").font(.a(18, 900)).contentTransition(.numericText()) }.accessibilityElement(children: .ignore).accessibilityLabel(L("\(s.streak ?? 0) in a row")) }
                    help
                }
            }
            if s.mode == "boss" { Bar(value: s.hp ?? 1, color: palette.dark ? Tone.coral : Color(hex: s.boss ?? "#e8670f"), height: 12).accessibilityLabel(L("Boss health"))
            } else if s.mode == "practice", s.mastered == false, let need = s.need, need > 0 {
                HStack(spacing: 5) { ForEach(0..<need, id: \.self) { k in Capsule().fill(k < (s.have ?? 0) ? palette.accent : palette.ink.opacity(0.12)).frame(height: 6) } }.animation(.snappy, value: s.have).accessibilityElement().accessibilityLabel(L("\(s.have ?? 0) of \(need) to master"))
            } else if let t = s.track, let n = s.n, n > 0 {
                HStack(spacing: 5) { ForEach(0..<n, id: \.self) { k in Capsule().fill(k < t.count ? (t[k] ? palette.good : palette.flame) : k == t.count ? palette.accent.opacity(0.55) : palette.ink.opacity(0.12)).frame(height: 6) } }.animation(.snappy, value: t).accessibilityElement().accessibilityLabel(L("\(t.count) of \(n) done"))
            } else if let n = s.n, n > 0 { Bar(value: (Double(s.i ?? 0) + (done && n < 100 ? 1 : 0)) / Double(n), color: palette.accent) }
        }
    }

    // MARK: Question

    /// The old question leaves to the left and the new one comes in from the right.
    private func turning(_ snug: Bool) -> some View {
        ZStack(alignment: .top) {
            middle(snug).id(s.id ?? 0).transition(.asymmetric(insertion: .offset(x: 46).combined(with: .opacity), removal: .offset(x: -46).combined(with: .opacity)))
        }.frame(maxHeight: .infinity, alignment: .top)
    }

    /// The problem on a tall iPad: bigger, and in the middle of the page instead of far away from its answers.
    private var centered: some View {
        ZStack {
            ViewThatFits(in: .vertical) {
                page(460); page(340); page(240)
                ScrollView { VStack(spacing: 14) { card(false, big: true); notes } }.environment(\.pictureRoom, CGSize(width: 560, height: 240)).scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
            }.id(s.id ?? 0).transition(.asymmetric(insertion: .offset(x: 46).combined(with: .opacity), removal: .offset(x: -46).combined(with: .opacity)))
        }.frame(maxHeight: .infinity)
    }
    private func page(_ height: CGFloat) -> some View {
        VStack(spacing: 14) { card(false, big: true); if done || s.fb != nil || !(s.hint ?? "").isEmpty { notes } }.fixedSize(horizontal: false, vertical: true).environment(\.pictureRoom, CGSize(width: 560, height: height))
    }

    /// The problem on a wide screen. It fills its side, with the math in the middle.
    @ViewBuilder private var panel: some View {
        if let d = s.drag {
            VStack(spacing: 10) {
                card(false).fixedSize(horizontal: false, vertical: true)
                DragGraph(d: d, spots: $spots, done: done) { if model.prefs.haptics { Haptic.play("key") } }.modifier(Shake(times: shake))
            }
        } else {
            ViewThatFits(in: .vertical) {
                card(false, fill: true)
                ScrollView { card(true) }.defaultScrollAnchor(s.ln == nil ? .top : .bottom).scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)).id(s.ln?.step ?? 0)
            }
        }
    }
    private var beside: some View {
        VStack(spacing: 10) {
            if let l = s.ln, !done { LineStep(ln: l, vals: vals, at: $at, snug: false).modifier(Shake(times: shake)) }
            notes
        }
    }

    @ViewBuilder private func middle(_ snug: Bool) -> some View {
        if let d = s.drag {
            VStack(spacing: snug ? 8 : 10) {
                card(snug).fixedSize(horizontal: false, vertical: true)
                DragGraph(d: d, spots: $spots, done: done) { if model.prefs.haptics { Haptic.play("key") } }.frame(minHeight: snug ? 190 : 240).modifier(Shake(times: shake))
                if done || s.fb != nil || !(s.hint ?? "").isEmpty { ViewThatFits(in: .vertical) { VStack(spacing: 8) { notes }; ScrollView { VStack(spacing: 8) { notes } }.scrollIndicators(.hidden) }.frame(maxHeight: snug ? 190 : 260).fixedSize(horizontal: false, vertical: true) }
            }.frame(maxHeight: .infinity, alignment: .top)
        } else if let l = s.ln {
            VStack(spacing: snug ? 8 : 10) {
                ViewThatFits(in: .vertical) {
                    card(snug)
                    ScrollView { card(snug) }.defaultScrollAnchor(.bottom).scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)).id(l.step)
                }
                if !done { LineStep(ln: l, vals: vals, at: $at, snug: snug).modifier(Shake(times: shake)) }
                if done || !(s.hint ?? "").isEmpty { notes }
            }.frame(maxHeight: .infinity, alignment: .top)
        } else { plain(snug) }
    }

    @ViewBuilder private func plain(_ snug: Bool) -> some View {
        if q.vis.isEmpty {
            // no picture to make smaller: one steady column that only moves if it really is too long
            ScrollViewReader { proxy in
                ScrollView { VStack(spacing: snug ? 8 : 10) { card(snug); notes.id("notes") } }.scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
                    .onChange(of: s.fb) { _, f in if f != nil { withAnimation(.snappy) { proxy.scrollTo("notes", anchor: .bottom) } } }
            }
        } else { pictured(snug) }
    }
    private func pictured(_ snug: Bool) -> some View {
        ViewThatFits(in: .vertical) {
            if width == .regular { fixed(430, snug) }; fixed(300, snug); fixed(230, snug); fixed(175, snug); fixed(140, snug)
            ScrollViewReader { proxy in
                ScrollView { VStack(spacing: 10) { card(snug); notes.id("notes") } }.environment(\.pictureRoom, CGSize(width: 310, height: snug ? 160 : 210)).scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
                    .onChange(of: s.fb) { _, f in if f != nil { withAnimation(.snappy) { proxy.scrollTo("notes", anchor: .bottom) } } }
            }
        }.frame(maxHeight: .infinity, alignment: .top)
    }

    private func fixed(_ height: CGFloat, _ snug: Bool) -> some View {
        VStack(spacing: snug ? 8 : 10) { card(snug); if done || s.fb != nil || !(s.hint ?? "").isEmpty { notes } }.fixedSize(horizontal: false, vertical: true).environment(\.pictureRoom, CGSize(width: height > 400 ? 460 : 310, height: height))
    }

    /// Reading out loud, Spanish, the tools and the lesson.
    private var help: some View {
        Menu {
            Button { model.speak([q.ask, q.eq, q.eq2, list(q.choices, "The choices are:")].filter { !$0.isEmpty }.joined(separator: ". ")) } label: { Label(L("Read it to me"), systemImage: "speaker.wave.2") }
            if !askES.isEmpty { Button { model.speak([askES, q.eq, q.eq2, list(q.choicesES.allSatisfy(\.isEmpty) ? q.choices : q.choicesES, "Las opciones son:")].filter { !$0.isEmpty }.joined(separator: ". "), spanish: true) } label: { Label(L("Escuchar en español"), systemImage: "speaker.wave.2") } }
            Button { model.set("spanish", !model.prefs.spanish); model.call("view") } label: { Label(L(model.prefs.spanish ? "Hide Spanish" : "Show Spanish"), systemImage: "globe") }
            if !done, let k = s.lnKind, !k.isEmpty { Button { flip() } label: { Label(L(s.ln != nil ? (s.lnKind == "build" ? "Just pick the answer" : "Just type the answer") : flipName), systemImage: s.ln != nil ? "number" : "list.number") } }
            if !tests || s.fm == true { Button { tools = true } label: { Label(L(s.fm == true ? "Formulas" : "Number line and graph"), systemImage: s.fm == true ? "function" : "chart.xyaxis.line") } }
            if s.mode == "practice" { Button { model.swap("lesson", q.topic) } label: { Label(L("Open the lesson"), systemImage: "book") } }
        } label: { Image(systemName: "ellipsis").font(.system(size: 18, weight: .black)).frame(width: 44, height: 44).background(palette.night, in: Circle()).contentShape(Circle()) }
        .foregroundStyle(palette.ink).accessibilityLabel(L("Help with this question"))
    }

    private func list(_ c: [String], _ lead: String) -> String { done || c.isEmpty ? "" : lead + " " + c.joined(separator: ". ") }

    /// The question, right on the world. Over a photo it gets a card, so it can be read.
    private func card(_ snug: Bool, fill: Bool = false, big: Bool = false) -> some View {
        Board(padding: fill || big ? 22 : snug ? 13 : 18) {
            VStack(alignment: .leading, spacing: big ? 26 : snug ? 8 : 15) {
                VStack(alignment: .leading, spacing: 8) {
                    if let g = s.ln?.story { StoryText(segs: g.segs, size: snug ? 18.5 : 21, live: !done) } else { RichView(q.ask, size: big ? 30 : fill ? 26 : snug ? 19.5 : 22.5, weight: .medium, words: !game) }
                    if !askES.isEmpty { RichView(askES, size: big ? 21 : snug ? 15 : 17, serif: false).foregroundStyle(palette.muted) }
                }.frame(maxWidth: .infinity, alignment: .leading)
                if fill { Spacer(minLength: 0) }
                if !q.eq.isEmpty, s.ln?.blocks.isEmpty != false { equation(big ? 50 : fill ? 40 : snug ? 27 : 32).frame(maxWidth: .infinity) }
                if !q.vis.isEmpty { RichView(q.vis, size: 18, center: true).frame(maxWidth: .infinity) }
                if let l = s.ln {
                    if let g = l.story, !g.rows.isEmpty { StoryRows(rows: g.rows) }
                    ForEach(Array(l.blocks.enumerated()), id: \.offset) { _, h in RichView(h, size: snug ? 20 : 23, weight: .bold, center: true).frame(maxWidth: .infinity) }
                } else if typed, s.drag == nil { AnswerBoxes(fmt: q.fmt, pair: q.type == "pair", a: a, b: b, second: $second, done: done, right: s.fb?.kind == "good", snug: snug).frame(maxWidth: .infinity).modifier(Shake(times: shake)) }
                if fill { Spacer(minLength: 0); Spacer(minLength: 0) }
            }
        }
    }
    @ViewBuilder private func equation(_ size: CGFloat) -> some View {
        if q.eq2.isEmpty { RichView(q.eq, size: size, weight: .bold, center: true) } else {
            VStack(alignment: .leading, spacing: size * 0.4) { RichView(q.eq, size: size, weight: .bold).foregroundStyle(palette.one); RichView(q.eq2, size: size, weight: .bold).foregroundStyle(palette.two) }
                .padding(.leading, size * 0.7).background(alignment: .leading) { Brace().stroke(palette.ink, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)).frame(width: size * 0.36) }.fixedSize()
        }
    }

    @ViewBuilder private var notes: some View {
        if let h = s.hint, !h.isEmpty, !done, s.fb == nil {
            Card(padding: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Label(L("Hint"), systemImage: "lightbulb.fill").font(.a(15, 800)).foregroundStyle(palette.flame)
                    RichView(h, size: 17, serif: false)
                    if let e = s.hintES, !e.isEmpty { RichView(e, size: 16, serif: false).foregroundStyle(palette.muted) }
                    if let w = s.hintWork, !w.isEmpty { RichView(w, size: 18) }
                    ForEach(Array((s.hintSteps ?? []).enumerated()), id: \.offset) { k, x in Twice(x, s.hintStepsES, k) }
                }
            }.transition(.move(edge: .bottom).combined(with: .opacity))
        }
        if let id = s.gapOffer {
            Card(padding: 14) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) { Tx("This one keeps getting in your way.").font(.a(15, 800)); Tx("A few quick questions will show why. No points lost.").font(.a(13, 550)).foregroundStyle(palette.muted) }.fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button(L("Find out")) { withAnimation(.snappy) { model.start("gap", id) } }.buttonStyle(Pill(fill: palette.btn, ink: palette.btnInk))
                }
            }.transition(.scale(scale: 0.96).combined(with: .opacity))
        }
        if let f = s.fb { FeedbackCard(f: f).transition(.move(edge: .bottom).combined(with: .opacity)) }
    }

    // MARK: Answer area

    @ViewBuilder private func bottom(tall: Bool, key: CGFloat? = nil) -> some View {
        VStack(spacing: 9) {
            if done && s.mode != "rapid" {
                Button(L(s.next ?? "Next")) { move("next") }.buttonStyle(PrimaryButton(color: s.fb?.kind == "good" && palette.world == nil ? Color(hex: "#1f8a4c") : nil)).keyboardShortcut(.defaultAction)
            } else if let d = s.drag {
                HStack(spacing: 8) { extras.buttonStyle(QuietButton()); tray; Button(L("Check")) { checkGraph() }.buttonStyle(PrimaryButton()).disabled(spots == d.start).keyboardShortcut(.defaultAction) }
            } else if let l = s.ln {
                if l.t == "type" {
                    HStack(spacing: 8) { extras.buttonStyle(Pill()); Spacer(minLength: 0); tray }
                    Keypad(tall: tall, pair: l.boxes.count > 1, high: key, ready: !l.boxes.indices.contains { !l.boxes[$0].ok && (vals.indices.contains($0) ? vals[$0] : "").isEmpty }, check: checkLine, press: press)
                } else {
                    LinePicks(picks: l.picks, snug: !tall) { k in withAnimation(.snappy) { model.call("lnPick", k) } }
                    HStack(spacing: 8) { extras.buttonStyle(Pill()); Spacer(minLength: 0); tray }
                }
            } else if multi {
                let short = q.choices.allSatisfy { Markup.nodes($0).map(\.plain).joined().count <= 7 }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: short ? 2 : 1), spacing: 8) {
                    ForEach(Array(q.choices.enumerated()), id: \.offset) { k, c in ChoiceButton(html: c, es: q.choicesES.indices.contains(k) ? q.choicesES[k] : "", state: .idle, box: picks.contains(k), low: tall ? 54 : 46) { toggle(k) } }
                }
                HStack(spacing: 8) { extras.buttonStyle(QuietButton()); tray; Button(L("Check")) { checkAll() }.buttonStyle(PrimaryButton()).disabled(picks.isEmpty).keyboardShortcut(.defaultAction) }
            } else if typed {
                HStack(spacing: 8) { extras.buttonStyle(Pill()); Spacer(minLength: 0); tray }
                Keypad(tall: tall, pair: q.type == "pair", high: key, ready: !(a.isEmpty || q.type == "pair" && b.isEmpty), check: check, press: press)
            } else {
                let sizes = q.choices.map { Markup.nodes($0).map(\.plain).joined().count }, four = q.choices.count == 4
                let across = four && sizes.allSatisfy { $0 == 1 } ? 4 : four && sizes.allSatisfy { $0 <= 14 } ? 2 : 1       // pictures A to D sit in one row
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: across), spacing: 9) {
                    ForEach(Array(q.choices.enumerated()), id: \.offset) { k, c in ChoiceButton(html: c, es: q.choicesES.indices.contains(k) ? q.choicesES[k] : "", state: state(k), mid: across == 4) { choose(k) }.disabled(done || crossed.contains(k)) }
                }
                if s.skip == true || s.canHint == true || s.fm == true || s.pad == true || s.calc == true { HStack(spacing: 8) { extras.buttonStyle(Pill()); Spacer(minLength: 0); tray } }
            }
        }.animation(.snappy(duration: 0.25), value: done).accessibilityHidden(!tool.isEmpty).opacity(tool == "calc" && typed && s.drag == nil ? 0 : 1)
    }

    @ViewBuilder private var extras: some View {
        if s.skip == true { Button(L(s.skipLabel ?? "Not learned yet")) { move("skip") } }
        if s.ln == nil, !done, let k = s.lnKind, !k.isEmpty, (s.hint ?? "").isEmpty { Button(L(k == "story" ? "Coach me" : k == "build" ? "Step by step" : "Line by line")) { flip() } }
        else if s.canHint == true { Button(L(s.hintLabel ?? "Hint")) { withAnimation(.snappy) { model.call("hint") } } }
        if s.fm == true, !done { Button(L("Formulas")) { tools = true } }
    }
    private func toggle(_ k: Int) { if model.prefs.haptics { Haptic.play("key") }; withAnimation(.snappy(duration: 0.16)) { if picks.contains(k) { picks.remove(k) } else { picks.insert(k) } } }
    private func checkAll() {
        guard let d = try? JSONEncoder().encode(picks.sorted()), let t = String(data: d, encoding: .utf8) else { return }
        withAnimation(.snappy) { model.call("multi", t) }
    }

    private func state(_ k: Int) -> ChoiceButton.Look {
        if done { return k == q.right && s.mode != "test" ? .right : k == picked ? (k == q.right ? .right : .wrong) : .idle }
        return crossed.contains(k) ? .wrong : .idle
    }
    private func choose(_ k: Int) { picked = k; withAnimation(.snappy) { model.call("choose", k) } }
    private func check() { withAnimation(.snappy) { model.call("answer", a, b) } }
    private func press(_ key: String) {
        if model.prefs.haptics { Haptic.play("key") }
        if let l = s.ln, !l.boxes.isEmpty { if key == "next" { hop(l); return }; guard vals.indices.contains(at) else { return }; vals[at] = typing(key, vals[at]); return }
        if key == "del", second, b.isEmpty { second = false; return }
        if key == "next" { second.toggle(); return }
        if second { b = typing(key, b) } else { a = typing(key, a) }
    }
    private func typing(_ key: String, _ was: String) -> String {
        var t = was
        switch key {
        case "del": if !t.isEmpty { t.removeLast() }
        case "clear": t = ""
        case "−": t = t.hasPrefix("−") ? String(t.dropFirst()) : "−" + t
        case ".": if (t.split(separator: "/", omittingEmptySubsequences: false).last ?? "").contains(".") { return t }; t += "."
        case "/": if t.contains("/") || t.isEmpty || t == "−" { return t }; t += "/"
        default: if t.count < 12 { t += key }
        }
        return t
    }

    private func checkGraph() {
        guard let d = try? JSONEncoder().encode(spots.map { [Double($0.x), Double($0.y)] }), let t = String(data: d, encoding: .utf8) else { return }
        withAnimation(.snappy) { model.call("drag", t) }
    }

    // MARK: Line by line

    private var flipName: String { s.lnKind == "story" ? "Coach me through it" : s.lnKind == "build" ? "Build it one sentence at a time" : "Solve it line by line" }
    /// While the story is folded up, the Spanish folds up with it.
    private var askES: String { if !done, let g = s.ln?.story { return g.es ?? "" }; return q.askES }
    private func flip() { withAnimation(.snappy) { model.call("lnFlip") } }
    private func hop(_ l: LineInfo) { let open = l.boxes.indices.filter { !l.boxes[$0].ok }; at = open.first { $0 > at } ?? open.first ?? 0 }
    private func checkLine() {
        guard let d = try? JSONEncoder().encode(vals), let t = String(data: d, encoding: .utf8) else { return }
        withAnimation(.snappy) { model.call("lnCheck", t) }
    }
    /// A new step starts with empty boxes. After a miss, the right boxes stay and the wrong one is cleared.
    private func fill(_ old: LineInfo?, _ new: LineInfo?) {
        guard let new else { vals = []; return }
        vals = new.boxes.map(\.typed); at = new.boxes.firstIndex { !$0.ok && $0.typed.isEmpty } ?? new.boxes.firstIndex { !$0.ok } ?? 0
        if new.mk == "bad", !new.msg.isEmpty, old != nil { withAnimation(.linear(duration: 0.35)) { shake += 1 } }
    }
}

struct Shake: GeometryEffect {
    var times: Double
    var animatableData: Double { get { times } set { times = newValue } }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: 9 * sin(times * .pi * 6), y: 0)) }
}

struct TimerPill: View {
    let until: Double, total: Double, stopped: Bool, over: () -> Void
    @Environment(\.palette) private var palette
    @State private var frozen: Double?
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { t in
            let left = frozen ?? max(0, until / 1000 - t.date.timeIntervalSince1970)
            Label(L("\(Int(left.rounded(.up)))"), systemImage: "timer").font(.a(15, 800).monospacedDigit()).foregroundStyle(left < 10 ? palette.bad : palette.ink)
                .padding(.horizontal, 10).padding(.vertical, 6).background(palette.night, in: Capsule())
        }
        .onChange(of: stopped) { _, s in if s { frozen = max(0, until / 1000 - Date().timeIntervalSince1970) } }
        .task(id: until) { let left = until / 1000 - Date().timeIntervalSince1970; if left > 0 { try? await Task.sleep(for: .seconds(left)) }; if !Task.isCancelled, !stopped, frozen == nil { over() } }
    }
}

struct AnswerBoxes: View {
    let fmt: String, pair: Bool, a: String, b: String
    @Binding var second: Bool
    let done: Bool, right: Bool
    var snug = false
    @Environment(\.palette) private var palette
    private func t(_ s: String) -> some View { Text(s).font(.a(25, 800)) }
    private func box(_ v: String, _ hint: String, _ me: Bool) -> some View {
        let face = RoundedRectangle(cornerRadius: 17, style: .continuous)
        return Text(v.isEmpty ? hint : v).font(.a(28, 800)).foregroundStyle(palette.keyInk.opacity(v.isEmpty ? 0.42 : 1)).lineLimit(1).minimumScaleFactor(0.45)
            .frame(minWidth: pair ? 74 : 140, maxWidth: pair ? 112 : 190, minHeight: snug ? 48 : 60).padding(.horizontal, 8)
            .background(palette.key, in: face)
            .overlay(face.strokeBorder(done ? (right ? palette.good : palette.bad) : me ? palette.accent : palette.line, lineWidth: me || done ? 4 : palette.dark ? 0 : 1.2))
            .contentShape(Rectangle()).onTapGesture { if !done { second = hint == "y" || hint == "b" } }
            .accessibilityLabel(L(hint == "?" ? "Your answer" : hint)).accessibilityValue(L(v.isEmpty ? "empty" : v)).accessibilityAddTraits(.isButton)
    }
    var body: some View {
        if !pair { box(a, "?", true)
        } else if fmt == "mb" { HStack(spacing: 6) { t("y ="); box(a, "m", !second); t("x +"); box(b, "b", second) }
        } else if fmt == "rule" { HStack(spacing: 5) { t("(x +"); box(a, "x", !second); t(", y +"); box(b, "y", second); t(")") }.minimumScaleFactor(0.7)
        } else { HStack(spacing: 6) { t("("); box(a, "x", !second); t(","); box(b, "y", second); t(")") } }
    }
}

/// Big cream keys on a dark pad, with Check as the last key.
struct Keypad: View {
    let tall: Bool, pair: Bool; var high: CGFloat?; var ready: Bool; let check: () -> Void; let press: (String) -> Void
    @Environment(\.palette) private var palette
    @Environment(\.strip) private var strip
    private var rows: [[String]] { [["1", "2", "3", "del"], ["4", "5", "6", "/"], ["7", "8", "9", "−"], [".", "0", pair ? "next" : "clear", "check"]] }
    var body: some View {
        let side = high != nil
        return Grid(horizontalSpacing: 7, verticalSpacing: 7) { ForEach(rows.indices, id: \.self) { r in GridRow { ForEach(rows[r], id: \.self) { key($0) } } } }
            .padding(side ? 10 : 0).padding(.top, side ? 0 : 11)
            .background {
                if side { RoundedRectangle(cornerRadius: 26, style: .continuous).fill(palette.night)
                } else { UnevenRoundedRectangle(topLeadingRadius: 26, topTrailingRadius: 26, style: .continuous).fill(palette.night).padding(.leading, -24).padding(.trailing, strip ? -110 : -24).padding(.bottom, -90) }
            }
    }
    @ViewBuilder private func key(_ k: String) -> some View {
        let low = (high ?? (tall ? 55 : 45)) - 4
        if k == "check" {
            Button(action: check) { Tx("Check").font(.a(18, 900, 104)).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 3).frame(maxWidth: .infinity, minHeight: low) }
                .buttonStyle(KeyPress(face: palette.btn, edge: palette.btnEdge, ink: palette.btnInk)).disabled(!ready).keyboardShortcut(.defaultAction)
        } else {
            let plain = k.count == 1 && k.first?.isNumber == true
            Button { press(k) } label: {
                Group { switch k { case "del": Image(systemName: "delete.left.fill").font(.system(size: 21, weight: .bold)); case "next", "clear": Tx(k == "next" ? "Next box" : "Clear").font(.a(15, 800)).multilineTextAlignment(.center).minimumScaleFactor(0.7); case "/": Tx("a/b").font(.a(20, 800)); default: Text(k).font(.a(26, 850)) } }
                    .frame(maxWidth: .infinity, minHeight: low)
            }
            .buttonStyle(KeyPress(face: plain ? palette.key : palette.soft, edge: plain ? (palette.dark ? Color(hex: "#cbb98a") : palette.line) : palette.bg, ink: plain ? palette.keyInk : palette.ink)).buttonRepeatBehavior(k == "del" ? .enabled : .disabled)
            .accessibilityLabel(L(["del": "Delete", "/": "Fraction bar", "−": "Negative", ".": "Decimal point", "next": "Next box"][k] ?? k))
        }
    }
}

/// A key goes down the moment it is touched.
private struct KeyPress: ButtonStyle {
    let face: Color, edge: Color, ink: Color
    @Environment(\.isEnabled) private var on
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous), down = configuration.isPressed
        configuration.label.foregroundStyle(ink).background(face, in: shape).offset(y: down ? 3 : 0).padding(.bottom, 4).background { shape.fill(edge).padding(.top, 6) }
            .opacity(on ? 1 : 0.5).contentShape(shape).animation(down ? nil : .easeOut(duration: 0.12), value: down)
    }
}

/// The two equations of a system belong together.
struct Brace: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, x = r.minX, m = r.midY
        return Path { p in
            p.move(to: CGPoint(x: x + w, y: r.minY)); p.addQuadCurve(to: CGPoint(x: x + w * 0.5, y: r.minY + w * 0.6), control: CGPoint(x: x + w * 0.5, y: r.minY))
            p.addLine(to: CGPoint(x: x + w * 0.5, y: m - w * 0.6)); p.addQuadCurve(to: CGPoint(x: x, y: m), control: CGPoint(x: x + w * 0.5, y: m)); p.addQuadCurve(to: CGPoint(x: x + w * 0.5, y: m + w * 0.6), control: CGPoint(x: x + w * 0.5, y: m))
            p.addLine(to: CGPoint(x: x + w * 0.5, y: r.maxY - w * 0.6)); p.addQuadCurve(to: CGPoint(x: x + w, y: r.maxY), control: CGPoint(x: x + w * 0.5, y: r.maxY))
        }
    }
}

struct ChoiceButton: View {
    enum Look { case idle, right, wrong }
    let html: String, es: String, state: Look
    var box: Bool? = nil          // Select ALL: the box in front, filled in or not
    var low: CGFloat = 60
    var mid = false               // one big letter, for answers that are pictures
    let tap: () -> Void
    @Environment(\.palette) private var palette
    var body: some View {
        Button(action: tap) {
            HStack(spacing: box == nil ? 10 : 13) {
                if let on = box {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(on ? palette.accent : .clear).frame(width: 27, height: 27)
                        .overlay { if on { Image(systemName: "checkmark").font(.system(size: 14, weight: .black)).foregroundStyle(palette.onAccent) } else { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.ink.opacity(0.6), lineWidth: 2.4) } }
                }
                VStack(alignment: .leading, spacing: 2) { RichView(html, size: mid ? 25 : 19, weight: mid ? .heavy : .semibold); if !es.isEmpty, es != html { RichView(es, size: 15, serif: false).foregroundStyle(palette.muted) } }
                if !mid { Spacer(minLength: 0) }
                if state != .idle, !mid { Image(systemName: state == .right ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(state == .right ? palette.good : palette.bad).font(.title3) }
            }
            .padding(.horizontal, mid ? 4 : 18).padding(.vertical, low < 60 ? 6 : 10).frame(maxWidth: .infinity, minHeight: low, alignment: mid ? .center : .leading)
            .background(state == .right ? palette.good.opacity(0.24) : state == .wrong ? palette.bad.opacity(0.2) : palette.dark ? palette.soft : palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(state == .right ? palette.good : state == .wrong ? palette.bad : palette.dark ? .clear : palette.line, lineWidth: state == .idle ? 1 : 3))
            .overlay { if box == true { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(palette.accent, lineWidth: 2.5) } }.contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityAddTraits(box == true ? .isSelected : [])
    }
}

struct FeedbackCard: View {
    let f: Feedback
    @Environment(\.palette) private var palette
    private var tint: Color { f.kind == "good" ? palette.good : f.kind == "bad" ? palette.bad : palette.muted }
    var body: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    Image(systemName: f.kind == "good" ? "checkmark.circle.fill" : f.kind == "bad" ? "arrow.counterclockwise.circle.fill" : "info.circle.fill").font(.title3).foregroundStyle(tint)
                    Tx(f.title).font(.a(20, 900, 105))
                    Spacer(minLength: 0)
                    if !f.rp.isEmpty { Tx(f.rp + " RP").font(.a(15, 900)).monospacedDigit().foregroundStyle(f.rp.hasPrefix("+") ? palette.btnInk : palette.ink).padding(.horizontal, 11).padding(.vertical, 5).background(f.rp.hasPrefix("+") ? palette.btn : palette.soft, in: Capsule()) }
                }
                if !f.note.isEmpty { Tx(f.note).font(.a(15, 550)).foregroundStyle(palette.muted) }
                if let a = f.answer, !a.isEmpty { HStack(spacing: 6) { Tx("Answer:").font(.a(17, 700)); RichView(a, size: 19, weight: .bold) } }
                if !f.why.isEmpty { Text(f.why).font(.a(15, 550)).fixedSize(horizontal: false, vertical: true); if let e = f.whyES, !e.isEmpty { Text(e).font(.a(14.5, 550)).foregroundStyle(palette.muted).fixedSize(horizontal: false, vertical: true) } }
                if let s = f.sol { SolutionView(s: s) }
            }
        }
    }
}

struct SolutionView: View {
    let s: Solution
    @Environment(\.palette) private var palette
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if !s.lead.isEmpty { RichView(s.lead, size: 16, serif: false); if let e = s.leadES, !e.isEmpty { RichView(e, size: 15, serif: false).foregroundStyle(palette.muted) } }
            if !s.work.isEmpty { RichView(s.work, size: 18) }
            ForEach(Array(s.steps.enumerated()), id: \.offset) { k, x in
                HStack(alignment: .firstTextBaseline, spacing: 10) { Text("\(k + 1)").font(.a(13, 800)).foregroundStyle(palette.accent); Twice(x, s.stepsES, k) }
            }
        }
    }
}

/// A line of the work, with its Spanish under it when there is some.
struct Twice: View {
    let text: String, es: String
    @Environment(\.palette) private var palette
    init(_ text: String, _ list: [String]?, _ k: Int) { self.text = text; es = list.flatMap { $0.indices.contains(k) ? $0[k] : nil } ?? "" }
    var body: some View { VStack(alignment: .leading, spacing: 2) { RichView(text, size: 17); if !es.isEmpty { RichView(es, size: 15, serif: false).foregroundStyle(palette.muted) } } }
}

struct WordSheet: View {
    let w: WordInfo
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Text((w.word ?? "").capitalized).font(.a(28, 900, 108)); Spacer(); Button { model.speak((w.word ?? "") + ". " + w.def) } label: { Image(systemName: "speaker.wave.2.fill").font(.title3) }.accessibilityLabel(L("Read it to me")) }
            Text(w.def).font(.a(20, 550))
            if !w.es.isEmpty { Divider(); Text(w.es.capitalized).font(.a(17, 800)); Text(w.esDef).foregroundStyle(palette.muted) }
            Spacer(minLength: 0)
        }.padding(24).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading).background(palette.surface.ignoresSafeArea())
    }
}

/// Cylinder, cone, sphere and the Pythagorean theorem, each with its picture.
struct FormulaGrid: View {
    @Environment(\.palette) private var palette
    @State private var list: [Formula] = Engine.math.get([Formula].self, "forms") ?? []
    var body: some View {
        VStack(spacing: 14) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 12)], spacing: 12) {
                ForEach(list) { f in
                    VStack(spacing: 6) {
                        RichView(f.pic, size: 16, center: true).environment(\.pictureRoom, CGSize(width: 130, height: 90)).frame(height: 90).accessibilityHidden(true)
                        Tx(f.name).font(.a(14, 700)).foregroundStyle(palette.muted)
                        RichView(f.text, size: 21, weight: .bold, center: true).frame(height: 44)
                    }.padding(.vertical, 14).padding(.horizontal, 8).frame(maxWidth: .infinity).background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
            Tx("c is the longest side. It sits across from the right angle.").font(.a(15, 550)).foregroundStyle(palette.muted).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: 640)
    }
}

/// The formulas a grade 8 test hands out, and a blank number line and graph to work things out on.
struct ToolsSheet: View {
    var forms = false            // this problem can use a formula
    var only = false             // in the Practice Test there is nothing but the formulas
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var graph = true
    @State private var sheet = true
    @State private var points: [CGPoint] = []
    @State private var dots: Set<Int> = []
    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if !only { Picker(L("Tool"), selection: Binding(get: { forms && sheet ? 0 : graph ? 1 : 2 }, set: { sheet = $0 == 0; graph = $0 != 2 })) { if forms { Tx("Formulas").tag(0) }; Tx("Graph").tag(1); Tx("Number line").tag(2) }.pickerStyle(.segmented) }
                if forms, sheet || only {
                    FormulaGrid()
                } else if graph {
                    GeometryReader { g in
                        let w = min(g.size.width, g.size.height), step = w / 22
                        Canvas { c, _ in
                            let P = { (x: CGFloat, y: CGFloat) in CGPoint(x: (x + 11) * step, y: (11 - y) * step) }
                            for i in -10...10 { let f = CGFloat(i); var p = Path(); p.move(to: P(f, -10)); p.addLine(to: P(f, 10)); p.move(to: P(-10, f)); p.addLine(to: P(10, f)); c.stroke(p, with: .color(i == 0 ? palette.ink : palette.line), lineWidth: i == 0 ? 1.6 : 0.8) }
                            for n in [-10, -5, 5, 10] { c.draw(Text("\(n)").font(.a(11.5, 550)).foregroundColor(palette.muted), at: P(CGFloat(n), -0.8)); c.draw(Text("\(n)").font(.a(11.5, 550)).foregroundColor(palette.muted), at: P(-0.8, CGFloat(n))) }
                            if points.count == 2, points[0] != points[1] { var clip = c; clip.clip(to: Path(CGRect(origin: P(-10, 10), size: CGSize(width: 20 * step, height: 20 * step)))); let d = CGPoint(x: points[1].x - points[0].x, y: points[1].y - points[0].y); var p = Path(); p.move(to: P(points[0].x - d.x * 30, points[0].y - d.y * 30)); p.addLine(to: P(points[0].x + d.x * 30, points[0].y + d.y * 30)); clip.stroke(p, with: .color(palette.accent), lineWidth: 2.5) }
                            for q in points { let o = P(q.x, q.y); c.fill(Path(ellipseIn: CGRect(x: o.x - 6, y: o.y - 6, width: 12, height: 12)), with: .color(palette.accent)) }
                        }
                        .frame(width: w, height: w).contentShape(Rectangle())
                        .onTapGesture { at in let q = CGPoint(x: (at.x / step - 11).rounded(), y: (11 - at.y / step).rounded()); guard abs(q.x) <= 10, abs(q.y) <= 10 else { return }; if let i = points.firstIndex(of: q) { points.remove(at: i) } else { if points.count == 2 { points.removeFirst() }; points.append(q) } }
                        .frame(maxWidth: .infinity)
                    }.aspectRatio(1, contentMode: .fit).frame(maxWidth: 520)
                    Tx(info).font(.a(17, 800)).multilineTextAlignment(.center)
                } else {
                    GeometryReader { g in
                        let step = g.size.width / 22
                        Canvas { c, s in
                            let y = s.height / 2; var p = Path(); p.move(to: CGPoint(x: step * 0.5, y: y)); p.addLine(to: CGPoint(x: step * 21.5, y: y)); c.stroke(p, with: .color(palette.ink), lineWidth: 2)
                            for i in -10...10 { let x = CGFloat(i + 11) * step; var t = Path(); t.move(to: CGPoint(x: x, y: y - 8)); t.addLine(to: CGPoint(x: x, y: y + 8)); c.stroke(t, with: .color(palette.ink), lineWidth: 1.4); if i % 5 == 0 { c.draw(Text("\(i)").font(.a(13, 550)).foregroundColor(palette.muted), at: CGPoint(x: x, y: y + 24)) }; if dots.contains(i) { c.fill(Path(ellipseIn: CGRect(x: x - 8, y: y - 8, width: 16, height: 16)), with: .color(palette.accent)) } }
                        }.contentShape(Rectangle()).onTapGesture { at in let i = Int((at.x / step - 11).rounded()); guard abs(i) <= 10 else { return }; if dots.contains(i) { dots.remove(i) } else { dots.insert(i) } }
                    }.frame(height: 110)
                    Tx(dots.isEmpty ? "Tap to add a dot." : dots.sorted().map(String.init).joined(separator: ", ")).font(.a(17, 800))
                }
                Spacer(minLength: 0)
            }
            .padding(20).frame(maxWidth: .infinity).background(palette.bg.ignoresSafeArea())
            .navigationTitle(L(forms && (sheet || only) ? "Formulas" : "Tools")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { if !points.isEmpty || !dots.isEmpty { Button(L("Clear")) { points = []; dots = [] } } }; ToolbarItem(placement: .confirmationAction) { Button(L("Done")) { dismiss() } } }
        }
    }
    private var info: String {
        guard points.count == 2 else { return points.isEmpty ? "Tap the grid. Two points make a line." : "Tap one more point." }
        let r = Int(points[1].y - points[0].y), n = Int(points[1].x - points[0].x)
        func g(_ a: Int, _ b: Int) -> Int { b == 0 ? abs(a) : g(b, a % b) }
        if n == 0 { return "Rise \(r) · Run 0 · Slope is undefined" }
        let k = max(1, g(r, n)), top = r / k * (n < 0 ? -1 : 1), low = abs(n / k)
        return "Rise \(r) · Run \(n) · Slope \(low == 1 ? "\(top)" : "\(top)/\(low)")"
    }
}

// MARK: - Lesson

struct LessonScreen: View {
    let lesson: LessonInfo
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.accessibilityReduceMotion) private var calm
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @StateObject private var player = Player()
    @State private var notes = false
    private var all: Bool { lesson.shown >= lesson.total }
    /// Spanish readers see the notes in Spanish. Everyone else sees English, with Spanish under it when that is on.
    private var idea: String { Lang.now.es && !lesson.ideaES.isEmpty ? lesson.ideaES : lesson.idea }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button { model.leave() } label: { Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).frame(width: 44, height: 44).background(palette.night, in: Circle()) }.buttonStyle(Press()).accessibilityLabel(L("Close"))
                VStack(alignment: .leading, spacing: 1) { Tx("Lesson · " + lesson.unit).font(.a(12.5, 700)).foregroundStyle(palette.muted); Tx(lesson.name).font(.a(21, 900, 106)).lineLimit(1).minimumScaleFactor(0.55) }
                Spacer()
                Button { model.speak(idea + " " + lesson.keys.joined(separator: " "), spanish: Lang.now.es) } label: { Image(systemName: "speaker.wave.2.fill").frame(width: 44, height: 44).background(palette.night, in: Circle()) }.buttonStyle(Press()).accessibilityLabel(L("Read it to me"))
            }
            if let m = lesson.mv { moving(m) } else { still }
        }
        .pageSides().padding(.top, 4).padding(.bottom, 8).frame(maxWidth: width == .regular ? 1100 : 680)
        .onAppear { start() }.onDisappear { player.stop() }
    }
    private func start() {
        guard let m = lesson.mv else { return }
        player.load(m, calm: calm || model.prefs.simple)
        #if DEBUG
        if Demo.open.hasPrefix("mv") { let n = Int(Demo.open.dropFirst(2)) ?? 0; Demo.open = ""; for _ in 0..<n { player.next() }; if n == 0 { player.toggle() } }
        #endif
    }

    // MARK: The lesson that moves

    @ViewBuilder private func moving(_ m: Moving) -> some View {
        GeometryReader { g in
            if g.size.width > 700 {
                HStack(alignment: .top, spacing: 14) {
                    ViewThatFits(in: .vertical) { card; ScrollView { card }.scrollIndicators(.hidden) }.frame(maxWidth: g.size.width * 0.38)
                    MovingStage(m: m, player: player, tall: max(150, g.size.height - 150))
                }
            } else {
                ViewThatFits(in: .vertical) {
                    VStack(spacing: 10) { card; MovingStage(m: m, player: player) }.fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: 10) { card; MovingStage(m: m, player: player, tall: 210) }.fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: 10) {
                        if notes { ScrollView { card }.scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize) } else { MovingStage(m: m, player: player, tall: max(150, g.size.height - 200)) }
                        Button(L(notes ? "Show the example" : "Show the notes")) { withAnimation(.snappy) { notes.toggle() } }.buttonStyle(Pill())
                    }
                }.frame(maxHeight: .infinity, alignment: .top)
            }
        }
        HStack(spacing: 7) {
            round("chevron.left", "Back one step", off: player.i == 0) { player.back() }
            round(player.ended ? "arrow.counterclockwise" : player.on ? "pause.fill" : "play.fill", player.ended ? "Watch again" : player.on ? "Pause" : "Resume") { player.toggle() }
            round("chevron.right", "Next step", off: player.last) { player.next() }
            round("arrow.left.arrow.right", "Another example") { model.call("example"); if let n = model.session?.lesson?.mv { player.load(n, calm: calm || model.prefs.simple) } }
            Button(L("Your turn")) { withAnimation(.snappy) { model.call("next") } }.buttonStyle(PrimaryButton())
        }
    }
    private func round(_ icon: String, _ name: String, off: Bool = false, _ go: @escaping () -> Void) -> some View {
        Button { if model.prefs.haptics { Haptic.play("key") }; go() } label: { Image(systemName: icon).font(.system(size: 18, weight: .black)).contentTransition(.identity).frame(width: 46, height: 46).background(palette.night, in: Circle()).contentShape(Circle()) }
            .buttonStyle(Press()).foregroundStyle(palette.ink).opacity(off ? 0.35 : 1).disabled(off).padding(.bottom, 5).accessibilityLabel(L(name))
    }
    /// The big idea and the steps to remember.
    private var card: some View {
        Card(padding: 15) {
            VStack(alignment: .leading, spacing: 7) {
                RichView(idea, size: 17, weight: .bold); if !Lang.now.es, !lesson.ideaES.isEmpty { RichView(lesson.ideaES, size: 15, serif: false).foregroundStyle(palette.muted) }
                ForEach(Array(lesson.keys.enumerated()), id: \.offset) { k, x in HStack(alignment: .firstTextBaseline, spacing: 10) { Text("\(k + 1)").font(.a(13, 800)).foregroundStyle(palette.accent); RichView(x, size: 15.5, serif: false) } }
            }
        }
    }

    // MARK: Without a moving picture

    @ViewBuilder private var still: some View {
        GeometryReader { g in
            let wide = g.size.width > 700
            ViewThatFits(in: .vertical) {
                content(wide).fixedSize(horizontal: false, vertical: true)
                ScrollView { content(wide) }.scrollIndicators(.hidden).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }.frame(maxHeight: .infinity, alignment: .top)
        }
        HStack(spacing: 10) {
            if all { Button(L("New example")) { withAnimation(.snappy) { model.call("example") } }.buttonStyle(QuietButton()); Button(L("Your turn")) { withAnimation(.snappy) { model.call("next") } }.buttonStyle(PrimaryButton())
            } else { if lesson.shown == 0 { Button(L("Show all")) { withAnimation(.snappy) { model.call("step", true) } }.buttonStyle(QuietButton()) }; Button(L(lesson.shown == 0 ? "Show step 1" : "Next step")) { withAnimation(.snappy) { model.call("step", false) } }.buttonStyle(PrimaryButton()) }
        }
    }
    private func content(_ wide: Bool) -> some View {
        let way = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 14)) : AnyLayout(VStackLayout(spacing: 10))
        return way {
            card
            Card {
                VStack(alignment: .leading, spacing: 11) {
                    Tx("Example").font(.a(15, 800)).foregroundStyle(palette.accent)
                    RichView(lesson.q.ask, size: 18)
                    if !lesson.q.eq.isEmpty, lesson.sol.work.isEmpty { RichView(lesson.q.eq, size: 22, weight: .semibold, center: true).frame(maxWidth: .infinity) }
                    if !lesson.q.eq2.isEmpty { RichView(lesson.q.eq2, size: 22, weight: .semibold, center: true).frame(maxWidth: .infinity) }
                    if !lesson.q.vis.isEmpty { RichView(lesson.q.vis, size: 17, center: true).frame(maxWidth: .infinity) }
                    SolutionView(s: lesson.sol)
                    if all { HStack(spacing: 6) { Tx("Answer:").font(.a(17, 700)); RichView(lesson.answer, size: 19, weight: .bold) } }
                }
            }
        }
    }
}

// MARK: - Results

struct ResultScreen: View {
    let r: ResultInfo
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var shown = false
    @State private var big = true
    var body: some View {
        VStack(spacing: 14) {
            ViewThatFits(in: .vertical) { VStack(spacing: 14) { Spacer(minLength: 0); top(false); rows; Spacer(minLength: 0) }; VStack(spacing: 10) { Spacer(minLength: 0); top(true); rows; Spacer(minLength: 0) }; ScrollView { VStack(spacing: 14) { top(true); rows }.padding(.top, 20) }.scrollIndicators(.hidden).clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 22, bottomTrailingRadius: 22, style: .continuous)) }
            VStack(spacing: 10) {
                if !r.again.isEmpty { Button(L(r.again)) { again() }.buttonStyle(PrimaryButton()) }
                if r.again.isEmpty { Button(L("Done")) { model.leave() }.buttonStyle(PrimaryButton()) } else { Button(L("Done")) { model.leave() }.buttonStyle(QuietButton()) }
            }
        }
        .padding(.horizontal, 20).padding(.bottom, 8).frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { if r.good, !model.prefs.simple, r.kind != "test" { ConfettiView(emoji: model.look.celeb).ignoresSafeArea() } }
        .overlay { if big, r.kind == "test", r.good, !model.prefs.simple { BigWin(kick: r.big == "100%" ? "Perfect score" : "Unit test passed", title: model.unit(r.unit)?.name ?? r.title, sub: r.text.components(separatedBy: ". ").first ?? "", mark: r.big == "100%" ? "md_perfect" : "md_test", count: r.pct, prizes: r.prizes ?? [], big: r.big == "100%" ? 2 : 1, button: "See my results") { big = false }.transition(.opacity) } }
        .onAppear { shown = true }
    }
    private func top(_ snug: Bool) -> some View {
        VStack(spacing: 9) {
            if model.prefs.simple { EmptyView() } else if r.good, ["t10", "lesson", "gapdone"].contains(r.kind) { FlightView(look: model.look).frame(width: 190, height: 190).padding(.vertical, -14).accessibilityHidden(true) } else { AtomView(look: model.look, float: true, part: .init(enter: "arrive", then: r.good ? "proud" : "nod")).frame(height: snug ? 96 : 130) }
            if !r.big.isEmpty { Tx(r.big).font(.big(snug ? 66 : 84)).foregroundStyle(r.good ? palette.accent : palette.ink) }
            Tx(r.title).font(.big(snug ? 28 : 34)).multilineTextAlignment(.center)
            Tx(r.text).foregroundStyle(palette.muted).multilineTextAlignment(.center)
            if let k = r.k, let a = r.a, let s = r.s, k + a + s > 0 {
                GeometryReader { g in HStack(spacing: 3) { let parts = [(k, palette.good), (a, palette.flame), (s, palette.ink.opacity(0.25))].filter { $0.0 > 0 }, w = (g.size.width - CGFloat(parts.count - 1) * 3) / CGFloat(k + a + s); ForEach(parts.indices, id: \.self) { i in Capsule().fill(parts[i].1).frame(width: w * CGFloat(parts[i].0)) } } }.frame(height: 12).padding(.top, 4).accessibilityHidden(true)
            }
            if let rp = r.rp, rp > 0 { Tx("+\(Int(rp)) RP").font(.a(17, 800)).foregroundStyle(palette.good).padding(.horizontal, 14).padding(.vertical, 6).background(palette.good.opacity(0.14), in: Capsule()) }
            if let n = r.streak, n > 0 { Label(L("\(n) day\(n == 1 ? "" : "s")"), systemImage: "flame.fill").font(.a(17, 800)).foregroundStyle(palette.flame) }
            if let p = r.path, !p.isEmpty { GapPath(path: snug && p.count > 4 ? [p[0], p[1], "…", p[p.count - 1]] : p) }
            if let k = r.solid, !k.isEmpty { VStack(alignment: .leading, spacing: 6) { ForEach(k, id: \.self) { Label(L($0), systemImage: "checkmark.circle.fill").font(.a(15, 700)).foregroundStyle(palette.good) } }.padding(.top, 4) }
            if let n = r.note, !n.isEmpty { Tx(n).font(.a(15, 550)).multilineTextAlignment(.center) }
            if let u = r.unlocks, !u.isEmpty { Card(padding: 14) { VStack(alignment: .leading, spacing: 4) { Label(L("New rewards"), systemImage: "gift.fill").font(.a(15, 800)).foregroundStyle(palette.accent); ForEach(u, id: \.self) { Tx($0).font(.a(15, 550)) } } } }
        }
    }
    @ViewBuilder private var rows: some View {
        if !r.rows.isEmpty {
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(r.rows.enumerated()), id: \.element.id) { k, row in
                        if k > 0 { Divider().padding(.leading, 48) }
                        Button { model.swap(row.ok ? "practice" : "lesson", row.id) } label: {
                            HStack(spacing: 12) { Image(systemName: row.ok ? "checkmark.circle.fill" : "arrow.right.circle").foregroundStyle(row.ok ? palette.good : palette.accent).font(.title3); Tx(row.name).lineLimit(1).minimumScaleFactor(0.7); Spacer(minLength: 4); Tx(row.text).font(.a(13, 550)).foregroundStyle(palette.muted) }.fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 14).padding(.vertical, 11).contentShape(Rectangle())
                        }.buttonStyle(Press())
                    }
                }
            }
        }
    }
    private func again() {
        let r = r
        switch r.kind {
        case "mastered": if r.topic.isEmpty { model.swap("test", r.unit) } else { model.swap("practice", r.topic) }
        case "lesson": model.swap("practice", r.topic)
        case "t10": model.start("t10more")
        case "gap": model.start("gapfix")
        case "gapdone": model.start("gapback")
        case "pre": model.swap("lesson", r.topic)
        case "review", "mist", "rapid", "boss": model.swap(r.kind)
        default: model.leave()
        }
    }
}

/// The way from the missing skill back up to the topic they were stuck on.
struct GapPath: View {
    let path: [String]
    @Environment(\.palette) private var palette
    var body: some View {
        VStack(spacing: 4) {
            ForEach(Array(path.enumerated()), id: \.offset) { k, p in
                if k > 0 { Image(systemName: "arrow.down").font(.caption.weight(.bold)).foregroundStyle(palette.muted) }
                Tx(p).font(.a(15, 800)).foregroundStyle(k == 0 ? palette.onAccent : palette.ink).padding(.horizontal, 16).padding(.vertical, 8)
                    .background(k == 0 ? AnyShapeStyle(palette.accent) : AnyShapeStyle(palette.surface), in: Capsule()).overlay(Capsule().stroke(k == 0 ? .clear : palette.line, lineWidth: 1.2))
            }
        }.padding(.top, 6).accessibilityElement(children: .combine)
    }
}

struct CelebrationView: View {
    let c: Celebration
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var on = false
    var body: some View {
        if c.tier == true, !model.prefs.simple { BigWin(kick: c.rank.hasPrefix("Master") ? "100% on every unit test" : "New rank", title: c.rank.hasSuffix(" V") ? String(c.rank.dropLast(2)) : c.rank, sub: c.prizes?.isEmpty == false ? "New in your rewards" : "", mark: c.img, old: c.old ?? "", prizes: c.prizes ?? [], big: c.big ?? 1) { model.celebration = nil }.transition(.opacity) } else { small }
    }
    /// A step up inside a tier: the new shield in a burst of light, and the first thing it unlocked.
    private var small: some View {
        GeometryReader { g in
            let p = c.prizes?.first, e = g.safeAreaInsets, W = g.size.width + e.leading + e.trailing, H = g.size.height + e.top + e.bottom, wide = W > H * 1.2, at = UnitPoint(x: wide ? 0.3 : 0.5, y: wide ? 0.5 : p == nil ? 0.38 : 0.33), r = min(W * 0.53, H * 0.27)
            ZStack {
                Color(hex: "#2a0733")
                if !model.prefs.simple { Sunburst(at: at); if on { ConfettiView(emoji: model.look.celeb) } }
                ArtImage(name: c.img).frame(width: r * 1.12, height: r * 1.12).animation(.spring(duration: 0.6, bounce: 0.35)) { v in v.scaleEffect(on ? 1 : 0.4) }.position(x: W * at.x, y: H * at.y)
                VStack(spacing: 14) {
                    Spacer(minLength: 0)
                    VStack(spacing: 16) {
                        VStack(spacing: 2) { Tx("You ranked up").font(.a(17, 800)).foregroundStyle(Tone.gold); Tx(c.rank).font(.big(50)).lineLimit(1).minimumScaleFactor(0.5) }
                        if let p { won(p) }
                        HStack(spacing: 10) {
                            if let p { Button(L("Done")) { close() }.buttonStyle(QuietButton()); Button(L("Put it on")) { model.equip(p.cat, p.id); model.say(p.name + " is on"); close() }.buttonStyle(PrimaryButton())
                            } else { Button(L("Keep going")) { close() }.buttonStyle(PrimaryButton()) }
                        }
                    }
                    .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, max(18, e.bottom + 4)).frame(maxWidth: wide ? W * 0.42 : .infinity)
                    .background { UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous).fill(Color(hex: "#2a0733")) }.frame(maxWidth: .infinity, alignment: wide ? .trailing : .center)
                }
            }.frame(width: W, height: H).offset(x: -e.leading, y: -e.top)
        }
        .foregroundStyle(.white).onAppear { model.sound.play("rank"); if model.prefs.haptics { Haptic.play("rank") }; on = true }
        .accessibilityAddTraits(.isModal)
    }
    private func close() { withAnimation(.easeOut(duration: 0.25)) { model.celebration = nil } }
    private func won(_ p: Prize) -> some View {
        let more = (c.prizes?.count ?? 1) - 1, kind = ["fire": "New booster", "hat": "New hat", "face": "New glasses", "neck": "New neckwear", "theme": "New scene", "atomc": "New Atom color"][p.cat] ?? "New reward"
        return HStack(spacing: 15) {
            RewardPicture(cat: p.cat, id: p.id, img: p.img, colors: p.c).frame(width: 92, height: 78).background(Color(hex: "#5b1258")).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            VStack(alignment: .leading, spacing: 2) { Tx(kind).font(.a(15, 700)).foregroundStyle(Tone.gold); Tx(p.name).font(.a(23, 900, 105)).lineLimit(2).minimumScaleFactor(0.7); if more > 0 { Tx("and \(more) more in your locker").font(.a(14, 650)).opacity(0.8) } }
            Spacer(minLength: 0)
        }
    }
}

/// Confetti, or little pictures of the student's own rank-up effect. The graphics chip moves every piece by itself, so nothing else on the screen slows down.
struct ConfettiView: View {
    var emoji: String
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View { if !still { Rain(emoji: emoji).allowsHitTesting(false).accessibilityHidden(true) } }
    private struct Rain: UIViewRepresentable {
        let emoji: String
        func makeUIView(context: Context) -> ConfettiBox { ConfettiBox(emoji) }
        func updateUIView(_ v: ConfettiBox, context: Context) {}
    }
}
final class ConfettiBox: UIView {
    override class var layerClass: AnyClass { CAEmitterLayer.self }
    private var rain: CAEmitterLayer { layer as! CAEmitterLayer }
    private let emoji: String
    private var going = false
    private static let paper: CGImage? = piece(CGSize(width: 11, height: 7)) { UIColor.white.setFill(); UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 11, height: 7), cornerRadius: 2).fill() }
    private static func piece(_ s: CGSize, _ draw: () -> Void) -> CGImage? { let f = UIGraphicsImageRendererFormat(); f.scale = 3; f.opaque = false; return UIGraphicsImageRenderer(size: s, format: f).image { _ in draw() }.cgImage }
    init(_ emoji: String) { self.emoji = emoji; super.init(frame: .zero); isUserInteractionEnabled = false; backgroundColor = .clear }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        rain.emitterPosition = CGPoint(x: bounds.midX, y: -24); rain.emitterSize = CGSize(width: bounds.width, height: 1)
        guard !going, bounds.width > 1 else { return }; going = true
        rain.emitterShape = .line; rain.beginTime = CACurrentMediaTime(); rain.emitterCells = cells()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in self?.rain.birthRate = 0 }
    }
    private func cells() -> [CAEmitterCell] {
        func cell(_ image: CGImage?, _ perSecond: Float, _ tint: UIColor?) -> CAEmitterCell {
            let c = CAEmitterCell(); c.contents = image; c.contentsScale = 3; c.birthRate = perSecond; if let tint { c.color = tint.cgColor }
            c.lifetime = 4; c.lifetimeRange = 0.6; c.alphaSpeed = -0.22; c.emissionLongitude = .pi; c.emissionRange = .pi / 7      // for a line, this is straight down
            let tall = max(1, bounds.height / 800); c.velocity = 230 * tall; c.velocityRange = 110 * tall; c.yAcceleration = 130 * tall
            c.spinRange = 9; c.scaleRange = 0.3; return c
        }
        let few: Float = emoji.isEmpty ? 14 : 8
        var all = ["#EF4444", "#F59E0B", "#22C55E", "#06B6D4", "#3B82F6", "#A855F7", "#EC4899"].map { cell(Self.paper, few, UIColor(Color(hex: $0))) }
        if !emoji.isEmpty {
            let words = NSAttributedString(string: emoji, attributes: [.font: UIFont.systemFont(ofSize: 24), .foregroundColor: UIColor(Color(hex: "#F59E0B"))]), size = words.size()
            let c = cell(Self.piece(CGSize(width: ceil(size.width) + 2, height: ceil(size.height) + 2)) { words.draw(at: CGPoint(x: 1, y: 1)) }, 34, nil); c.spinRange = 3; all.append(c)
        }
        return all
    }
}
