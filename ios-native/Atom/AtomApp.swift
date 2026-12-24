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
        .overlay(alignment: .top) { if model.session == nil, !model.takeoff { ToastView() } }
        .environment(\.palette, palette)
        .fullScreenCover(isPresented: Binding(get: { model.session != nil }, set: { if !$0 { model.leave() } })) {
            SessionScreen().themed(palette).environmentObject(model)
        }
        .overlay { if model.session == nil, let c = model.celebration { CelebrationView(c: c).environment(\.palette, palette) } }
        .onChange(of: phase) { _, now in if now == .active, model.session == nil, model.ready { model.refresh() } }
        #if DEBUG
        .task(id: model.ready) { if model.ready { Demo.run(model) { tab = $0 } welcomed: { welcomed = true; shown = true; if !Demo.keep { model.takeoff = false } } } }
        #endif
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            HomeView(tab: $tab).tabItem { Label("Home", systemImage: "house") }.tag("home")
            LearnView().tabItem { Label("Learn", systemImage: "book") }.tag("learn")
            RewardsView().tabItem { Label("Rewards", systemImage: "gift") }.tag("rewards")
            StatsView().tabItem { Label("Stats", systemImage: "chart.bar") }.tag("stats")
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }.tag("settings")
        }
    }
}

struct ToastView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    var body: some View {
        if let text = model.toast {
            HStack(spacing: 10) { AtomView(look: model.look).frame(width: 30); Text(text).font(.subheadline.weight(.semibold)).lineLimit(2) }
                .padding(.horizontal, 16).padding(.vertical, 9).foregroundStyle(palette.ink)
                .background(.regularMaterial, in: Capsule()).shadow(color: .black.opacity(0.18), radius: 14, y: 5)
                .padding(.top, 6).padding(.horizontal, 20).transition(.move(edge: .top).combined(with: .opacity))
                .onTapGesture { withAnimation { model.toast = nil } }
        }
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
                AtomView(look: model.look, float: true).frame(maxWidth: 190, maxHeight: 200)
                VStack(spacing: 8) {
                    Text("Hi, I’m Atom!").font(.system(.largeTitle, design: .serif, weight: .bold))
                    Text("Let’s get good at 8th grade math together.").font(.title3).fixedSize(horizontal: false, vertical: true).foregroundStyle(palette.muted).multilineTextAlignment(.center)
                }
                TextField("Your first name (optional)", text: $name).textContentType(.givenName).submitLabel(.go).focused($typing).onSubmit(finish)
                    .font(.title3).padding(.horizontal, 18).frame(height: 54).background(palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).padding(.top, 8)
                Button("Let’s go", action: finish).buttonStyle(PrimaryButton())
                Text("No account. No ads. Everything stays on this device.").font(.footnote).foregroundStyle(palette.muted).multilineTextAlignment(.center)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: 420).padding(24)
        }
    }
    private func finish() { let n = name.trimmingCharacters(in: .whitespaces); if !n.isEmpty { model.set("name", n) }; done() }
}

#if DEBUG
/// Opens a screen straight from the command line, for taking pictures of the app while building it.
@MainActor enum Demo {
    static var open = "", keep = false
    static func run(_ m: AppModel, tab: (String) -> Void, welcomed: () -> Void) {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-shot"), i + 1 < a.count else { return }
        let shot = a[i + 1]; if shot == "welcome" { return }; keep = shot == "takeoff"
        welcomed()
        m.engine.debug("S.name='Maya';UNITS.slice(0,4).forEach(function(u){u.topics.forEach(function(x,i){var t=T(x[0]);t.c=12;t.t=14;t.recent=Array(u.n<4||i<3?10:5).fill(true);t.rp=60})});for(var i=0;i<9;i++){var d=new Date();d.setDate(d.getDate()-i);S.days[dayKey(d)]=6+(i*5)%13;if(i)S.warmDays[dayKey(d)]=1}S.rp=computeRP();S.peak=S.rp;S.last={unit:4,topic:'writeEq'};S.look.atomc='ac_ice';" + (a.contains("-dress") ? "reqMet=function(){return true};S.look.hat='sh1';S.look.face='r_shades';S.look.atomc='ac_s3';S.look.theme='m_slope';" : "") + "save()")
        m.refresh(); m.toast = nil
        switch shot {
        case "learn", "rewards", "stats", "settings": tab(shot)
        case "unit", "hats", "themes", "season", "badges": Demo.open = shot; tab(shot == "unit" ? "learn" : "rewards")
        case "num": m.start("practice", "twoStep")
        case "graph": m.start("practice", "sysGraph"); for _ in 0..<40 where m.session?.q?.type != "pair" || m.session?.q?.vis.contains("<svg") != true { m.start("practice", "sysGraph") }
        case "choice": m.start("practice", "numSol")
        case "shape": m.start("practice", "hyp"); for _ in 0..<40 where m.session?.q?.vis.contains("<polygon") != true { m.start("practice", "hyp") }
        case "table": m.start("practice", "slopeTable"); for _ in 0..<40 where m.session?.q?.vis.contains("<table") != true { m.start("practice", "slopeTable") }
        case "wrong": for _ in 0..<60 { m.start("practice", "bothSides"); m.call("answer", "991"); m.call("answer", "992"); if m.session?.fb?.sol?.work.isEmpty == false { break } }
        case "right": m.start("practice", "twoStep"); m.engine.debug("st.p=gen('twoStep');while(st.p.type!=='num')st.p=gen('twoStep')"); m.call("answer", m.engine.eval("String(st.p.a)"))
        case "lesson": m.start("lesson", "bothSides"); m.call("step", true)
        case "boss": m.start("boss")
        case "test": m.start("test", 1.0)
        case "pre": m.start("pre", "[1,2,3]")
        case "result": m.start("pre", "[1,2]"); for _ in 0..<60 where m.session?.screen == "question" { m.call("skip") }
        case "rank": m.celebration = Celebration(rank: "Gold III", img: "rk_3_III", unlocks: ["Butter", "Ocean"])
        default: break
        }
    }
}
extension Engine { func eval(_ code: String) -> String { debug("globalThis.__e=" + code); return raw("peek") } }
#endif
