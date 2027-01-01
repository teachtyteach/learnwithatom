import SwiftUI
import UniformTypeIdentifiers

struct BookCover: View {
    let b: BookInfo
    private static let colors = ["#7a4e8c", "#3f6d8e", "#8e5a3f", "#3f8e6a", "#8e3f55", "#5b6b2f"]
    var body: some View {
        GeometryReader { g in
            if b.cover, let i = Shelf.cover(b.id) { Image(uiImage: i).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
            } else { Self.made(b.title, b.author, b.color, g.size.width) }
        }
        .aspectRatio(2 / 3, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous)).shadow(color: .black.opacity(0.22), radius: 5, y: 3).accessibilityHidden(true)
    }
    /// A book without a picture gets its place on the front.
    static func made(_ title: String, _ by: String, _ k: Int, _ w: CGFloat) -> some View {
        let h = w * 1.5, at = Worlds.place(title)
        var b = Worlds.Box(); b.w = w; b.h = h; b.ground = h * 0.86; b.fx = w * 0.56; b.fy = h * 0.55; b.s = w * 0.66
        return ZStack(alignment: .top) {
            if let d = Worlds.scene(at.n, b, Palette.make(at)) { d.base; WorldPicture(d: d) } else { Rectangle().fill(Color(hex: colors[abs(k) % colors.count])) }
            LinearGradient(colors: [Color(hex: at.sky[0]).opacity(0.85), Color(hex: at.sky[0]).opacity(0)], startPoint: .top, endPoint: .center)
            VStack(alignment: .leading, spacing: 0) {
                Tx(title).font(Font(Archivo.ui(max(9, w * 0.135), 900, 100) as CTFont)).lineLimit(4).minimumScaleFactor(0.55).multilineTextAlignment(.leading)
                Spacer(minLength: 0); Text(by.components(separatedBy: " ").last ?? "").font(Font(Archivo.ui(max(7, w * 0.085), 700) as CTFont)).lineLimit(1)
            }.foregroundStyle(.white).padding(w * 0.09).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }.frame(width: w, height: h).clipped()
    }
}

// MARK: - Home

