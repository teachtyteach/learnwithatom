import SwiftUI

@main
struct AtomApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene { WindowGroup { RootView().environmentObject(model) } }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var phase
    @State private var tab = "home"
    @State private var shown = false
    @AppStorage("welcomed") private var welcomed = false

    var body: some View {
        let palette = model.palette(scheme)
        ZStack {
            Color.clear
            if shown {
                tabs.zIndex(0)
                if !welcomed { WelcomeView { withAnimation(.easeOut(duration: 0.3)) { welcomed = true } }.transition(.opacity).zIndex(1) }
            }
            if model.takeoff { TakeoffView(ready: model.ready, landed: { shown = true }) { withAnimation(.easeOut(duration: 0.35)) { model.takeoff = false } }.transition(.opacity).zIndex(2) }
        }
        .themed(palette)
        .overlay(alignment: .top) { if model.session == nil, model.reader == nil, !model.takeoff { ToastView(notes: model.notes, look: model.look) } }
        .environment(\.palette, palette).environment(\.locale, Lang.now.locale)
        .sheet(isPresented: $model.choosing, onDismiss: { if let k = model.testKind { model.testKind = nil; model.start("ftest", k) } }) { TestChoice().themed(palette).environmentObject(model) }
        .fullScreenCover(isPresented: Binding(get: { model.session != nil }, set: { if !$0 { model.leave() } })) {
            SessionScreen().themed(model.palette(scheme, at: (model.session ?? model.lastSession)?.un)).environmentObject(model)
        }
        .fullScreenCover(item: Binding(get: { model.reader }, set: { if $0 == nil, model.reader != nil { model.closeBook() } })) { r in ReaderScreen(r: r).themed(palette).environmentObject(model) }
        .overlay { ZStack { if model.session == nil, model.reader == nil, let c = model.celebration { CelebrationView(c: c).environment(\.palette, palette).transition(.opacity) } }.animation(.easeOut(duration: 0.25), value: model.celebration) }
        .onChange(of: phase) { _, now in if now == .background { Store.shared.flush() }; if now == .active, model.session == nil, model.reader == nil, model.ready { if model.subject == "read" { Engine.read.raw("wake") }; model.refresh() } }
        .findsStrip()
        #if DEBUG
        .task(id: model.ready) { Trace.watch(); if model.ready { Demo.run(model) { tab = $0 } welcomed: { welcomed = true; shown = true; if !Demo.keep { model.takeoff = false } } } }
        #endif
    }

    /// The last tab goes to the other half of the app.
    private var tabs: some View {
        let read = model.subject == "read"
        return TabView(selection: Binding(get: { tab }, set: { t in if t == "other" { Fade.over { model.show(read ? "math" : "read"); tab = "home" } } else { tab = t } })) {
            HomeTab().tabItem { Label(L("Home"), systemImage: "house.fill") }.tag("home")
            if read { LibraryView().tabItem { Label(L("Books"), systemImage: "books.vertical.fill") }.tag("learn")
            } else {
                MapView().tabItem { Label(L("Map"), systemImage: "mountain.2.fill") }.tag("learn")
                GamesView().tabItem { Label(L("Games"), systemImage: "bolt.fill") }.tag("games")
            }
            LockerView().tabItem { Label(L("Locker"), systemImage: "tshirt.fill") }.tag("rewards")
            Color.clear.tabItem { Label(L(read ? "Math" : "Reading"), systemImage: read ? "function" : "book.fill") }.tag("other")
        }.id(model.subject + Lang.now.code)
    }
}

