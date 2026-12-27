import AVFoundation
import SwiftUI

struct ReaderState: Decodable {
    struct Chapter: Decodable, Identifiable { var i: Int; var title: String; var start: Int; var mins: Int; var id: Int { i } }
    struct Recap: Decodable, Identifiable { var chapter: String; var ask: String; var id: String { chapter + ask } }
    struct Finished: Decodable, Identifiable { var title: String; var words: Int; var days: Int; var books: Int; var wpm: Int; var id: String { title } }
    var pos: Int?; var words: Int?; var day: Int?; var goal: Int?; var chapter: Int?; var minsLeft: Int?; var chapterLeft: Int?; var wpm: Int?; var cap: Int?
    var id: String?; var title: String?; var total: Int?; var marks: [Int]?; var chapters: [Chapter]?
    var recap: Recap?; var finished: Finished?; var ended: Bool?; var tryWpm: Int?; var start: Int?
    var toasts: [String]?; var celeb: Celebration?
}
struct ReadPrefs: Decodable, Equatable {
    var name = ""; var goal = 1000; var weekdays = false; var chunk = 1; var size = 44.0; var pivotOn = true; var bold = false; var ramp = true; var coach = true; var recap = true
    var rewind = 5; var ls = 0.0; var eyes = 20; var cap = 250; var free = false; var next = ""; var web = true
}

/// Calls back once for every frame the screen draws, so words change exactly with the screen.
private final class Beat: NSObject {
    private var link: CADisplayLink?, call: (Double) -> Void
    init(_ call: @escaping (Double) -> Void) {
        self.call = call; super.init()
        let l = CADisplayLink(target: self, selector: #selector(tick)); l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120); l.add(to: .main, forMode: .common); link = l
    }
    @objc private func tick(_ l: CADisplayLink) { call(l.targetTimestamp) }
    func stop() { link?.invalidate(); link = nil }
}

/// Shows the words of one book, one after another, and keeps track of what was really read.
@MainActor @Observable
final class Reader: Identifiable {
    let id: String
    let title: String, words: [String], ends: Set<Int>, breaks: Set<Int>, chapters: [ReaderState.Chapter], start: Int
    private(set) var cur = 0 { didSet { if !playing || cur - spot >= 12 || cur < spot { spot = cur } } }
    private(set) var spot = 0               // cur, but only now and then while words play, so the bars do not redraw for every word
    private(set) var last = 0               // last word of the group on screen
    private(set) var playing = false
    var state: ReaderState
    var marks: [Int]
    var prefs: ReadPrefs
    var recap: ReaderState.Recap?
    var finished: ReaderState.Finished?
    var won: ReaderState.Finished?          // the big moment, before the numbers
    var rest = false                        // time to look far away
    private(set) var card: ReaderState.Chapter?   // the name of a new chapter, before its first word
    @ObservationIgnored private var cardAt = -1
    @ObservationIgnored private var notes: [String] = []
    @ObservationIgnored private var cheer: Celebration?
    @ObservationIgnored weak var model: AppModel?
    @ObservationIgnored private var from = 0
    @ObservationIgnored private var since = 0.0
    @ObservationIgnored private var began = 0.0
    @ObservationIgnored private var step = 0
    @ObservationIgnored private var due = 0.0
    @ObservationIgnored private var tired = 0.0
    @ObservationIgnored private var beat: Beat?
    @ObservationIgnored private var paused = false
    @ObservationIgnored private var waitingFinish: ReaderState.Finished?