struct ReadHomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var today = false
    @State private var next: (() -> Void)?
    @State private var to: Stop?
    @State private var looking = false
    @State private var box = false
    private enum Stop: String, Identifiable { case me, season, stories, fun; var id: String { rawValue } }
    private var web: Bool { (Engine.read.get(ReadPrefs.self, "settings") ?? ReadPrefs()).web }
    private var place: World { Worlds.place(model.reading?.book?.title) }

    var body: some View {
        GeometryReader { g in if let h = model.reading { page(h, Fit(g.size), g.size.width) } }
            .pageSides()
            .backgroundPreferenceValue(Places.self) { m in GeometryReader { g in backdrop(g, m) }.ignoresSafeArea() }
            .sheet(isPresented: $today, onDismiss: { let n = next; next = nil; n?() }) { ReadToday(then: $next, season: { to = .season }, open: { box = true }).themed(palette).environmentObject(model) }
            .sheet(isPresented: $box) { BoxSheet().presentationDetents([.height(440)]).themed(palette).environmentObject(model) }
            .sheet(isPresented: $looking) { ArticleSheet { b in Task { @MainActor in if let id = try? Shelf.add(b) { model.open(id) } } }.findsStrip().themed(palette).environmentObject(model) }
            .navigationDestination(item: $to) { s in switch s { case .me: ReadMeView(); case .season: SeasonView(); case .stories: ClassLibraryView(); case .fun: BreakView() } }
            #if DEBUG
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("demo-fun"))) { _ in to = .fun }
            .onAppear { if ["me", "today"].contains(Demo.open) { let o = Demo.open; Demo.open = ""; if o == "me" { to = .me } else { today = true } } }
            #endif
    }

    private func page(_ h: ReadHome, _ f: Fit, _ width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if f.wide { HStack(alignment: .top, spacing: 12) { title(h, f).placed("title").frame(maxWidth: width * 0.52, alignment: .leading); Spacer(minLength: 0); top(h, f) } } else { top(h, f); title(h, f).placed("title").padding(.top, f.low ? 2 : 12) }
            Spacer(minLength: 16)
            deck(h, f).placed("deck")
        }.padding(.top, 4).padding(.bottom, f.low ? 8 : 14)
    }
    private func top(_ h: ReadHome, _ f: Fit) -> some View {
        let open = h.missions.filter { !$0.done }.count
        return HStack(spacing: 10) {
            Button { to = .me } label: {
                HStack(spacing: 9) {
                    ArtImage(name: h.img).frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 6) { Tx(h.rank).font(.a(18, 800)).lineLimit(1).minimumScaleFactor(0.7); Meter(value: h.hi > h.lo ? (h.words - h.lo) / (h.hi - h.lo) : 1).frame(width: 104) }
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
    private func title(_ h: ReadHome, _ f: Fit) -> some View {
        let t = h.book?.title ?? "Pick a story", size: CGFloat = f.wide ? (f.low ? 36 : 62) : f.low ? 34 : f.big ? 70 : 44
        return VStack(alignment: .leading, spacing: 5) {
            Text(t).font(.a(t.count > 20 ? size * 0.8 : size, 900, 104)).kerning(-0.5).lineLimit(f.low ? 1 : 2).minimumScaleFactor(0.6).lineSpacing(-4)
            Tx(h.book.map { $0.author.isEmpty ? $0.left : $0.author } ?? "Every book is its own world.").font(.a(f.big || f.wide && !f.low ? 21 : 17, 700)).lineLimit(1)
        }.padding(.leading, 3).foregroundStyle(palette.ink).accessibilityElement(children: .combine)
    }

    private func deck(_ h: ReadHome, _ f: Fit) -> some View {
        VStack(alignment: .leading, spacing: f.low ? 8 : 12) {
            if h.boxes > 0 { Button { box = true } label: { HStack(spacing: 8) { Tx("Mystery box: open it"); Image(systemName: "gift.fill").font(.system(size: 14, weight: .black)) } }.buttonStyle(Pill(fill: Tone.gold, ink: Tone.ink)).placed("strip") } else { goal(h).placed("strip") }
            if f.wide { HStack(alignment: .top, spacing: 14) { play(h, f).frame(maxWidth: .infinity); tiles(h, f).frame(maxWidth: .infinity) } } else { play(h, f); tiles(h, f) }
        }
    }
    /// Today's words: a ring that closes.
    private func goal(_ h: ReadHome) -> some View {
        let done = h.day >= h.goal, part = min(1, Double(h.day) / Double(max(1, h.goal)))
        return Button { today = true } label: {
            HStack(spacing: 10) {
                ZStack { Circle().stroke(palette.ink.opacity(0.26), lineWidth: 5); Circle().trim(from: 0, to: part).stroke(done ? palette.good : palette.btn, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90)); if done { Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(palette.good) } }.frame(width: 26, height: 26)
                Tx(done ? "Goal done. \(h.day.formatted()) words" : "\(h.day.formatted()) of \(h.goal.formatted()) words today").monospacedDigit()
            }.padding(.leading, -6)
        }.buttonStyle(Pill())
    }
    private func play(_ h: ReadHome, _ f: Fit) -> some View {
        let big = f.big || f.wide && !f.low, b = h.book
        return Button { if let b { model.open(b.id) } else { to = .stories } } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Tx(b == nil ? "Find a book" : b?.state == "done" ? "Read it again" : b?.pos == 0 ? "Start reading" : "Keep reading").font(.big(big ? 36 : f.low ? 23 : 28)).lineLimit(1).minimumScaleFactor(0.6)
                    Tx(b?.left ?? "18 stories, ready to go").font(.a(big ? 19 : 16, 700)).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Image(systemName: b == nil ? "book.fill" : "play.fill").font(.system(size: big ? 25 : f.low ? 16 : 20, weight: .black)).foregroundStyle(palette.btn).offset(x: b == nil ? 0 : 1.5).frame(width: big ? 66 : f.low ? 40 : 50, height: big ? 66 : f.low ? 40 : 50).background(palette.btnInk, in: Circle())
            }.padding(.leading, 22).padding(.trailing, 16).frame(height: big ? 112 : f.low ? 64 : 82)
        }.buttonStyle(Slab(radius: f.low ? 22 : 27)).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
    }
    private func tiles(_ h: ReadHome, _ f: Fit) -> some View {
        let big = f.big || f.wide && !f.low, s: CGFloat = big ? 32 : f.low ? 20 : 25
        return HStack(spacing: big ? 14 : 10) {
            GameTile(color: Tone.cream, name: "Stories", big: big) { to = .stories } art: { SignIcon(name: "books.vertical.fill", size: s) }
            if web { GameTile(color: Tone.sky, name: "Articles", big: big) { looking = true } art: { SignIcon(name: "newspaper.fill", size: s) } }
            GameTile(color: Tone.gold, name: "Break room", big: big) { to = .fun } art: { SignIcon(name: "gamecontroller.fill", size: s) }
        }.frame(height: big ? 117 : f.low ? 70 : 92)
    }

    private func backdrop(_ g: GeometryProxy, _ m: [String: Anchor<CGRect>]) -> some View {
        let W = g.size.width, H = g.size.height
        return ZStack {
            if let a = m["title"], let b = m["deck"] {
                let t = g[a], d = g[b], p = plan(W, H, t, d, m["strip"].map { g[$0] })
                if palette.picture {
                    ThemeBackground()
                    LinearGradient(stops: [.init(color: palette.bg.opacity(0.6), location: 0), .init(color: palette.bg.opacity(0), location: 0.3), .init(color: palette.bg.opacity(0), location: max(0.35, d.minY / H - 0.2)), .init(color: palette.bg.opacity(0.88), location: min(0.96, d.minY / H + 0.05)), .init(color: palette.bg, location: 1)], startPoint: .top, endPoint: .bottom)
                } else if let k = p.0 { k.base; WorldPicture(d: k) } else { palette.bg }
                if !model.prefs.simple, let s = p.1 { SceneAtom(look: model.look, size: s.size, turn: s.rot, part: .init(enter: "arrive", mood: AtomActor.mood(model.reading?.streak ?? 0))).position(x: s.x, y: s.y) }
            } else { palette.bg }
        }.frame(width: W, height: H)
    }
    private func plan(_ W: CGFloat, _ H: CGFloat, _ t: CGRect, _ d: CGRect, _ strip: CGRect?) -> (Sketch?, Sketch.Spot?) {
        let wide = W > 700 && W > H, top = t.maxY + 4, ground = d.minY - (wide ? 30 : 14), room = max(60, ground - top), ww = d.width + 32, x0 = d.minX - 16
        var b = Worlds.Box(); b.w = W; b.h = H; b.top = top; b.ground = ground; b.tx = t.maxX + 10; b.ty = t.minY
        if wide { b.fx = x0 + ww * 0.68; b.fy = ground * 0.5; b.s = min(W * 0.36, ground * 0.72) } else { b.ph = true; b.fx = x0 + ww * 0.6; b.fy = top + room * 0.42; b.s = max(100, min(ww * 0.66, room * 0.86)) }
        guard let k = Worlds.scene(place.n, b, palette) else { return (nil, nil) }
        guard var a = k.atom else { return (k, nil) }
        let z: Double = max(74, a.size); a.size = z; a.x = max(z * 0.5, min(Double(d.maxX) + 16 - z * 0.5, a.x)); var floor = Double(ground)
        if let r = strip, a.x - z * 0.55 < Double(r.maxX) { floor = min(floor, Double(r.minY) - z * 0.5) }
        a.y = max(z * 0.6, min(floor, a.y))
        return (k, a)
    }
}