/// One short note at a time. It sits below the buttons at the top, never on them.
struct ToastView: View {
    @ObservedObject var notes: Notes
    var look: Look
    var under: CGFloat = 4
    @Environment(\.palette) private var palette
    var body: some View {
        ZStack(alignment: .top) {
            if let n = notes.now {
                HStack(spacing: 9) {
                    AtomView(look: look).frame(width: 26, height: 28)
                    Tx(n.text).font(.a(15, 700)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    if n.more > 0 { Text("+\(n.more)").font(.a(12.5, 800).monospacedDigit()).foregroundStyle(palette.onAccent).padding(.horizontal, 7).padding(.vertical, 3).background(palette.accent, in: Capsule()).accessibilityLabel(L("and \(n.more) more")) }
                }
                .padding(.leading, 12).padding(.trailing, n.more > 0 ? 10 : 16).padding(.vertical, 8).foregroundStyle(palette.ink)
                .background(palette.surface, in: Capsule()).overlay(Capsule().strokeBorder(palette.ink.opacity(0.08))).shadow(color: .black.opacity(palette.dark ? 0.4 : 0.14), radius: 12, y: 4)
                .padding(.top, under).padding(.horizontal, 24)
                .onTapGesture { notes.hide() }
                .id(n.text).transition(.offset(y: -10).combined(with: .opacity))
            }
        }
        .frame(maxWidth: 520).accessibilityElement(children: .combine)
    }
}

struct WelcomeView: View {
    var done: () -> Void
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var name = ""
    @FocusState private var typing: Bool
    var body: some View {
        ZStack {
            ThemeBackground()
            VStack(spacing: 16) {
                Spacer(minLength: 0)
                AtomView(look: model.look, float: true, part: .init(enter: "arrive", then: "wave")).frame(maxWidth: 190, maxHeight: 200)
                VStack(spacing: 8) {
                    Tx("Hi, I’m Atom!").font(.a(34, 900, 108))
                    Tx("Let’s get better at math and reading together.").font(.a(20, 550)).fixedSize(horizontal: false, vertical: true).foregroundStyle(palette.muted).multilineTextAlignment(.center)
                }
                TextField(L("Your first name (optional)"), text: $name).textContentType(.givenName).submitLabel(.done).focused($typing)
                    .font(.a(20, 550)).padding(.horizontal, 18).frame(height: 54).background(palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).padding(.top, 8)
                Button(L("Start with Math")) { finish("math") }.buttonStyle(PrimaryButton())
                Button(L("Start with Reading")) { finish("read") }.buttonStyle(QuietButton())
                Button(Lang.now.es ? "English" : "Español") { model.speakSpanish(!Lang.now.es) }.buttonStyle(Pill())
                Tx("No account. No ads. Everything stays on this device.").font(.a(13, 550)).foregroundStyle(palette.muted).multilineTextAlignment(.center)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: 420).padding(24)
        }
    }
    private func finish(_ s: String) { let n = name.trimmingCharacters(in: .whitespaces); if !n.isEmpty { model.set("name", n) }; model.show(s); done() }
}

#if DEBUG
/// Opens a screen straight from the command line, for taking pictures of the app while building it.
@MainActor enum Demo {
    static var open = "", after = "", keep = false
    static func run(_ m: AppModel, tab: @escaping (String) -> Void, welcomed: () -> Void) {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-shot"), i + 1 < a.count else { return }
        let shot = a[i + 1]; if shot == "welcome" { return }; keep = shot == "takeoff"
        if a.contains("-es") { m.speakSpanish(true) } else { m.speakSpanish(false) }
        welcomed(); if !shot.hasPrefix("r-") { m.show("math") }
        Engine.math.debug("S.name='Maya';UNITS.slice(0,4).forEach(function(u){u.topics.forEach(function(x,i){var t=T(x[0]);t.c=12;t.t=14;t.recent=Array(u.n<4||i<3?10:5).fill(true);t.rp=60})});for(var i=0;i<9;i++){var d=new Date();d.setDate(d.getDate()-i);S.days[dayKey(d)]=6+(i*5)%13;if(i)S.warmDays[dayKey(d)]=1}S.rp=computeRP();S.peak=S.rp;S.last={unit:4,topic:'writeEq'};S.look.atomc='ac_ice';" + (a.contains("-dress") ? "reqMet=function(){return true};S.look.hat='sh1';S.look.face='r_shades';S.look.atomc='ac_s3';S.look.theme='m_slope';" : "") + "save()")
        m.refresh(); m.notes.clear()
        if shot.hasPrefix("r-") { reading(m, String(shot.dropFirst(2)), a.contains("-dress"), tab); return }
        switch shot {
        case "learn", "games", "rewards": tab(shot)
        case "me", "today": Demo.open = shot; tab("home")
        case "stats", "settings": Demo.after = shot; Demo.open = "me"
        case "unit": Demo.open = "unit4"; tab("learn")
        case _ where shot.hasPrefix("home") && shot.count > 4:      // home6: the first screen in Unit 6
            let n = Double(shot.dropFirst(4)) ?? 6; Engine.math.debug("(function(){var u=UNITS.find(function(x){return x.n===\(n)});S.last={unit:u.n,topic:(u.topics.find(function(t){return !topicMastered(t[0])})||u.topics[0])[0]};save()})()"); m.refresh()
        case _ where shot.hasPrefix("unit"): Demo.open = shot; tab("learn")
        case "hats", "themes": Demo.open = shot == "hats" ? "hat" : "theme"; tab("rewards")
        case "season", "badges": Demo.open = shot; tab("rewards")
        case "num": Engine.math.debug("S.pref.lnOff=true"); m.start("practice", "twoStep")
        case "drag1", "drag2", "drag3", "drag4", "drag5":     // hands-on graphs: fresh, moved wrong, right
            let id = ["drag1": "readMB", "drag2": "sysGraph", "drag3": "reflect", "drag4": "translate", "drag5": "lineFit"][shot] ?? "readMB"
            for _ in 0..<200 { m.start("practice", id); if m.session?.q?.type == "drag" { break } }
            guard let d = m.session?.drag else { break }
            func send(_ p: [DragInfo.P]) { m.call("drag", "[" + p.map { "[\($0.x),\($0.y)]" }.joined(separator: ",") + "]") }
            if shot == "drag2" { for _ in 0..<2 { send(d.h.map { .init(x: $0.x == 5 ? 4 : $0.x + 1, y: $0.y, l: "") }) } }
            if shot == "drag3" { send(d.h.map { .init(x: $0.x == 6 ? 5 : $0.x + 1, y: $0.y, l: "") }) }
            if shot == "drag5" { send(d.ans) }
        case "t10": m.start("t10")
        case "t10r": m.start("t10"); for _ in 0..<90 where m.session?.screen == "question" {
            if m.session?.done == true { m.call("next") } else if m.session?.ln != nil { m.call("lnFlip") } else if let d = m.session?.drag { m.call("drag", "[" + d.ans.map { "[\($0.x),\($0.y)]" }.joined(separator: ",") + "]") }
            else if m.session?.q?.type == "choice" { m.call("choose", m.session?.q?.right ?? 0) } else { let a = Engine.math.eval("JSON.stringify([].concat(st.p.a).map(String))"), v = (try? JSONDecoder().decode([String].self, from: Data(a.utf8))) ?? []; if v.count > 1 { m.call("answer", v[0], v[1]) } else { m.call("answer", v.first ?? "0") } } }
            m.celebration = nil
        case "offer": Engine.math.debug("S.pref.lnOff=true;T('subst').recent=[false,false,false]"); m.start("practice", "subst"); for _ in 0..<30 where m.session?.q?.type != "pair" { m.start("practice", "subst") }; m.call("answer", "91", "92"); m.call("answer", "93", "94")
        case "gapq": m.start("gap", "subst")
        case "gap": m.start("gap", "subst"); for _ in 0..<20 where m.session?.screen == "question" { m.call("skip") }
        case "win": m.start("practice", "twoStep"); Engine.math.debug("LOCKER.fire.items.forEach(function(i){i[2]=null});LOCKER.hat.items[4][2]=null;S.look.fire='confetti';"); m.refresh(); Engine.math.debug("S.tests=S.tests||{};S.tests[UNITS[0].n]={lastRes:{}};testResults(UNITS[0],{pct:1,right:12,tot:12,passed:true,missed:[],fresh:['Atom boosters: Confetti cannon',LOCKER.hat.name+': '+LOCKER.hat.items[4][1]],rp:80})"); m.call("view")
        case "tier", "tierA": if shot == "tierA" { Demo.open = "plain" }; Engine.math.debug("S.master=null;S.rp=1500;S.peak=1500;S.look.fire='plasma';"); m.refresh(); Engine.math.debug("st.newUnlocks=unlocksBetween(10,15);showCeleb()"); m.start("practice", "twoStep")
        case "master": Engine.math.debug("S.rp=5000;S.peak=5000;S.master=true;LOCKER.fire.items.forEach(function(i){i[2]=i[2]==='Master'?i[2]:null});S.look.fire='nova'"); m.refresh(); Engine.math.debug("showMaster()"); m.start("practice", "twoStep")
        case "fire", "fire2": Engine.math.debug("LOCKER.fire.items.forEach(function(i){i[2]=null});S.look.fire='\(shot == "fire" ? "volt" : "rainbow")'"); m.refresh(); Demo.open = "fire"; tab("rewards")
        case "ln1", "ln2", "ln3", "ln4", "ln5", "ln6", "ln7", "ln8":      // line by line and the story coach, part way in
            let k = Int(shot.dropFirst(2)) ?? 1, id = [1: "bothSides", 2: "bothSides", 3: "bothSides", 4: "elim", 5: "elim"][k] ?? "sysWord"
            for _ in 0..<60 { m.start("practice", id); if m.session?.ln != nil, k < 6 || m.session?.q?.ask.contains("saves") == true { break } }
            let steps = [1: 0, 2: 1, 3: 99, 4: 0, 5: 5, 6: 1, 7: 4, 8: 6][k] ?? 0
            for _ in 0..<steps where m.session?.done != true { demoLine(m) }
            if k == 2 { m.call("lnCheck", "[\"99\"]") }
        case _ where shot.hasPrefix("st,"):      // st,topic,words in the question,steps to take,flags
            let p = shot.split(separator: ",", omittingEmptySubsequences: false).map(String.init), word = p[2].replacingOccurrences(of: "_", with: " "), f = p.count > 4 ? p[4] : ""
            Engine.math.debug("S.pref.lnOff=\(f.contains("off"));S.pref.esq=\(f.contains("es"))"); m.refresh()
            for _ in 0..<400 { m.start("practice", p[1]); let ask = m.session?.q?.ask ?? ""; if word == "drag" ? m.session?.drag != nil : ask.contains(word) && !ask.contains("mistake") { break } }
            for _ in 0..<(Int(p[3]) ?? 0) where m.session?.done != true { demoLine(m) }
            if f.contains("miss"), let q = m.session?.q { m.call("choose", q.right == 0 ? 1 : 0) }
        case "graph": m.start("practice", "sysGraph"); for _ in 0..<40 where m.session?.q?.type != "pair" || m.session?.q?.vis.contains("<svg") != true { m.start("practice", "sysGraph") }
        case "choice": m.start("practice", "numSol")
        case "power": for _ in 0..<60 { m.start("practice", "sciMult"); if m.session?.q?.choices.first?.contains("<sup>") == true { break } }
        case "shape": m.start("practice", "hyp"); for _ in 0..<40 where m.session?.q?.vis.contains("<polygon") != true { m.start("practice", "hyp") }
        case "table": m.start("practice", "slopeTable"); for _ in 0..<40 where m.session?.q?.vis.contains("<table") != true { m.start("practice", "slopeTable") }
        case "wrong": for _ in 0..<60 { m.start("practice", "bothSides"); m.call("answer", "991"); m.call("answer", "992"); if m.session?.fb?.sol?.work.isEmpty == false { break } }
        case "bench": Task { @MainActor in      // walks through the app by itself, for finding out what is slow
            @MainActor func step(_ s: String, _ go: @MainActor () -> Void) async { Trace.add("MARK " + s); go(); try? await Task.sleep(for: .milliseconds(900)) }
            try? await Task.sleep(for: .seconds(2))
            for _ in 0..<3 { await step("to read") { Fade.over { m.show("read") } }; await step("to math") { Fade.over { m.show("math") } } }
            for _ in 0..<2 { for t in ["learn", "games", "rewards", "home"] { await step("tab " + t) { tab(t) } } }
            for _ in 0..<2 { await step("practice") { m.start("practice", "twoStep") }; await step("answer") { m.call("answer", "991") }; await step("answer") { m.call("answer", "992") }; await step("next") { m.call("next") }; await step("leave") { m.leave() } }
            await step("to read") { Fade.over { m.show("read") } }; reading(m, "playing", false, tab); try? await Task.sleep(for: .seconds(3)); Trace.add("MARK playing"); try? await Task.sleep(for: .seconds(8)); await step("closed") { m.closeBook() }; Trace.add("MARK end") }
        case "right0": Engine.math.debug("S.pref.lnOff=true"); for _ in 0..<40 { m.start("practice", "twoStep"); if m.session?.q?.type == "num" { break } }
        case "right": m.start("practice", "twoStep"); Engine.math.debug("st.p=gen('twoStep');while(st.p.type!=='num')st.p=gen('twoStep')"); m.call("answer", Engine.math.eval("String(st.p.a)"))
        case "lesson": m.start("lesson", "bothSides")
        case _ where shot.hasPrefix("mv,"): let p = shot.split(separator: ",").map(String.init); Engine.math.debug("S.pref.honors=true"); m.refresh(); Demo.open = "mv" + (p.count > 2 ? p[2] : "0"); m.start("lesson", p[1])
        case "calc", "pad": Engine.math.debug("S.pref.lnOff=true"); Demo.open = shot; for _ in 0..<80 { m.start("practice", "hyp"); if m.session?.q?.type == "num" { break } }
        case "parta", "partb": for _ in 0..<400 { m.start("practice", "linWord"); if m.session?.q?.ask.contains("Part A") == true { break } }
            if shot == "partb" { m.call("choose", m.session?.q?.right ?? 0); m.call("next") }
        case "choosetest": m.choosing = true
        case "honors": Engine.math.debug("S.pref.honors=true;save()"); m.refresh(); Demo.open = "honors"; tab("learn")
        case "hme": Engine.math.debug("S.pref.honors=true;save()"); m.refresh(); Demo.open = "me"; tab("home")
        case "volume": Demo.open = "volume"; tab("learn")
        case _ where shot.hasPrefix("hq,"): let p = shot.split(separator: ",").map(String.init); Engine.math.debug("S.pref.honors=true;S.pref.lnOff=true"); m.refresh(); for _ in 0..<80 { m.start("practice", p[1]); if p.count < 3 || m.session?.q?.ask.contains(p[2].replacingOccurrences(of: "_", with: " ")) == true { break } }
        case "boss": m.start("boss")
        case "test": m.start("test", 1.0)
        case "multi", "multi2": for _ in 0..<400 { m.start("practice", shot == "multi" ? "checkSol" : "zeroNeg"); if m.session?.q?.type == "multi" { break } }; if shot == "multi2" { m.call("multi", "[0,1]"); m.call("multi", "[0,2]") }
        case "ftest", "ftestr", "formulas": Engine.math.debug("UNITS.forEach(function(u){S.opened[u.n]=1})"); m.start("ftest")
            if shot == "ftestr" { for k in 0..<90 where m.session?.screen == "question" { if m.session?.done == true { m.call("next") } else if m.session?.q?.type == "choice" { m.call("choose", k % 3 == 0 ? 0 : m.session?.q?.right ?? 0) } else if let d = m.session?.drag { m.call("drag", "[" + d.ans.map { "[\($0.x),\($0.y)]" }.joined(separator: ",") + "]") } else if m.session?.q?.type == "multi" { m.call("multi", "[0,1]") } else { m.call("answer", "1", "2") } } }
            if shot == "formulas" { Demo.open = "formulas"; for _ in 0..<60 { m.start("practice", "cone"); if m.session?.q?.type == "num" { break } } }
        case "pre": m.start("pre", "[1,2,3]")
        case "result": m.start("pre", "[1,2]"); for _ in 0..<60 where m.session?.screen == "question" { m.call("skip") }
        case "rank": m.celebration = Celebration(rank: "Gold III", img: "rk_3_III", unlocks: ["Butter", "Ocean"])
        default: break
        }
    }
    /// One right step.
    static func demoLine(_ m: AppModel) {
        guard let l = m.session?.ln else { return }
        if l.t == "type" { m.call("lnCheck", Engine.math.eval("JSON.stringify(LN.L.s.boxes.map(function(b){return String(b.b)}))")); return }
        for k in l.picks.indices { m.call("lnPick", k); if m.session?.ln?.step != l.step || m.session?.done == true { return } }
    }
}
extension Demo {
    static func reading(_ m: AppModel, _ shot: String, _ dress: Bool, _ tab: @escaping (String) -> Void) {
        m.show("read")
        Task {
            if shot != "new" {
                let lib = await Shelf.classLibrary()
                for (k, id) in ["window", "paw", "oz", "gift", "callwild"].enumerated() { if let b = lib.first(where: { $0.id == id }) { _ = try? Shelf.add(NewBook(title: b.title, author: b.author, chapters: b.chapters, color: k, library: b.id)) } }
                let books = Engine.read.get([BookInfo].self, "books") ?? []
                Engine.read.debug("NATR.debug(\"for(let i=0;i<9;i++){const d=new Date();d.setDate(d.getDate()-i);stats.days[todayKey(d)]={w:i?1400+(i*377)%2600:640,ms:i?600000:200000,g:1000}}stats.finished=2;store.set('pace:stats',stats);store.set('pace:pos:\(books.first { $0.title.contains("Wild") }?.id ?? "")',1240);lib[0].done=Date.now();lib.forEach((m,i)=>m.opened=Date.now()-(4-i)*1e6);saveLib();AtomLocker.addBoxes(1)\")")
                if dress { Engine.read.debug("NATR.debug(\"stats.days['2026-01-05']={w:900000,ms:2e8,g:1000};store.set('pace:stats',stats)\");NATR.wake();NATR.equip('theme','harbor');NATR.equip('hat','wizard');NATR.equip('nflair','rainbow');NATR.equip('face','round')") }
                Engine.read.raw("wake"); m.setReading("name", "Maya"); m.refresh(); m.notes.clear(); m.celebration = nil
            }
            @MainActor func go(_ n: String) { if let b = (Engine.read.get([BookInfo].self, "books") ?? []).first(where: { $0.title.contains(n) }) { m.open(b.id) } }
            switch shot {
            case "books": tab("learn")
            case "break", "wrap", "wrapcard", "arc-scramble", "arc-missing", "arc-match", "calm-breathe", "calm-snow", "calm-ripples", "calm-lava", "calm-stars", "calm-rain":
                if shot != "break" { Engine.read.debug("NATR.debug(\"stats.days[todayKey()].w=1400;stats.days['2026-01-05']={w:900000,ms:2e8,g:1000};store.set('pace:stats',stats)\")"); Engine.read.raw("wake"); m.refresh(); m.notes.clear(); m.celebration = nil }
                Demo.open = shot; NotificationCenter.default.post(name: Notification.Name("demo-fun"), object: nil)
            case "web": Demo.open = "web:black hole"; tab("learn")
            case "webpage": Demo.open = "web:https://simple.wikipedia.org/wiki/Black_hole"; tab("learn")
            case "webnews": Demo.open = "web:https://science.nasa.gov/universe/black-holes/"; tab("learn")
            case "classlib", "free": Demo.open = shot; tab("learn")
            case "rewards": tab(shot)
            case "stats", "settings", "me", "today": Demo.after = ["me", "today"].contains(shot) ? "" : shot; Demo.open = shot == "today" ? "today" : "me"; tab("learn"); try? await Task.sleep(for: .seconds(0.6)); tab("home")
            case "season", "badges", "themes": Demo.open = shot; tab("rewards")
            case "reader": go("Wild")
            case "epub", "epubcard", "epubplay", "epubpage", "epubtoc", "epubbreak":     // a made-up book with the same mess real ones have
                guard let b = try? Importer.open(URL(fileURLWithPath: "/tmp/made.epub")), let id = try? Shelf.add(b) else { m.say("no book file"); return }
                m.open(id); guard let r = m.reader else { return }
                let about = "\(b.title) | \(b.author)\n\(r.chapters.map { "\($0.title) \($0.start)" })\nstart \(r.start) at \(r.cur) of \(r.words.count) breaks \(r.breaks.sorted())\n" + b.chapters.map { "[\($0.title)|\($0.loose ?? false)] " + $0.text.prefix(200).debugDescription }.joined(separator: "\n") + "\n" + r.words.joined(separator: " ")
                try? about.write(toFile: "/tmp/ui/epub.txt", atomically: true, encoding: .utf8)
                if shot == "epubbreak" { r.jump((r.breaks.min() ?? 0) + 3) }
                if shot == "epubcard" { try? await Task.sleep(for: .seconds(4.6)); r.play() }
                if shot == "epubplay" { r.jump(r.start + 24); try? await Task.sleep(for: .seconds(2)); r.play() }
            case "playing": go("Wild"); try? await Task.sleep(for: .seconds(1)); m.reader?.play()
            case "recap": go("Wild"); m.reader?.recap = .init(chapter: "I: Into the Primitive", ask: "What problem is the main character facing?")
            case "won": Engine.read.debug("NATR.debug(\"UNLOCK.fire.letters=0;settings.fire='letters';saveSettings()\")"); m.refresh(); go("Window"); m.reader?.won = .init(title: "The Open Window", words: 1208, days: 1, books: 3, wpm: 200)
            case "tier": Engine.read.debug("NATR.debug(\"lvlCache=15;UNLOCK.fire.fairy=0;settings.fire='fairy';saveSettings();showCeremony({i:15,name:'Gold V'})\")"); Engine.read.raw("wake"); m.refresh()
            case "done": go("Window"); m.reader?.finished = .init(title: "The Open Window", words: 1208, days: 1, books: 3, wpm: 200)
            default: break
            }
        }
    }
}
extension Engine { func eval(_ code: String) -> String { debug("globalThis.__e=" + code); return raw("peek") } }
#endif
