import AVFoundation
import SwiftUI

struct ReaderState: Decodable {
    struct Chapter: Decodable, Identifiable { var i: Int; var title: String; var start: Int; var mins: Int; var id: Int { i } }
    struct Recap: Decodable, Identifiable { var chapter: String; var ask: String; var id: String { chapter + ask } }
    struct Finished: Decodable, Identifiable { var title: String; var words: Int; var days: Int; var books: Int; var wpm: Int; var id: String { title } }
    var pos: Int?; var words: Int?; var day: Int?; var goal: Int?; var chapter: Int?; var minsLeft: Int?; var chapterLeft: Int?; var wpm: Int?; var cap: Int?
    var id: String?; var title: String?; var total: Int?; var marks: [Int]?; var chapters: [Chapter]?
    var recap: Recap?; var finished: Finished?; var ended: Bool?; var tryWpm: Int?
    var toasts: [String]?; var celeb: Celebration?
}
struct ReadPrefs: Decodable, Equatable {
    var name = ""; var goal = 1000; var weekdays = false; var chunk = 1; var size = 44.0; var pivotOn = true; var bold = false; var ramp = true; var coach = true; var recap = true
    var rewind = 5; var ls = 0.0; var eyes = 20; var cap = 250; var free = false; var next = ""; var web = true
}

/// Shows the words of one book, one after another, and keeps track of what was really read.
@MainActor @Observable
final class Reader: Identifiable {
    let id: String
    let title: String, words: [String], ends: Set<Int>, chapters: [ReaderState.Chapter]
    private(set) var cur = 0
    private(set) var last = 0               // last word of the group on screen
    private(set) var playing = false
    var state: ReaderState
    var marks: [Int]
    var prefs: ReadPrefs
    var recap: ReaderState.Recap?
    var finished: ReaderState.Finished?
    var won: ReaderState.Finished?          // the big moment, before the numbers
    var rest = false                        // time to look far away
    @ObservationIgnored weak var model: AppModel?
    @ObservationIgnored private var from = 0
    @ObservationIgnored private var since = 0.0
    @ObservationIgnored private var began = 0.0
    @ObservationIgnored private var step = 0
    @ObservationIgnored private var due = 0.0
    @ObservationIgnored private var tired = 0.0
    @ObservationIgnored private var run = 0
    @ObservationIgnored private var paused = false
    @ObservationIgnored private var waitingFinish: ReaderState.Finished?

    init?(_ id: String, _ model: AppModel) {
        guard let book = Shelf.text(id) else { return nil }
        let chs = String(data: (try? JSONEncoder().encode(book.chapters)) ?? Data("[]".utf8), encoding: .utf8) ?? "[]"
        guard let s = Engine.read.get(ReaderState.self, "open", id, book.text, chs), let total = s.total, total > 0 else { return nil }
        var w: [String] = [], e = Set<Int>(); w.reserveCapacity(total)
        var word = ""
        for c in book.text { if c == " " || c == "\n" { if !word.isEmpty { w.append(word); if c == "\n" { e.insert(w.count - 1) }; word = "" } } else { word.append(c) } }
        if !word.isEmpty { w.append(word) }
        self.id = id; title = s.title ?? book.title; words = w; ends = e; chapters = s.chapters ?? []; state = s; marks = s.marks ?? []; self.model = model
        prefs = Engine.read.get(ReadPrefs.self, "settings") ?? ReadPrefs()
        cur = min(s.pos ?? 0, w.count - 1); last = group(cur); paused = cur > 0
    }

    var wpm: Int { state.wpm ?? 150 }
    var text: String { cur <= last ? words[cur...last].joined(separator: " ") : words[cur] }
    var chapter: ReaderState.Chapter? { chapters.last { $0.start <= cur } }
    var marked: Bool { marks.contains { abs($0 - cur) <= 10 } }

    // MARK: Timing