struct ReadToday: View {
    @Binding var then: (() -> Void)?
    let season: () -> Void, open: () -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 14) {
            HStack { Tx("Today").font(.big(30)); Spacer(); CloseButton { dismiss() } }.padding(.top, 18)
            if let h = model.reading {
                ScrollView {
                    VStack(spacing: 12) {
                        Card(padding: 16) {
                            VStack(alignment: .leading, spacing: 9) {
                                HStack { Tx("Daily goal").font(.a(17, 800)); Spacer(); Tx("\(h.day.formatted()) of \(h.goal.formatted()) words").font(.a(14, 700)).monospacedDigit().foregroundStyle(palette.muted) }
                                Meter(value: Double(h.day) / Double(max(1, h.goal)), tall: 12)
                            }
                        }
                        MissionCard(today: h.missions.map { ($0.text, $0.have, $0.of) }, week: (h.weekly.text, h.weekly.have, h.weekly.of), snug: false)
                        if let e = h.event { Card(padding: 14) { VStack(spacing: 8) { HStack { Glyph(icon: "sparkles", size: 28, color: Color(hex: e.color)); Tx(e.name).font(.a(16, 800)); Spacer(); Tx(e.left <= 0 ? "Last day" : "\(e.left) days left").font(.a(13.5, 650)).foregroundStyle(palette.muted) }; Bar(value: Double(e.have) / Double(max(1, e.of)), color: Color(hex: e.color), height: 8) } } }
                        Button { go { season() } } label: { SeasonBar(s: h.season) }.buttonStyle(Press())
                        Button { if h.boxes > 0 { go { open() } } } label: {
                            HStack(spacing: 13) { Image(systemName: "gift.fill").font(.system(size: 21, weight: .bold)).foregroundStyle(Tone.ink).frame(width: 48, height: 48).background(Tone.gold, in: RoundedRectangle(cornerRadius: 15, style: .continuous)); Tx(h.boxes > 0 ? "Open your mystery box" : h.boxDays == 1 ? "Mystery box: 1 more day of missions" : "Mystery box: \(h.boxDays) more days of missions").font(.a(16, 750)).multilineTextAlignment(.leading); Spacer(minLength: 0) }
                                .padding(12).background(palette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous)).contentShape(Rectangle())
                        }.buttonStyle(Press())
                    }.padding(.bottom, 20)
                }.scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
            }
        }
        .padding(.horizontal, 18).frame(maxHeight: .infinity, alignment: .top).background(palette.bg.ignoresSafeArea())
        .presentationDetents([.height(600), .large]).presentationCornerRadius(30)
    }
    private func go(_ f: @escaping () -> Void) { then = f; dismiss() }
}