    init?(_ id: String, _ model: AppModel) {
        guard let book = Shelf.text(id) else { return nil }
        let chs = String(data: (try? JSONEncoder().encode(book.chapters)) ?? Data("[]".utf8), encoding: .utf8) ?? "[]"
        guard let s = Engine.read.get(ReaderState.self, "open", id, book.text, chs), let total = s.total, total > 0 else { return nil }
        var w: [String] = [], e = Set<Int>(), k = Set<Int>(); w.reserveCapacity(total)
        var word = ""
        for c in book.text { if c == " " || c == "\n" { if !word.isEmpty { w.append(word); if c == "\n" { e.insert(w.count - 1) }; word = "" } else if c == "\n", !w.isEmpty { k.insert(w.count - 1) } } else { word.append(c) } }
        if !word.isEmpty { w.append(word) }
        self.id = id; title = s.title ?? book.title; words = w; ends = e; breaks = k; start = s.start ?? 0; chapters = s.chapters ?? []; state = s; marks = s.marks ?? []; self.model = model
        prefs = Engine.read.get(ReadPrefs.self, "settings") ?? ReadPrefs()
        cur = min(s.pos ?? 0, w.count - 1); spot = cur; last = group(cur); paused = cur > start
    }

    /// The cover as a picture, for the big win at the end.
    var cover: UIImage? {
        if let made { return made }
        guard let b = (Engine.read.get([BookInfo].self, "books") ?? []).first(where: { $0.id == id }) else { return nil }
        let view = ImageRenderer(content: BookCover(b: b).frame(width: 240, height: 360).padding(6)); view.scale = 2; made = view.uiImage; return made
    }
    @ObservationIgnored private var made: UIImage?
    var wpm: Int { state.wpm ?? 150 }
    var text: String { cur <= last ? words[cur...last].joined(separator: " ") : words[cur] }
    var chapter: ReaderState.Chapter? { chapters.last { $0.start <= spot } }
    var marked: Bool { marks.contains { abs($0 - spot) <= 10 } }

    // MARK: Timing

    private func strong(_ w: String) -> Character? { w.last { !"\"'”’)]".contains($0) } }
    private func group(_ i: Int) -> Int {
        var j = i
        while j - i + 1 < prefs.chunk, j < words.count - 1, !ends.contains(j), !(strong(words[j]).map { ".!?…,;:—–".contains($0) } ?? false) { j += 1 }
        return j
    }
    private static let short: Set<String> = ["mr", "mrs", "ms", "dr", "st", "vs", "etc", "prof", "sr", "jr", "no", "inc", "lt", "col", "gen", "sgt", "capt", "rev", "hon", "mt", "ave", "blvd", "dept"]
    /// A dot that does not end a sentence, as in “Mr.” or “J. K.”
    private static func soft(_ w: String) -> Bool {
        guard w.hasSuffix(".") else { return false }
        let c = w.drop { "\"'“‘([".contains($0) }.dropLast().lowercased()
        return short.contains(c) || (!c.isEmpty && c.split(separator: ".").allSatisfy { $0.count == 1 && $0.first!.isLetter })
    }
    /// How long a word stays up. The website uses the same rule.
    private func delay(_ i: Int) -> Double {
        let w = words[i], e = strong(w); var m = 1.0
        if let e, ".!?…".contains(e), !Self.soft(w) { m = i + 1 < words.count && words[i + 1].first?.isLowercase == true ? 1.5 : 2.1 } else if let e, ",;:—–".contains(e) { m = 1.45 }
        if ends.contains(i) { m = max(m * 1.35, 1.9) }
        if let f = w.first, "\"“‘'(".contains(f) { m *= 1.1 }
        let n = w.lazy.filter { $0.isLetter || $0.isNumber }.count
        if n > 7 { m *= min(1.7, 1 + Double(n - 7) * 0.07) }
        if w.contains(where: \.isNumber) || w.dropFirst().dropLast().contains("-") { m *= 1.2 }
        return 60 / Double(wpm) * (min(m, 3.4) + (breaks.contains(i) ? 2.2 : 0))
    }
    private var clock: Double { CACurrentMediaTime() }

    // MARK: Play and pause