    private func strong(_ w: String) -> Character? { w.last { !"\"'”’)]".contains($0) } }
    private func group(_ i: Int) -> Int {
        var j = i
        while j - i + 1 < prefs.chunk, j < words.count - 1, !ends.contains(j), !(strong(words[j]).map { ".!?…,;:—–".contains($0) } ?? false) { j += 1 }
        return j
    }
    private func delay(_ i: Int) -> Double {
        let w = words[i], e = strong(w); var d = 60 / Double(wpm)
        if let e, ".!?…".contains(e) { d *= 2.2 } else if let e, ",;:—–".contains(e) { d *= 1.5 }
        if ends.contains(i) { d *= 1.9 }
        if let f = w.first, "\"“‘'(".contains(f) { d *= 1.15 }
        if let l = w.last, "\"”’'".contains(l), let e, ".!?,…".contains(e) { d *= 1.2 }
        let n = w.lazy.filter { $0.isLetter || $0.isNumber }.count
        if n > 7 { d *= min(1.7, 1 + Double(n - 7) * 0.07) }
        if w.contains(where: \.isNumber) || w.dropFirst().dropLast().contains("-") { d *= 1.2 }
        return d
    }
    private var clock: Double { ProcessInfo.processInfo.systemUptime }

    // MARK: Play and pause

    func toggle() { playing ? pause() : play() }
    func play() {
        guard !playing, !words.isEmpty else { return }
        if cur >= words.count - 1 { jump(0) } else if paused, prefs.rewind > 0 { cur = max(chapter?.start ?? 0, cur - prefs.rewind) }
        paused = false; playing = true; from = cur; since = clock; began = since; due = since; step = 0; run += 1
        UIApplication.shared.isIdleTimerDisabled = true
        next()
    }
    private func next() {
        last = group(cur)
        var d = (cur...last).reduce(0) { $0 + delay($1) }
        if prefs.ramp { d /= max(0.55 + 0.45 * min(1, Double(step) / 30), min(1, 120 / Double(wpm))) }
        step += 1; due = max(due + d, clock); let mine = run
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, due - clock)) { [weak self] in self?.done(mine) }
    }
    private func done(_ mine: Int) {
        guard playing, mine == run else { return }
        let atEnd = last >= words.count - 1, turn = chapters.contains { $0.start == last + 1 }
        if atEnd || turn || last - from >= 40 { log(to: last) }
        if atEnd || recap != nil || finished != nil || won != nil { stop(); return }
        cur = last + 1
        if prefs.eyes > 0, tired > Double(prefs.eyes) * 60 { tired = 0; stop(); rest = true; return }
        next()
    }
    /// Tells the engine what was read, and takes back goals, badges and chapter questions.
    private func log(to end: Int) {
        guard end >= from else { return }
        let now = clock, s = Engine.read.get(ReaderState.self, "read", from, end, (now - since) * 1000, (now - began) * 1000)
        tired += now - since; from = end + 1; since = now; take(s)
        if let r = s?.recap { recap = r; waitingFinish = s?.finished } else if let f = s?.finished { won = f }
        else if s?.ended == true { model?.say("End of the book. Read most of it to count it as finished.") }
    }
    func pause() {
        guard playing else { return }
        if cur > from { log(to: cur - 1) }
        stop()
        if recap == nil, finished == nil, won == nil, let s = Engine.read.get(ReaderState.self, "rest") { take(s); if let t = s.tryWpm, t > 0 { state.tryWpm = t } }
    }
    private func stop() {
        playing = false; run += 1; paused = true
        UIApplication.shared.isIdleTimerDisabled = false
    }
    private func take(_ s: ReaderState?) {
        guard let s else { return }
        state = s; if let m = s.marks { marks = m }
        model?.news(s.toasts ?? [], s.celeb)
    }

    // MARK: Moving around

    func jump(_ i: Int, back: Bool = false) {
        let was = playing; if was { if cur > from { log(to: cur - 1) }; stop() }
        cur = max(0, min(words.count - 1, i)); last = group(cur); paused = false
        take(Engine.read.get(ReaderState.self, "seek", cur, back))
        if was { play() }
    }
    private static let short: Set<String> = ["mr.", "mrs.", "ms.", "dr.", "st.", "vs.", "etc.", "prof.", "sr.", "jr.", "no.", "inc."]
    private func stops(_ i: Int) -> Bool { ends.contains(i) || (strong(words[i]).map { ".!?…".contains($0) } ?? false) && !Self.short.contains(words[i].lowercased()) }
    func backSentence() {
        var i = cur; if i > 0, stops(i - 1) { i -= 1 }
        let floor = max(0, cur - 80); while i > floor, !stops(i - 1) { i -= 1 }
        jump(i, back: true)
    }
    func nextSentence() { var e = cur; while e < words.count - 1, !stops(e) { e += 1 }; jump(e + 1) }
    func speed(_ n: Int) { take(Engine.read.get(ReaderState.self, "speed", max(50, min(state.cap ?? 250, n)))) }
    func mark() { let on = marked; take(Engine.read.get(ReaderState.self, "mark", cur)); model?.say(on ? "Bookmark removed" : "Bookmark saved") }
    func set(_ key: String, _ value: Any) { model?.setReading(key, value); prefs = Engine.read.get(ReadPrefs.self, "settings") ?? prefs; last = group(cur) }
    func answer(_ text: String) -> Bool {
        guard let r = recap else { return true }
        let t = Engine.read.raw("recap", [r.chapter, r.ask, text]); if t == "short" { return false }
        if let s = try? JSONDecoder().decode(ReaderState.self, from: Data(t.utf8)) { model?.news(s.toasts ?? [], s.celeb) }
        skipRecap(); return true
    }
    func skipRecap() { recap = nil; if last < words.count - 1 { cur = last + 1; last = group(cur) }; if let f = waitingFinish { waitingFinish = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.won = f } } }
    func close() {
        pause(); if let s = Engine.read.get(ReaderState.self, "close") { model?.news(s.toasts ?? [], s.celeb) }
    }
}