/// Reading's own Me page.
struct ReadMeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var s: ReadStatsView.Info?
    @State private var to: String?
    var body: some View {
        GeometryReader { g in
            let f = Fit(g.size)
            if let s, let h = model.reading {
                let rank = RankTop(rank: h.rank, img: h.img, value: h.hi > h.lo ? (h.words - h.lo) / (h.hi - h.lo) : 1, text: h.nextRank.isEmpty ? "Top rank" : "\(Int(h.hi - h.words).formatted()) words to \(h.nextRank)", low: f.low)
                let numbers = HStack(spacing: 10) { BigNumber(value: s.words.formatted(), text: "words read", color: Tone.sky) { to = "stats" }; BigNumber(value: "\(s.books)", text: s.books == 1 ? "book finished" : "books finished", color: Tone.peach) { to = "stats" } }
                let journal = Button { to = "journal" } label: { OptionRow(icon: "book.closed.fill", title: "Reading journal", text: "What you wrote about each chapter").background(palette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous)) }.buttonStyle(Press())
                if f.wide { HStack(alignment: .top, spacing: 18) { VStack(spacing: 14) { rank; numbers; journal }.frame(maxWidth: .infinity); WeekChart(streak: h.streak, week: s.week).frame(maxHeight: 420) }.frame(maxHeight: .infinity)
                } else { VStack(spacing: f.low ? 10 : 16) { rank; numbers; WeekChart(streak: h.streak, week: s.week).frame(maxHeight: f.big ? 460 : 290); journal; Spacer(minLength: 0) } }
            }
        }
        .pageSides().padding(.bottom, 10).background { ThemeBackground() }.navigationBarTitleDisplayMode(.inline).toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button { to = "stats" } label: { Tx("More stats").font(.a(16, 800)) } }
            ToolbarItem(placement: .topBarTrailing) { Button { to = "settings" } label: { Image(systemName: "gearshape.fill") }.accessibilityLabel(L("Settings and backup")) }
        }
        .onAppear { s = Engine.read.get(ReadStatsView.Info.self, "stats") }
        .navigationDestination(item: $to) { t in switch t { case "journal": JournalView(); case "settings": SettingsView(); default: ReadStatsView() } }
        #if DEBUG
        .onAppear { if ["stats", "settings"].contains(Demo.after) { to = Demo.after; Demo.after = "" } }
        #endif
    }
}

// MARK: - Library