    func toggle() { playing ? pause() : play() }
    func play() {
        guard !playing, !words.isEmpty else { return }
        if cur >= words.count - 1 { jump(start) } else if paused, prefs.rewind > 0 { cur = max(chapter?.start ?? 0, cur - prefs.rewind) }
        paused = false; playing = true; from = cur; since = clock; began = since; due = since; step = 0
        UIApplication.shared.isIdleTimerDisabled = true
        next(); beat = Beat { [weak self] now in self?.tick(now) }
    }
    private func next() {
        last = group(cur)
        if cardAt != cur {
            cardAt = cur
            if chapters.count > 1, let c = chapters.first(where: { $0.start == cur }), model?.prefs.simple != true {
                card = c; due = clock + 1.5
                return
            }
        }
        var d = (cur...last).reduce(0) { $0 + delay($1) }
        if prefs.ramp { d /= max(0.55 + 0.45 * min(1, Double(step) / 30), min(1, 120 / Double(wpm))) }
        step += 1; due = max(due + d, clock)
    }
    private func tick(_ now: Double) {
        guard playing, now >= due - 0.002 else { return }
        if card != nil { card = nil; since += 1.5; began += 1.5; due = clock; next() } else { done() }
    }
    private func done() {
        let atEnd = last >= words.count - 1, turn = chapters.contains { $0.start == last + 1 }
        if atEnd || turn { log(to: last) }
        if atEnd || recap != nil || finished != nil || won != nil { stop(); return }
        cur = last + 1
        if prefs.eyes > 0, tired > Double(prefs.eyes) * 60 { tired = 0; log(to: cur - 1); stop(); rest = true; return }
        next()
        // the next word is already up, so the bookkeeping can't hold it back
        if cur - from >= 40 { let end = cur - 1; DispatchQueue.main.async { [weak self] in self?.log(to: end) } }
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
        playing = false; beat?.stop(); beat = nil; paused = true; card = nil; spot = cur; tell()
        UIApplication.shared.isIdleTimerDisabled = false
    }
    private func take(_ s: ReaderState?) {
        guard let s else { return }
        state = s; if let m = s.marks { marks = m }
        notes += s.toasts ?? []; if let c = s.celeb { cheer = c }
        if !playing { tell() }
    }
    /// Good news waits until the reader stops, so nothing covers the words.
    private func tell() {
        let n = notes, c = cheer; notes = []; cheer = nil
        if !n.isEmpty || c != nil { model?.news(n, c) }
    }

    // MARK: Moving around

    func jump(_ i: Int, back: Bool = false) {
        let was = playing; if was { if cur > from { log(to: cur - 1) }; stop() }
        cur = max(0, min(words.count - 1, i)); last = group(cur); paused = false
        take(Engine.read.get(ReaderState.self, "seek", cur, back))
        if was { play() }
    }
    func stops(_ i: Int) -> Bool { ends.contains(i) || (strong(words[i]).map { ".!?…".contains($0) } ?? false) && !Self.soft(words[i]) }
    func backSentence() {
        var i = cur; if i > 0, stops(i - 1) { i -= 1 }
        let floor = max(0, cur - 80); while i > floor, !stops(i - 1) { i -= 1 }
        jump(i, back: true)
    }
    func nextSentence() { var e = cur; while e < words.count - 1, !stops(e) { e += 1 }; jump(e + 1) }
    /// The words to show under the big word: whole paragraphs, from close before it to well after it.
    var around: (a: Int, b: Int, sent: ClosedRange<Int>) {
        let lo = chapter?.start ?? 0, hi = (chapters.first { $0.start > spot }?.start ?? words.count) - 1
        var s = cur; while s > max(lo, cur - 90), !stops(s - 1) { s -= 1 }
        var e = cur; while e < min(hi, cur + 90), !stops(e) { e += 1 }
        var a = cur; while a > max(lo, cur - 34), !ends.contains(a - 1) { a -= 1 }
        if a > lo, !ends.contains(a - 1) { a = max(s, cur - 34) }
        var b = cur; while b < hi, b - cur < 170 { b += 1 }
        return (a, b, s...max(s, e))
    }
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
    @AppStorage("readHints") private var hints = 0
    enum Sheet: String, Identifiable { case contents, page, look; var id: String { rawValue } }