// MARK: - The reading screen

struct ReaderScreen: View {
    @Bindable var r: Reader
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.scenePhase) private var phase
    @State private var sheet: Sheet?
    @State private var meaning: WordMeaning?
    enum Sheet: String, Identifiable { case contents, page, look; var id: String { rawValue } }

    var body: some View {
        ZStack {
            ThemeBackground()
            GeometryReader { g in
                let snug = g.size.height < 620, wide = g.size.width > g.size.height && g.size.width > 640
                VStack(spacing: snug ? 6 : 12) {
                    top.opacity(r.playing ? 0.25 : 1)
                    if wide, !r.playing {
                        HStack(spacing: 18) { stage(g.size).frame(maxWidth: .infinity); context.frame(maxWidth: 380) }.frame(maxHeight: .infinity)
                    } else {
                        stage(g.size).frame(maxHeight: .infinity)
                        if !r.playing { context.frame(height: snug ? 96 : 150).transition(.opacity) }
                    }
                    if let t = r.state.tryWpm, t > 0, !r.playing { coach(t) }
                    progress.opacity(r.playing ? 0.35 : 1)
                    controls(snug).opacity(r.playing ? 0.5 : 1)
                }
                .padding(.horizontal, 18).padding(.top, 4).padding(.bottom, 10).frame(maxWidth: 1000).frame(maxWidth: .infinity)
                .animation(.easeOut(duration: 0.25), value: r.playing)
            }
        }
        .overlay(alignment: .top) { ToastView() }
        .overlay { if let f = r.won, model.celebration == nil { BigWin(kick: "You finished it", title: f.title, sub: f.books == 1 ? "Your first book. That’s a big one." : "That’s \(f.books) books now.", button: "See how it went") { r.finished = f; r.won = nil }.transition(.opacity) } }
        .overlay { if let c = model.celebration { CelebrationView(c: c) } }
        .onChange(of: phase) { _, p in if p != .active { r.pause() } }
        .sheet(item: $sheet) { s in
            Group { switch s { case .contents: ContentsSheet(r: r); case .page: PageSheet(r: r); case .look: ReaderLook(r: r) } }.themed(palette).environmentObject(model)
        }
        .sheet(item: $meaning) { m in MeaningSheet(m: m).presentationDetents([.medium, .large]).presentationDragIndicator(.visible).themed(palette).environmentObject(model) }
        .sheet(item: Binding(get: { r.recap }, set: { if $0 == nil, r.recap != nil { r.skipRecap() } })) { q in RecapSheet(r: r, q: q).presentationDetents([.height(400), .large]).themed(palette).environmentObject(model) }
        .sheet(item: $r.finished) { f in FinishedSheet(f: f) { model.closeBook() }.presentationDetents([.height(480), .large]).themed(palette).environmentObject(model) }
        .alert("Rest your eyes", isPresented: $r.rest) { Button("Keep reading") { r.play() }; Button("Stop for now", role: .cancel) {} } message: { Text("Look at something far away for 20 seconds.") }
    }

    private var top: some View {
        HStack(spacing: 10) {
            round("xmark", "Close") { model.closeBook() }
            Button { r.pause(); sheet = .contents } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(r.title).font(.system(.headline, design: .serif)).lineLimit(1)
                    if let c = r.chapter { HStack(spacing: 4) { Text(c.title).lineLimit(1); Image(systemName: "chevron.down").font(.caption2.weight(.bold)) }.font(.footnote).foregroundStyle(palette.muted) }
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityHint("Chapters and bookmarks")
            round(r.marked ? "bookmark.fill" : "bookmark", r.marked ? "Remove bookmark" : "Bookmark") { r.pause(); r.mark() }
            round("textformat.size", "Words and speed") { r.pause(); sheet = .look }
        }
    }
    private func round(_ i: String, _ l: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) { Image(systemName: i).font(.system(size: 16, weight: .semibold)).frame(width: 42, height: 42).background(palette.ink.opacity(0.08), in: Circle()).contentShape(Circle()) }.buttonStyle(Press()).accessibilityLabel(l)
    }

    private func stage(_ size: CGSize) -> some View {
        WordStage(r: r, look: model.look, still: model.prefs.simple)
            .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
            .onTapGesture { r.toggle() }
            .gesture(DragGesture(minimumDistance: 30).onEnded { v in guard abs(v.translation.width) > abs(v.translation.height) else { return }; if v.translation.width > 0 { r.backSentence() } else { r.nextSentence() } })
            .accessibilityElement().accessibilityLabel(r.playing ? "Reading" : r.text).accessibilityHint("Double tap to \(r.playing ? "pause" : "read")").accessibilityAddTraits(.isButton)
    }

    /// The sentence around the word, so it is easy to find your place. Tap any word to go there.
    private var context: some View {
        let a = max(0, r.cur - 16), b = min(r.words.count - 1, r.cur + 22)
        var t = AttributedString()
        for i in a...b {
            var w = AttributedString(r.words[i]); w.link = URL(string: "atomjump:\(i)")
            w.foregroundColor = i >= r.cur && i <= r.last ? palette.accent : palette.muted
            if i >= r.cur && i <= r.last { w.font = Fonts.font(model.look.font ?? "serif", 17, bold: true) }
            t += w; t += AttributedString(r.ends.contains(i) && i < b ? "\n" : " ")
        }
        return Text(t).font(Fonts.font(model.look.font ?? "serif", 17)).lineSpacing(3).multilineTextAlignment(.leading).minimumScaleFactor(0.7).frame(maxWidth: 620, maxHeight: .infinity, alignment: .top)
            .environment(\.openURL, OpenURLAction { u in if u.scheme == "atomjump", let i = Int(u.absoluteString.dropFirst(9)) { r.jump(i) }; return .handled })
    }

    private func coach(_ t: Int) -> some View {
        HStack(spacing: 10) {
            Text(t > r.wpm ? "Smooth reading. Try \(t) words a minute?" : "Lots of going back. Try \(t) words a minute?").font(.subheadline).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Try it") { r.speed(t); r.state.tryWpm = 0 }.font(.subheadline.weight(.bold)).buttonStyle(.borderless)
            Button { r.state.tryWpm = 0 } label: { Image(systemName: "xmark").font(.footnote.weight(.bold)).foregroundStyle(palette.muted).padding(6) }.accessibilityLabel("No thanks")
        }.padding(.leading, 14).padding(.trailing, 8).padding(.vertical, 8).background(palette.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var progress: some View {
        let c = r.chapter, a = c?.start ?? 0, b = r.chapters.first { $0.start > a }?.start ?? r.words.count, day = Double(r.state.day ?? 0), goal = Double(r.state.goal ?? 1000)
        return VStack(spacing: 6) {
            Bar(value: Double(r.cur - a) / Double(max(1, b - a - 1)), color: palette.accent, height: 6)
            HStack {
                Text(r.chapters.count > 1 ? "Chapter: \(BookInfo.time(r.state.chapterLeft ?? 0)) left" : "\(BookInfo.time(r.state.minsLeft ?? 0)) left"); Spacer()
                HStack(spacing: 5) { Image(systemName: day >= goal ? "checkmark.circle.fill" : "target").foregroundStyle(day >= goal ? palette.good : palette.muted); Text(day >= goal ? "Goal reached" : "\(Int(day)) of \(Int(goal)) words today") }
            }.font(.footnote.monospacedDigit()).foregroundStyle(palette.muted).lineLimit(1).minimumScaleFactor(0.8)
        }
    }

    private func controls(_ snug: Bool) -> some View {
        VStack(spacing: snug ? 6 : 10) {
            HStack(spacing: 0) {
                small("text.magnifyingglass", "Define") { r.pause(); let w = r.words[r.cur]; Task { if let m = await Shelf.define(w) { meaning = m; model.news(m.toasts, nil) } } }
                small("backward.fill", "Back") { r.backSentence() }
                Button { r.toggle() } label: { Image(systemName: r.playing ? "pause.fill" : "play.fill").font(.system(size: 26, weight: .bold)).foregroundStyle(palette.dark ? Color.black.opacity(0.88) : .white).frame(width: snug ? 60 : 70, height: snug ? 60 : 70).background(palette.accent, in: Circle()) }.buttonStyle(Press()).accessibilityLabel(r.playing ? "Pause" : "Read").frame(maxWidth: .infinity)
                small("forward.fill", "Skip") { r.nextSentence() }
                small("speaker.wave.2.fill", "Hear") { r.pause(); model.hear(r.words[r.cur]) }
            }
            HStack(spacing: 14) {
                step("minus", "Slower") { r.speed(r.wpm - 25) }.disabled(r.wpm <= 50)
                Button { r.pause(); sheet = .page } label: { VStack(spacing: 0) { Text("\(r.wpm)").font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit(); Text("words a minute").font(.caption2).foregroundStyle(palette.muted) }.frame(maxWidth: 150) }.buttonStyle(.plain).accessibilityLabel("\(r.wpm) words a minute. See the page.")
                step("plus", "Faster") { if r.wpm >= (r.state.cap ?? 250) { model.say(r.prefs.next.isEmpty ? "That is the top speed" : r.prefs.next) } else { r.speed(r.wpm + 25) } }
            }
        }.frame(maxWidth: 520)
    }
    private func small(_ i: String, _ t: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) { VStack(spacing: 4) { Image(systemName: i).font(.system(size: 19, weight: .semibold)).frame(height: 24); Text(t).font(.caption2) }.frame(maxWidth: .infinity, minHeight: 50).contentShape(Rectangle()) }.buttonStyle(Press())
    }
    private func step(_ i: String, _ l: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) { Image(systemName: i).font(.system(size: 16, weight: .bold)).frame(width: 46, height: 36).background(palette.ink.opacity(0.08), in: Capsule()).contentShape(Capsule()) }.buttonStyle(Press()).accessibilityLabel(l)
    }
}