struct LibraryView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var books: [BookInfo] = []
    @State private var find = ""
    @State private var show = "all"
    @State private var page: String?
    @State private var picking = false
    @State private var pasting = false
    @State private var looking = false
    private var web: Bool { (Engine.read.get(ReadPrefs.self, "settings") ?? ReadPrefs()).web }
    @State private var busy = false
    @State private var problem: String?
    @State private var removing: BookInfo?
    @State private var renaming: BookInfo?
    @State private var newName = ""
    private var list: [BookInfo] { books.filter { (show == "all" || $0.state == show) && (find.isEmpty || $0.title.localizedCaseInsensitiveContains(find) || $0.author.localizedCaseInsensitiveContains(find)) } }

    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground()
                if books.isEmpty { empty } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            if books.count > 3 { Picker(L("Show"), selection: $show) { Tx("All").tag("all"); Tx("Reading").tag("reading"); Tx("New").tag("new"); Tx("Finished").tag("done") }.pickerStyle(.segmented) }
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: UIDevice.current.userInterfaceIdiom == .pad ? 150 : 98, maximum: UIDevice.current.userInterfaceIdiom == .pad ? 210 : 150), spacing: 16)], alignment: .leading, spacing: 18) { ForEach(list) { b in tile(b) } }
                            if list.isEmpty { Tx(find.isEmpty ? "Nothing here yet." : "No matches.").foregroundStyle(palette.muted).padding(.top, 30) }
                        }.padding(.vertical, 16).pageSides().frame(maxWidth: 1000).frame(maxWidth: .infinity)
                    }.scrollBounceBehavior(.basedOnSize)
                }
                if busy { ProgressView("Opening your book…").padding(24).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)) }
            }
            .navigationTitle(L("Books")).navigationBarTitleDisplayMode(.large)
            .toolbar { ToolbarItem(placement: .primaryAction) { Menu { adds } label: { Image(systemName: "plus") }.accessibilityLabel(L("Add a book")) } }
            .modifier(SearchIfNeeded(on: books.count > 11, text: $find))
            .navigationDestination(item: $page) { p in if p == "free" { FreeBooksView() } else { ClassLibraryView() } }
            .sheet(isPresented: $pasting) { PasteSheet { b in add { b } }.themed(palette).environmentObject(model) }
            .sheet(isPresented: $looking) { ArticleSheet { b in add { b } }.findsStrip().themed(palette).environmentObject(model) }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.epub, .pdf, .plainText, .html, UTType(filenameExtension: "md") ?? .plainText]) { r in if case .success(let u) = r { add { try Importer.open(u) } } }
            .alert(L("That didn’t work"), isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) { Button(L("OK")) {} } message: { Tx(problem ?? "") }
            .alert(L("Remove this book?"), isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) { Button(L("Remove"), role: .destructive) { if let b = removing { Shelf.remove(b.id); load() } }; Button(L("Cancel"), role: .cancel) {} } message: { Tx("Your place, bookmarks and recaps for it go away too. Your words still count.") }
            .alert(L("Rename"), isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) { TextField(L("Title"), text: $newName); Button(L("Save")) { if let b = renaming { Engine.read.raw("rename", [b.id, newName]); load() } }; Button(L("Cancel"), role: .cancel) {} }
            .onAppear(perform: load).onChange(of: model.reader == nil) { _, closed in if closed { load() } }
            #if DEBUG
            .onAppear { if ["classlib", "free"].contains(Demo.open) { page = Demo.open; Demo.open = "" }; if Demo.open.hasPrefix("web:") { looking = true } }
            #endif
        }
    }
    @ViewBuilder private var adds: some View {
        Button { page = "class" } label: { Label(L("Stories and classics"), systemImage: "books.vertical") }
        Button { page = "free" } label: { Label(L("Find free books"), systemImage: "magnifyingglass") }
        if web { Button { looking = true } label: { Label(L("Topics and articles"), systemImage: "globe") } }
        Button { picking = true } label: { Label(L("Open a file (EPUB, PDF, text)"), systemImage: "folder") }
        Button { pasting = true } label: { Label(L("Paste text"), systemImage: "doc.on.clipboard") }
    }
    /// Nothing on the shelf yet: a few clear ways to start, all in one place.
    private var empty: some View {
        GeometryReader { g in
            let tall = g.size.height > 520
            ScrollView {
                VStack(spacing: tall ? 18 : 10) {
                    VStack(spacing: tall ? 10 : 4) {
                        AtomView(look: model.look, float: true, part: .init(life: "read", enter: "arrive")).frame(width: tall ? 130 : 78, height: tall ? 140 : 84)
                        Tx("What do you want to read?").font(.a(22, 900, 108)).multilineTextAlignment(.center)
                    }
                    Card(padding: 0) {
                        VStack(spacing: 0) {
                            way("books.vertical.fill", "Stories and classics", "18 to pick from. No internet needed.") { page = "class" }; line
                            way("magnifyingglass", "Find free books", "Thousands of older books") { page = "free" }; line
                            if web { way("globe", "Topics and articles", "Wikipedia, or any web link") { looking = true }; line }
                            way("folder.fill", "Open a file", "EPUB, PDF or text") { picking = true }; line
                            way("doc.on.clipboard.fill", "Paste text", "Anything you copied") { pasting = true }
                        }
                    }
                }.pageSides().padding(.vertical, 8).frame(maxWidth: 520).frame(maxWidth: .infinity, minHeight: g.size.height)
            }.scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
        }
    }
    private var line: some View { Divider().padding(.leading, 65) }
    private func way(_ i: String, _ t: String, _ s: String, _ go: @escaping () -> Void) -> some View { Button(action: go) { OptionRow(icon: i, title: t, text: s) }.buttonStyle(Press()) }
    private func tile(_ b: BookInfo) -> some View {
        Button { model.open(b.id) } label: {
            VStack(alignment: .leading, spacing: 5) {
                BookCover(b: b).overlay(alignment: .bottomTrailing) { if b.state == "done" { Image(systemName: "checkmark.circle.fill").font(.title3).symbolRenderingMode(.palette).foregroundStyle(.white, palette.good).padding(5) } }
                Text(b.title).font(.a(13, 700)).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                Bar(value: Double(b.pct) / 100, color: palette.accent, height: 4)
            }.contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityLabel(L("\(b.title). \(b.left)"))
        .contextMenu { Button { newName = b.title; renaming = b } label: { Label(L("Rename"), systemImage: "pencil") }; Button(role: .destructive) { removing = b } label: { Label(L("Remove"), systemImage: "trash") } }
    }
    private func load() { books = Engine.read.get([BookInfo].self, "books") ?? [] }
    private func add(_ make: @escaping @Sendable () throws -> NewBook) {
        busy = true
        Task {
            do { let b = try await Task.detached(priority: .userInitiated) { try make() }.value; let id = try Shelf.add(b); busy = false; load(); model.open(id) }
            catch { busy = false; problem = error.localizedDescription }
        }
    }
}
private struct SearchIfNeeded: ViewModifier { var on: Bool; @Binding var text: String; func body(content: Content) -> some View { if on { content.searchable(text: $text, prompt: "Title or author") } else { content } } }