    var body: some View {
        ZStack {
            ThemeBackground()
            if palette.picture { palette.bg.opacity(0.7).ignoresSafeArea() }     // a soft veil, so the words are easy to read on any picture
            GeometryReader { g in
                let snug = g.size.height < 620, wide = g.size.width > g.size.height && g.size.width > 640
                VStack(spacing: snug ? 6 : 12) {
                    top.opacity(r.playing ? 0.12 : 1)
                    if wide {
                        HStack(spacing: 18) { stage(g.size).frame(maxWidth: .infinity); page.frame(maxWidth: 400) }.frame(maxHeight: .infinity)
                    } else {
                        stage(g.size).frame(maxHeight: .infinity)
                        page.frame(height: snug ? 100 : max(140, min(330, g.size.height * 0.27)))
                    }
                    if let t = r.state.tryWpm, t > 0, !r.playing { coach(t) }
                    progress.opacity(r.playing ? 0.12 : 1)
                    controls(snug).opacity(r.playing ? 0.25 : 1)
                }
                .pageSides().padding(.top, 4).padding(.bottom, 10).frame(maxWidth: 1000).frame(maxWidth: .infinity)
                .animation(.easeOut(duration: 0.25), value: r.playing)
            }
        }
        .overlay(alignment: .top) { ToastView(notes: model.notes, look: model.look, under: 58) }
        .overlay { ZStack { if let c = model.celebration { CelebrationView(c: c).transition(.opacity) } else if let f = r.won { BigWin(kick: "You finished it", title: f.title, sub: f.books == 1 ? "Your first book. That’s a big one." : "That’s \(f.books) books now.", cover: r.cover, big: f.books >= 10 ? 2 : 1, button: "See how it went") { r.finished = f; r.won = nil }.transition(.opacity) } }.animation(.easeOut(duration: 0.25), value: model.celebration).animation(.easeOut(duration: 0.25), value: r.won?.id) }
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
        ZStack {
            if let c = r.card { ChapterCard(title: c.title).transition(.opacity) } else { WordStage(r: r, look: model.look, still: model.prefs.simple).transaction { $0.animation = nil } }
            if hints < 3, !r.playing { Text("Tap to play. Swipe to step.").font(.footnote).foregroundStyle(palette.muted).frame(maxHeight: .infinity, alignment: .bottom).accessibilityHidden(true) }
        }
            .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
            .onTapGesture { if !r.playing, hints < 3 { hints += 1 }; r.toggle() }
            .gesture(DragGesture(minimumDistance: 30).onEnded { v in guard abs(v.translation.width) > abs(v.translation.height) else { return }; if v.translation.width > 0 { r.backSentence() } else { r.nextSentence() } })
            .accessibilityElement().accessibilityLabel(r.playing ? "Reading" : r.text).accessibilityHint("Double tap to \(r.playing ? "pause" : "read")").accessibilityAddTraits(.isButton)
            .overlay(alignment: .bottomTrailing) { if !r.playing { round("arrow.up.left.and.arrow.down.right", "See the page") { sheet = .page }.transition(.opacity) } }
    }