/// One word (or two or three) with its middle letter always in the same spot.
struct WordStage: View {
    let r: Reader, look: Look, still: Bool
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var show = 1.0

    var body: some View {
        GeometryReader { g in
            let t = Array(r.text), p = Self.pivot(t), id = look.font ?? "serif", kern = r.prefs.ls / 100, want = r.prefs.size * (g.size.width > 700 ? 1.25 : 1)
            let left = String(t[..<p]), mid = String(t[p]), right = String(t[(p + 1)...])
            let size = Self.fit(left, mid, right, id, want, kern, g.size.width - 12, r.prefs.bold), font = Fonts.font(id, size, bold: false)
            let hot = r.prefs.pivotOn ? (look.pivot.flatMap { $0.isEmpty ? nil : Color(hex: $0) } ?? palette.accent) : palette.ink
            HStack(spacing: 0) {
                piece(left, 0, t, id, size).frame(maxWidth: .infinity, alignment: .trailing)
                Text(mid).foregroundStyle(hot)
                piece(right, p + 1, t, id, size).frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(font).kerning(kern * size).lineLimit(1).fixedSize(horizontal: false, vertical: true).foregroundStyle(palette.ink)
            .modifier(WordFX(kind: look.wfx ?? "", color: hot)).opacity(show)
            .frame(width: g.size.width, height: g.size.height)
            .onChange(of: r.cur) { if look.wfx == "fade", !still, !calm { show = 0.35; withAnimation(.easeOut(duration: 0.12)) { show = 1 } } }
        }.accessibilityHidden(true)
    }
    /// The first half of each word in bold, for readers who like that.
    private func piece(_ s: String, _ at: Int, _ t: [Character], _ id: String, _ size: CGFloat) -> Text {
        guard r.prefs.bold else { return Text(s) }
        var out = Text(""), i = 0; let c = Array(s)
        while i < c.count {
            let b = Self.strong(t, at + i); var j = i; while j < c.count, Self.strong(t, at + j) == b { j += 1 }
            let part = Text(String(c[i..<j])); out = out + (b ? part.font(Fonts.font(id, size, bold: true)) : part); i = j
        }
        return out
    }
    private static func strong(_ t: [Character], _ i: Int) -> Bool {
        var a = i; while a > 0, t[a - 1] != " " { a -= 1 }; var b = i; while b < t.count, t[b] != " " { b += 1 }
        return i - a < (b - a + 1) / 2
    }
    static func pivot(_ t: [Character]) -> Int {
        func core(_ c: Character) -> Bool { c.isLetter || c.isNumber }
        let lead = t.prefix { !core($0) }.count, trail = t.reversed().prefix { !core($0) }.count
        return max(0, min(t.count - 1, lead + max(1, t.count - lead - trail) / 2))
    }
    private static func fit(_ l: String, _ m: String, _ rr: String, _ id: String, _ size: CGFloat, _ kern: Double, _ room: CGFloat, _ bold: Bool) -> CGFloat {
        guard room > 40 else { return 20 }
        let f = Fonts.ui(id, size, bold: bold), w = { (s: String) in (s as NSString).size(withAttributes: [.font: f]).width + CGFloat(s.count) * kern * size }
        let need = 2 * max(w(l), w(rr)) + w(m)
        return need > room ? max(12, floor(size * room / need)) : size
    }
}
struct WordFX: ViewModifier {
    let kind: String, color: Color
    func body(content: Content) -> some View {
        switch kind {
        case "glow": content.shadow(color: color.opacity(0.55), radius: 12)
        case "neon": content.shadow(color: color.opacity(0.9), radius: 4).shadow(color: color.opacity(0.6), radius: 16)
        case "deep": content.shadow(color: .black.opacity(0.35), radius: 1, x: 2, y: 4)
        default: content
        }
    }
}

// MARK: - Sheets

struct ContentsSheet: View {
    let r: Reader
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    if !r.marks.isEmpty {
                        Section("Bookmarks") {
                            ForEach(r.marks, id: \.self) { m in
                                Button { r.jump(m); dismiss() } label: { VStack(alignment: .leading, spacing: 2) { Text("“" + r.words[m..<min(r.words.count, m + 12)].joined(separator: " ") + "…”").font(.system(.body, design: .serif)).lineLimit(2); Text("\(m * 100 / max(1, r.words.count - 1))%").font(.caption).foregroundStyle(palette.muted) } }
                            }
                        }
                    }
                    Section(r.chapters.isEmpty ? "" : "Chapters") {
                        if r.chapters.isEmpty { Button("Start over") { r.jump(0); dismiss() } }
                        ForEach(r.chapters) { c in
                            Button { r.jump(c.start); dismiss() } label: {
                                HStack { Text(c.title).fontWeight(c.i == r.chapter?.i ? .bold : .regular).foregroundStyle(c.i == r.chapter?.i ? palette.accent : palette.ink); Spacer(); if c.mins > 0 { Text(BookInfo.time(c.mins)).font(.footnote.monospacedDigit()).foregroundStyle(palette.muted) } }.contentShape(Rectangle())
                            }.id(c.i)
                        }
                    }
                }.buttonStyle(.plain).scrollContentBackground(.hidden).background(palette.bg.ignoresSafeArea()).onAppear { if let c = r.chapter, c.i > 5 { proxy.scrollTo(c.i, anchor: .center) } }
            }.navigationTitle(r.title).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