struct PasteSheet: View {
    var done: (NewBook) -> Void
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var text = ""
    @FocusState private var typing: Bool
    private var count: Int { text.split(whereSeparator: \.isWhitespace).count }
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                TextField(L("Title (optional)"), text: $title).padding(14).background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                TextEditor(text: $text).focused($typing).scrollContentBackground(.hidden).padding(10).background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous)).accessibilityLabel(L("Text to read"))
                HStack { PasteButton(payloadType: String.self) { s in Task { @MainActor in text = s.joined(separator: "\n\n") } }; Spacer(); Tx("\(count.formatted()) words").font(.a(13, 550).monospacedDigit()).foregroundStyle(palette.muted) }
            }.padding(18).background(palette.bg.ignoresSafeArea()).navigationTitle(L("Paste text")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(L("Read")) { let first = text.split(whereSeparator: \.isWhitespace).prefix(5).joined(separator: " "); dismiss(); done(NewBook(title: title.trimmingCharacters(in: .whitespaces).isEmpty ? first : title, chapters: [.init(title: "", text: text)])) }.disabled(count == 0) }
            }
        }
    }
}

struct ClassLibraryView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var list: [LibraryBook] = []
    @State private var have: [String: String] = [:]
    var body: some View {
        List {
            section("Short stories", list.filter { $0.shelf == "stories" }); section("Classic books", list.filter { $0.shelf != "stories" })
        }
        .listSectionSpacing(12).pageList().navigationTitle(L("Stories and classics")).navigationBarTitleDisplayMode(.inline)
        .overlay { if list.isEmpty { ProgressView() } }
        .task { let ids = Set((Engine.read.get([BookInfo].self, "books") ?? []).map(\.id)); have = (Engine.read.get([String: String].self, "have") ?? [:]).filter { ids.contains($0.value) }; list = await Shelf.classLibrary() }
    }
    private func section(_ t: String, _ l: [LibraryBook]) -> some View {
        Section(L(l.isEmpty ? "" : t)) {
            ForEach(l) { b in
                Button { read(b) } label: {
                    HStack(spacing: 13) {
                        BookCover.made(b.title, b.author, k(b), 46).frame(width: 46, height: 69).clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(b.title).font(.a(17, 800)).lineLimit(2); Text(b.blurb).font(.a(15, 550)).foregroundStyle(palette.muted).fixedSize(horizontal: false, vertical: true)
                            Tx("\(b.author) · \(BookInfo.time(max(1, b.words / max(50, wpm))))" + (b.grade.map { " · Grade \($0)" } ?? "")).font(.a(12.5, 550)).foregroundStyle(palette.muted)
                        }
                        Spacer(minLength: 0); Tx(have[b.id] == nil ? "Read" : "Open").font(.a(15, 800)).foregroundStyle(palette.accent)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
    }
    private var wpm: Int { model.reading == nil ? 150 : 180 }
    private func k(_ b: LibraryBook) -> Int { list.firstIndex { $0.id == b.id } ?? 0 }
    private func read(_ b: LibraryBook) {
        if let id = have[b.id] { model.open(id); return }
        guard let id = try? Shelf.add(NewBook(title: b.title, author: b.author, chapters: b.chapters, color: k(b), library: b.id)) else { return }
        have[b.id] = id; model.open(id)
    }
}

struct FreeBooksView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var words = ""
    @State private var hits: [FreeBooks.Hit] = []
    @State private var note = "Thousands of older books are free for everyone. Search by title or author."
    @State private var busy = false
    @State private var getting: Int?
    @FocusState private var typing: Bool
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                HStack { Image(systemName: "magnifyingglass").foregroundStyle(palette.muted); TextField(L("Treasure Island, Poe, Verne…"), text: $words).focused($typing).submitLabel(.search).autocorrectionDisabled().onSubmit(search) }.padding(.horizontal, 14).frame(height: 48).background(palette.surface, in: Capsule())
                Button(L("Find"), action: search).font(.a(17, 700)).disabled(words.trimmingCharacters(in: .whitespaces).isEmpty || busy)
            }.pageSides().padding(.top, 6)
            if hits.isEmpty { Spacer(); if busy { ProgressView("Looking…") } else { Tx(note).multilineTextAlignment(.center).foregroundStyle(palette.muted).padding(.horizontal, 36); HStack(spacing: 8) { ForEach(["Sherlock Holmes", "Poe", "Jules Verne"], id: \.self) { t in Button(L(t)) { words = t; search() }.font(.a(15, 700)).padding(.horizontal, 14).padding(.vertical, 9).background(palette.surface, in: Capsule()).buttonStyle(Press()) } }.padding(.top, 6) }; Spacer(); Spacer()
            } else {
                List(hits) { h in
                    Button { get(h) } label: {
                        HStack(spacing: 13) {
                            BookCover.made(h.name, h.by, h.id, 40).frame(width: 40, height: 60).clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) { Text(h.name).font(.a(17, 800)).lineLimit(2); Text(h.by).font(.a(15, 550)).foregroundStyle(palette.muted).lineLimit(1) }
                            Spacer(minLength: 0); if getting == h.id { ProgressView() } else { Tx("Read").font(.a(15, 800)).foregroundStyle(palette.accent) }
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain).disabled(getting != nil).listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
                }.scrollContentBackground(.hidden).contentMargins(.top, 4, for: .scrollContent).modifier(ListSides())
            }
        }
        .background { ThemeBackground() }.navigationTitle(L("Find free books")).navigationBarTitleDisplayMode(.inline)
    }
    private func search() {
        let q = words.trimmingCharacters(in: .whitespaces); guard !q.isEmpty, !busy else { return }
        typing = false; busy = true; hits = []
        Task { do { hits = try await FreeBooks.search(q); if hits.isEmpty { note = "No free books found. Try just the title, or the author’s last name." } } catch { note = error.localizedDescription }; busy = false }
    }
    private func get(_ h: FreeBooks.Hit) {
        getting = h.id
        Task { do { let id = try Shelf.add(try await FreeBooks.get(h)); model.open(id) } catch { model.say("Couldn’t get that book. Try another one.") }; getting = nil }
    }
}