    /// Its place is kept while the words play, so the big word never moves.
    private var page: some View { ZStack { if r.playing { Color.clear } else { context.transition(.opacity) } } }
    /// The page around the word, so it is easy to find your place. Tap any word to go there.
    private var context: some View {
        let v = r.around, id = model.look.font ?? "serif"
        let text = VStack(alignment: .leading, spacing: 9) {
            if r.chapters.count > 1, let c = r.chapter, v.a == c.start { Text(c.title).font(.system(.headline, design: .serif)) } else if v.a > 0, r.breaks.contains(v.a - 1) { SceneBreak() }
            ForEach(Para.split(r, v.a, v.b)) { p in
                Text(line(p, v.sent, id)).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                if r.breaks.contains(p.b), p.b < v.b { SceneBreak() }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // the text may be longer than its place: it is cut off softly at the bottom
        return Color.clear.overlay(alignment: .top) { text }.clipped().frame(maxWidth: 640)
        .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.78), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .environment(\.openURL, OpenURLAction { u in if u.scheme == "atomjump", let i = Int(u.absoluteString.dropFirst(9)) { r.jump(i) }; return .handled })
    }
    private func line(_ p: Para, _ sent: ClosedRange<Int>, _ id: String) -> AttributedString {
        var t = AttributedString()
        for i in p.a...p.b {
            var w = AttributedString(r.words[i]); w.link = URL(string: "atomjump:\(i)"); let now = i >= r.cur && i <= r.last
            w.foregroundColor = now || sent.contains(i) ? palette.ink : palette.muted; w.font = Fonts.font(id, 17)
            if now { w.backgroundColor = palette.accent.opacity(0.26) }
            t += w; if i < p.b { t += AttributedString(" ") }
        }
        return t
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
            Bar(value: Double(r.spot - a) / Double(max(1, b - a - 1)), color: palette.accent, height: 6)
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
                small("backward.fill", "Back") { r.backSentence() }.keyboardShortcut(.leftArrow, modifiers: [])
                Button { r.toggle() } label: { Image(systemName: r.playing ? "pause.fill" : "play.fill").font(.system(size: 26, weight: .bold)).foregroundStyle(palette.dark ? Color.black.opacity(0.88) : .white).frame(width: snug ? 60 : 70, height: snug ? 60 : 70).background(palette.accent, in: Circle()) }.buttonStyle(Press()).accessibilityLabel(r.playing ? "Pause" : "Read").frame(maxWidth: .infinity)
                small("forward.fill", "Skip") { r.nextSentence() }.keyboardShortcut(.rightArrow, modifiers: [])
                small("speaker.wave.2.fill", "Hear") { r.pause(); model.hear(r.words[r.cur]) }
            }
            HStack(spacing: 14) {
                step("minus", "Slower") { r.speed(r.wpm - 25) }.disabled(r.wpm <= 50)
                Button { r.pause(); sheet = .look } label: { VStack(spacing: 0) { Text("\(r.wpm)").font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit(); Text("words a minute").font(.caption2).foregroundStyle(palette.muted) }.frame(maxWidth: 150) }.buttonStyle(.plain).accessibilityLabel("\(r.wpm) words a minute. Change words and speed.")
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

/// “Chapter Four: The Storm” on two lines, before the first word of the chapter.
struct ChapterCard: View {
    let title: String
    @Environment(\.palette) private var palette
    var body: some View {
        let cut = title.range(of: #"^(chapter|part|book|act|stave)?\s*[\w-]+([ -]\w+)?\s*[:.–—]\s+"#, options: [.regularExpression, .caseInsensitive])
        let small = cut.map { title[$0].trimmingCharacters(in: CharacterSet(charactersIn: " :.–—")) }, big = cut.map { String(title[$0.upperBound...]) } ?? title
        VStack(spacing: 6) {
            if let small { Text(small).font(.subheadline.weight(.semibold)).foregroundStyle(palette.accent) }
            Text(big).font(.system(.largeTitle, design: .serif, weight: .bold)).foregroundStyle(palette.ink).multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.6)
        }.padding(.horizontal, 12)
    }
}

/// One word (or two or three) with its middle letter always in the same spot.
struct WordStage: View {
    let r: Reader, look: Look, still: Bool
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        GeometryReader { g in
            let t = Array(r.text), p = Self.pivot(t), id = look.font ?? "serif", kern = r.prefs.ls / 100, want = r.prefs.size * (g.size.width > 700 && g.size.height > 300 ? 1.45 : 1)
            let left = String(t[..<p]), mid = String(t[p]), right = String(t[(p + 1)...])
            let size = Self.fit(left, mid, right, id, want, kern, g.size.width - 12, r.prefs.bold), font = Fonts.font(id, size, bold: false)
            let hot = r.prefs.pivotOn ? (look.pivot.flatMap { $0.isEmpty ? nil : Color(hex: $0) } ?? palette.accent) : palette.ink
            HStack(spacing: 0) {
                piece(left, 0, t, id, size).frame(maxWidth: .infinity, alignment: .trailing)
                Text(mid).foregroundStyle(hot)
                piece(right, p + 1, t, id, size).frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(font).kerning(kern * size).lineLimit(1).fixedSize(horizontal: false, vertical: true).foregroundStyle(palette.ink)
            .modifier(WordFX(kind: look.wfx ?? "", color: hot)).modifier(WordFade(on: look.wfx == "fade" && !still && !calm, word: r.cur))
            .frame(width: g.size.width, height: g.size.height)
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
/// Each new word comes up softly. Only its see-through-ness is animated, so it never slides.
struct WordFade: ViewModifier {
    let on: Bool, word: Int
    func body(content: Content) -> some View {
        if on { content.keyframeAnimator(initialValue: 1.0, trigger: word) { v, o in v.opacity(o) } keyframes: { _ in LinearKeyframe(0.35, duration: 0.001); LinearKeyframe(1.0, duration: 0.12) } } else { content }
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
                        if r.chapters.isEmpty { Button("Start over") { r.jump(r.start); dismiss() } }
                        ForEach(r.chapters) { c in
                            Button { r.jump(c.start); dismiss() } label: {
                                HStack { Text(c.title).fontWeight(c.i == r.chapter?.i ? .bold : .regular).foregroundStyle(c.i == r.chapter?.i ? palette.accent : palette.ink); Spacer(); if c.mins > 0 { Text(BookInfo.time(c.mins)).font(.footnote.monospacedDigit()).foregroundStyle(palette.muted) } }.contentShape(Rectangle())
                            }.id(c.i)
                        }
                    }
                }.buttonStyle(.plain).scrollContentBackground(.hidden).background(palette.bg.ignoresSafeArea()).task { guard let c = r.chapter, c.i > 5 else { return }; for _ in 0..<2 { proxy.scrollTo(c.i, anchor: .center); try? await Task.sleep(for: .milliseconds(30)) } }
            }.navigationTitle(r.title).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

struct Para: Identifiable {
    var a: Int; var b: Int; var id: Int { a }
    @MainActor static func split(_ r: Reader, _ a: Int, _ b: Int) -> [Para] {
        var out: [Para] = [], s = a
        for i in a...max(a, b) where r.ends.contains(i) || i == b || i - s > 220 { out.append(Para(a: s, b: i)); s = i + 1 }
        return out
    }
}
struct SceneBreak: View {
    @Environment(\.palette) private var palette
    var body: some View { Text("•  •  •").font(.footnote.weight(.bold)).foregroundStyle(palette.muted).frame(maxWidth: .infinity).accessibilityHidden(true) }
}

/// The chapter as a normal page. Tap a word to start there.
struct PageSheet: View {
    let r: Reader
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var placed = false
    private var paras: [Para] { let a = r.chapter?.start ?? 0; return Para.split(r, a, max(a, (r.chapters.first { $0.start > a }?.start ?? r.words.count) - 1)) }
    var body: some View {
        let list = paras
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) { ForEach(list) { p in VStack(spacing: 14) { Text(line(p)).lineSpacing(5).frame(maxWidth: .infinity, alignment: .leading); if r.breaks.contains(p.b) { SceneBreak() } }.id(p.a) } }.padding(20).frame(maxWidth: 720).frame(maxWidth: .infinity).opacity(placed ? 1 : 0)
                }
                .task {     // open at your place: the words show once they are there
                    if let k = list.lastIndex(where: { $0.a <= r.cur }), k > 4 { let p = list[k]; for _ in 0..<2 { proxy.scrollTo(p.a, anchor: .center); try? await Task.sleep(for: .milliseconds(25)) } }
                    withAnimation(.easeOut(duration: 0.12)) { placed = true }
                }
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
                AtomView(look: model.look, float: true, part: .init(enter: "arrive", then: "proud", mood: "happy")).frame(height: 116)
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