/// The chapter as a normal page. Tap a word to start there.
struct PageSheet: View {
    let r: Reader
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    private struct Para: Identifiable { var a: Int; var b: Int; var id: Int { a } }
    private var paras: [Para] {
        let a = r.chapter?.start ?? 0, b = (r.chapters.first { $0.start > a }?.start ?? r.words.count) - 1
        var out: [Para] = [], s = a
        for i in a...max(a, b) where r.ends.contains(i) || i == b || i - s > 220 { out.append(Para(a: s, b: i)); s = i + 1 }
        return out
    }
    var body: some View {
        let list = paras
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) { ForEach(list) { p in Text(line(p)).lineSpacing(5).id(p.a) } }.padding(20).frame(maxWidth: 720).frame(maxWidth: .infinity)
                }
                .onAppear { if let p = list.last(where: { $0.a <= r.cur }) { proxy.scrollTo(p.a, anchor: .center) } }
            }
            .background(palette.bg.ignoresSafeArea()).navigationTitle(r.chapter?.title ?? r.title).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .environment(\.openURL, OpenURLAction { u in if u.scheme == "atomjump", let i = Int(u.absoluteString.dropFirst(9)) { r.jump(i); dismiss() }; return .handled })
        }
    }
    private func line(_ p: Para) -> AttributedString {
        let id = model.look.font ?? "serif"; var t = AttributedString()
        for i in p.a...p.b { var w = AttributedString(r.words[i]); w.link = URL(string: "atomjump:\(i)"); w.foregroundColor = i == r.cur ? palette.accent : palette.ink; w.font = Fonts.font(id, 18, bold: i == r.cur); t += w; t += AttributedString(" ") }
        return t
    }
}