struct JournalView: View {
    private struct Book: Decodable, Identifiable { struct Note: Decodable, Identifiable { var id: Int; var chapter: String; var ask: String; var text: String; var day: String }; var id: String; var title: String; var notes: [Note] }
    @Environment(\.palette) private var palette
    @State private var list: [Book] = []
    private var plain: String { list.map { b in b.title + "\n\n" + b.notes.map { "\($0.chapter.isEmpty ? "" : $0.chapter + ", ")\($0.day)\n\($0.ask)\n\($0.text)" }.joined(separator: "\n\n") }.joined(separator: "\n\n\n") }
    var body: some View {
        List {
            ForEach(list) { b in Section(L(b.title)) { ForEach(b.notes) { n in VStack(alignment: .leading, spacing: 3) { Tx((n.chapter.isEmpty ? "" : n.chapter + " · ") + n.day).font(.a(12.5, 550)).foregroundStyle(palette.muted); Tx(n.ask).font(.a(15, 700)); Text(n.text) } } }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1)) }
        }
        .overlay { if list.isEmpty { Tx("Finish a chapter and Atom asks one quick question. Your answers land here.").multilineTextAlignment(.center).foregroundStyle(palette.muted).padding(40) } }
        .pageList().navigationTitle(L("Reading journal")).navigationBarTitleDisplayMode(.inline)
        .toolbar { if !list.isEmpty { ShareLink(item: plain).accessibilityLabel(L("Share journal")) } }
        .onAppear { list = Engine.read.get([Book].self, "journal") ?? [] }
    }
}

// MARK: - Mystery box

struct BoxPrize: Decodable, Identifiable { var cat: String; var id: String; var img: String; var name: String; var tier: String; var color: String; var dupe: Bool; var left: Int }
struct BoxSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var prize: BoxPrize?
    @State private var shake = 0
    var body: some View {
        ZStack {
            VStack(spacing: 14) {
                if let p = prize {
                    RewardPicture(cat: p.cat, id: p.id, img: p.img, colors: []).frame(width: 190, height: 150).background(Color(hex: p.color).opacity(0.18), in: RoundedRectangle(cornerRadius: 24, style: .continuous)).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)).transition(.scale(scale: 0.3).combined(with: .opacity))
                    Tx(p.tier).font(.a(15, 800)).foregroundStyle(Color(hex: p.color)); Tx(p.name).font(.a(22, 900, 108))
                    Tx(p.dupe ? "You have this one, so it turned into season points." : "New gear for Atom!").foregroundStyle(palette.muted).multilineTextAlignment(.center)
                    HStack(spacing: 10) { if !p.dupe { Button(L("Wear it")) { model.equip(p.cat, p.id); dismiss() }.buttonStyle(PrimaryButton()) }; Button(L("Done")) { dismiss() }.buttonStyle(QuietButton()) }
                } else {
                    Image(systemName: "shippingbox.fill").font(.system(size: 96)).foregroundStyle(palette.accent.gradient).rotationEffect(.degrees(shake % 2 == 0 ? -5 : 5)).animation(.easeInOut(duration: 0.09), value: shake)
                    Tx("Mystery box").font(.a(22, 900, 108)); Tx("Finish all 3 missions 5 days in a row to earn one.").foregroundStyle(palette.muted).multilineTextAlignment(.center)
                    Button(L("Open it"), action: open).buttonStyle(PrimaryButton()).disabled(shake > 0)
                }
            }.padding(24)
            if prize != nil, !model.prefs.simple { ConfettiView(emoji: "").allowsHitTesting(false) }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.surface.ignoresSafeArea())
    }
    private func open() {
        Task {
            for _ in 0..<10 { shake += 1; if model.prefs.haptics { Haptic.play("tick") }; try? await Task.sleep(for: .milliseconds(100)) }
            withAnimation(.spring(duration: 0.5, bounce: 0.4)) { prize = Engine.read.get(BoxPrize.self, "box") }
            if prize == nil { dismiss() } else { model.sound.play("rank"); model.refresh() }
        }
    }
}

// MARK: - Stats

struct ReadStatsView: View {
    struct Info: Decodable { var words: Int; var minutes: Int; var streak: Int; var longest: Int; var books: Int; var wpm: Int; var best: Int; var sitting: Int; var longestMin: Int; var fastest: Int; var goal: Int; var week: [StatsInfo.Day]; var days: [String: Int] }
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var s: Info?
    var body: some View {
        Group {
            ZStack {
                ThemeBackground()
                if let s { GeometryReader { g in let fits = MonthCard.fits(g.size.width > 700); ViewThatFits(in: .vertical) { ForEach(fits, id: \.self) { k in page(s, k).frame(maxHeight: .infinity, alignment: .top) }; ScrollView { page(s, fits[1]) }.scrollIndicators(.hidden) }.frame(maxWidth: 1000).frame(maxWidth: .infinity) } }
            }
            .navigationTitle(L("Stats")).navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: load).onChange(of: model.reading?.words) { _, _ in load() }
        }
    }
    private func load() { s = Engine.read.get(Info.self, "stats") }
    @ViewBuilder private func page(_ s: Info, _ k: MonthCard.Size) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 14) { VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "words", bars: k.bars) }.frame(minWidth: 360); MonthCard(days: s.days, full: s.goal, unit: "words", grid: k.grid).frame(minWidth: 340) }
            VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "words", bars: k.bars); MonthCard(days: s.days, full: s.goal, unit: "words", grid: k.grid) }
        }.pageSides().padding(.bottom, 10)
    }
    private func numbers(_ s: Info) -> some View {
        NumberCard(items: [(s.words.formatted(), "words"), (s.minutes < 100 ? "\(s.minutes) min" : "\(s.minutes / 60) h", "reading"), ("\(s.books)", s.books == 1 ? "book done" : "books done"), ("\(s.streak)", "day streak"), ("\(s.wpm)", "words a minute"), (s.best.formatted(), "best day")])
    }
}