struct ReaderLook: View {
    let r: Reader
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section { WordStage(r: r, look: model.look, still: true).frame(height: 84) }
                    Section {
                        row("Word size") { Slider(value: Binding(get: { r.prefs.size }, set: { r.set("size", Int($0)) }), in: 24...96, step: 2).accessibilityLabel("Word size") }
                        row("Speed") { Slider(value: Binding(get: { Double(r.wpm) }, set: { r.speed(Int($0)) }), in: 50...Double(max(75, r.state.cap ?? 250)), step: 25).accessibilityLabel("Speed"); Text("\(r.wpm)").monospacedDigit().frame(width: 36, alignment: .trailing) }
                        Picker("Words at a time", selection: Binding(get: { r.prefs.chunk }, set: { r.set("chunk", $0) })) { Text("1").tag(1); Text("2").tag(2); Text("3").tag(3) }
                        Toggle("Color the focus letter", isOn: Binding(get: { r.prefs.pivotOn }, set: { r.set("pivotOn", $0) }))
                        Toggle("Bold the first half of words", isOn: Binding(get: { r.prefs.bold }, set: { r.set("bold", $0) }))
                    } footer: { if !r.prefs.next.isEmpty { Text(r.prefs.next + ".") } }
                    Section { NavigationLink("Reading font") { RewardListView(cat: RewardCat(id: "font", name: "Reading fonts", sub: "", have: 0, of: 0, using: "")) } }
                }.listRowBackground(palette.surface)
            }.scrollContentBackground(.hidden).background(palette.bg.ignoresSafeArea()).listSectionSpacing(12).navigationTitle("Words and speed").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.presentationDetents([.large])
    }
    private func row<V: View>(_ t: String, @ViewBuilder _ v: () -> V) -> some View { HStack(spacing: 12) { Text(t).frame(width: 92, alignment: .leading); v() } }
}

struct MeaningSheet: View {
    let m: WordMeaning
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack { Text(m.word).font(.system(.largeTitle, design: .serif, weight: .bold)).lineLimit(1).minimumScaleFactor(0.5); Spacer(); Button { model.hear(m.word) } label: { Image(systemName: "speaker.wave.2.fill").frame(width: 44, height: 44).background(palette.accent.opacity(0.12), in: Circle()) }.accessibilityLabel("Hear it") }
                if !m.base.isEmpty { Text("Form of “\(m.base)”").foregroundStyle(palette.muted) }
                if m.defs.isEmpty { Text("Atom’s dictionary doesn’t have this one.").foregroundStyle(palette.muted) }
                ForEach(Array(m.defs.enumerated()), id: \.offset) { _, d in VStack(alignment: .leading, spacing: 1) { Text(d.kind).font(.footnote.italic()).foregroundStyle(palette.muted); Text(d.text) } }
            }.padding(24).frame(maxWidth: .infinity, alignment: .leading)
        }.background(palette.surface.ignoresSafeArea())
    }
}

struct RecapSheet: View {
    let r: Reader, q: ReaderState.Recap
    @Environment(\.palette) private var palette
    @State private var text = ""
    @State private var short = false
    @FocusState private var typing: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(q.chapter.isEmpty ? "You finished it" : "You finished: \(q.chapter)").font(.subheadline).foregroundStyle(palette.muted).lineLimit(2)
            Text(q.ask).font(.system(.title2, design: .serif, weight: .bold)).fixedSize(horizontal: false, vertical: true)
            TextField("One sentence is enough", text: $text, axis: .vertical).lineLimit(3...6).focused($typing).padding(14).background(palette.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            if short { Text("Write a full sentence first.").font(.footnote).foregroundStyle(palette.bad) }
            Spacer(minLength: 0)
            HStack(spacing: 10) { Button("Skip") { r.skipRecap() }.buttonStyle(QuietButton()); Button("Save") { short = !r.answer(text) }.buttonStyle(PrimaryButton()) }
        }.padding(22).background(palette.surface.ignoresSafeArea()).onAppear { typing = true }
    }
}

struct FinishedSheet: View {
    let f: ReaderState.Finished
    var close: () -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                AtomView(look: model.look, float: true).frame(height: 116)
                Text("You finished it!").font(.system(.title, design: .serif, weight: .bold))
                Text(f.title).foregroundStyle(palette.muted).multilineTextAlignment(.center).lineLimit(2)
                HStack(spacing: 10) { num(f.words.formatted(), "words"); num("\(f.days)", f.days == 1 ? "day" : "days"); num("\(f.books)", f.books == 1 ? "book" : "books") }
                Button("Back to my books") { dismiss(); close() }.buttonStyle(PrimaryButton()).padding(.top, 6)
            }.padding(24)
            if !model.prefs.simple { ConfettiView(emoji: "").allowsHitTesting(false) }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.surface.ignoresSafeArea()).onAppear { model.sound.play("rank") }
    }
    private func num(_ v: String, _ t: String) -> some View { VStack(spacing: 0) { Text(v).font(.system(.title2, design: .rounded, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6); Text(t).font(.caption).foregroundStyle(palette.muted) }.frame(maxWidth: .infinity).padding(.vertical, 10).background(palette.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous)) }
}
