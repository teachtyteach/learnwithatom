import SwiftUI
import UniformTypeIdentifiers

// MARK: - Home

/// The first tab. The switch stays put while the page under it changes.
struct HomeTab: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground()
                VStack(spacing: 0) {
                    SubjectSwitch().padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 8)
                    ZStack { if model.subject == "read" { ReadHomeView().transition(.opacity) } else { HomeView().transition(.opacity) } }.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }.toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var picking = false
    @State private var checking = ""        // the starting check waits until its sheet is all the way down
    @State private var season = false

    var body: some View {
        GeometryReader { g in
            if let h = model.home {
                let wide = g.size.width > 700
                ViewThatFits(in: .vertical) {
                    page(h, wide, false).frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
                    page(h, wide, true).frame(maxHeight: .infinity, alignment: .top)
                    page(h, wide, true, false).frame(maxHeight: .infinity, alignment: .top)     // the season is in Rewards too
                    ScrollView { page(h, wide, true) }.scrollIndicators(.hidden)
                }.frame(maxWidth: wide ? 1040 : 640).frame(maxWidth: .infinity)
            }
        }
        .sheet(isPresented: $picking, onDismiss: { if !checking.isEmpty { let c = checking; checking = ""; model.start("pre", c) } }) { StartingCheckSheet(go: $checking).themed(palette).environmentObject(model) }
        .navigationDestination(isPresented: $season) { SeasonView() }
    }

    @ViewBuilder private func page(_ h: HomeInfo, _ wide: Bool, _ snug: Bool, _ pass: Bool = true) -> some View {
        VStack(spacing: snug ? 8 : 12) {
            if wide { HStack(alignment: .top, spacing: 14) { VStack(spacing: 12) { hero(h, snug); goButton(h, snug); seasonRow(h) }; VStack(spacing: 12) { games(h, snug); missions(h, snug) } }
            } else { hero(h, snug); goButton(h, snug); games(h, snug); missions(h, snug); if pass { seasonRow(h) } }
        }.padding(.horizontal, 16).padding(.bottom, snug ? 4 : 8)
    }

    private func hero(_ h: HomeInfo, _ snug: Bool) -> some View {
        Card(padding: snug ? 10 : 14) {
            VStack(spacing: snug ? 4 : 10) {
                HStack(spacing: 12) {
                    if model.prefs.simple { ArtImage(name: h.img).frame(width: 64, height: 64) } else { AtomView(look: model.look, float: true).frame(width: snug ? 64 : 92, height: snug ? 68 : 98) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(h.name.isEmpty ? h.hello : "\(h.hello), \(h.name)").font(.system(.title2, design: .serif, weight: .bold)).lineLimit(snug ? 1 : 2).minimumScaleFactor(0.7)
                        HStack(spacing: 5) { if !h.stamp.isEmpty { ArtImage(name: h.stamp).frame(width: 18, height: 18) }; Text(h.title).font(.subheadline).foregroundStyle(palette.muted).lineLimit(1) }
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 0) { Image(systemName: "flame.fill").font(.title3).foregroundStyle(h.streak > 0 ? palette.flame : palette.muted.opacity(0.5)); Text("\(h.streak)").font(.headline.monospacedDigit()) }.accessibilityElement(children: .ignore).accessibilityLabel("\(h.streak) day streak")
                }
                HStack(spacing: 10) {
                    ArtImage(name: h.img).frame(width: 38, height: 38)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack { Text(h.rank).font(.subheadline.weight(.bold)); Spacer(); Text(h.nextRank.isEmpty ? "\(Int(h.rp)) RP" : "\(Int(h.hi - h.rp)) RP to \(h.nextRank)").font(.footnote.monospacedDigit()).foregroundStyle(palette.muted).lineLimit(1).minimumScaleFactor(0.8) }
                        Bar(value: h.hi > h.lo ? (h.rp - h.lo) / (h.hi - h.lo) : 1, color: palette.accent)
                    }
                }
            }
        }
    }

    @ViewBuilder private func goButton(_ h: HomeInfo, _ snug: Bool) -> some View {
        if h.pre == 1 { big("Finish your starting check", "Picks up where you stopped", "flag.checkered", snug: snug) { model.start("pre") }
        } else if h.pre == 2, !h.started { big("Find your starting spot", "A short check. Not graded.", "flag.checkered", snug: snug) { picking = true } }
        let fresh = h.pre == 2 && !h.started, ten = h.t10, open = ten?.done != true && h.pre != 1
        if open, let t = ten { big("Today’s 10", t.have > 0 ? "\(t.have) done. \(t.of - t.have) to go." : "Ten problems picked for you", "play.fill", quiet: fresh, snug: snug, track: t) { model.start("t10") } }
        if let go = h.go, h.pre != 1, !fresh { big(go.first ? "Start learning" : "Continue", "\(go.label) · \(go.name)", "arrow.forward", quiet: open, snug: snug) { model.start("practice", go.topic) } }
        if ten?.done == true { big("Today’s 10 is done", "Want 10 more?", "checkmark", quiet: true, snug: snug) { model.start("t10more") } }
    }
    private func big(_ t: String, _ s: String, _ icon: String, quiet: Bool = false, snug: Bool, track: HomeInfo.Ten? = nil, _ go: @escaping () -> Void) -> some View {
        let ink: Color = quiet ? palette.ink : palette.onAccent
        return Button(action: go) {
            VStack(spacing: snug ? 7 : 10) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 1) { Text(t).font(quiet ? .headline : .system(.title3, design: .serif, weight: .bold)); Text(s).font(.subheadline).opacity(quiet ? 0.65 : 0.85).lineLimit(1).minimumScaleFactor(0.8) }
                    Spacer(minLength: 0)
                    Image(systemName: icon).font(.system(size: 15, weight: .bold)).frame(width: 36, height: 36).background(ink.opacity(quiet ? 0.07 : 0.18), in: Circle())
                }
                if let k = track, !quiet { HStack(spacing: 4) { ForEach(0..<k.of, id: \.self) { i in Capsule().fill(ink.opacity(i < k.have ? 0.95 : 0.28)).frame(height: 4) } } }
            }
            .padding(.leading, 18).padding(.trailing, 14).padding(.vertical, snug ? 8 : 12).frame(maxWidth: .infinity)
            .background(quiet ? AnyShapeStyle(palette.surface.opacity(palette.picture ? 0.94 : 1)) : AnyShapeStyle(palette.accent), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .foregroundStyle(ink).contentShape(Rectangle())
        }.buttonStyle(Press())
    }

    private func games(_ h: HomeInfo, _ snug: Bool) -> some View {
        Card(padding: snug ? 9 : 13) {
            HStack(alignment: .top, spacing: 2) {
                game("Warm-up", h.warm ? "Done" : "3 quick ones", "sun.max.fill", h.warm, snug) { model.start("warm") }
                game("Weekly boss", h.boss.beat ? "Beaten" : h.boss.name, "shield.fill", h.boss.beat, snug) { model.start("boss") }
                game("Mystery", h.mystery.isEmpty ? "One try" : h.mystery == "win" ? "Solved" : "Tomorrow", "questionmark", !h.mystery.isEmpty, snug) { model.start("mystery") }
                game("Quick Play", h.best > 0 ? "Best: \(h.best)" : "60 seconds", "bolt.fill", false, snug) { model.start("rapid") }
            }
        }
    }
    private func game(_ t: String, _ s: String, _ icon: String, _ done: Bool, _ snug: Bool, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            VStack(spacing: 5) {
                Glyph(icon: icon, size: snug ? 38 : 46).overlay(alignment: .topTrailing) { if done { Image(systemName: "checkmark.circle.fill").font(.system(size: 16, weight: .bold)).symbolRenderingMode(.palette).foregroundStyle(.white, palette.good).offset(x: 5, y: -5) } }
                VStack(spacing: 0) { Text(t).font(.caption.weight(.semibold)); Text(s).font(.caption2).foregroundStyle(palette.muted) }.lineLimit(1).minimumScaleFactor(0.8)
            }.frame(maxWidth: .infinity).contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityLabel("\(t), \(s)")
    }

    private func missions(_ h: HomeInfo, _ snug: Bool) -> some View {
        Card(padding: snug ? 10 : 14) {
            VStack(spacing: snug ? 5 : 9) {
                HStack { Text("Today’s missions").font(.subheadline.weight(.bold)); Spacer(); Text("\(h.missions.filter(\.done).count) of 3").font(.footnote).foregroundStyle(palette.muted) }
                ForEach(h.missions) { m in line(m.text, m.have, m.of) }
                Divider(); line("This week: " + h.weekly.text.replacingOccurrences(of: " this week", with: ""), h.weekly.have, h.weekly.of)
            }
        }
    }
    private func line(_ t: String, _ have: Int, _ of: Int) -> some View {
        HStack(spacing: 10) {
            Image(systemName: have >= of ? "checkmark.circle.fill" : "circle").foregroundStyle(have >= of ? palette.good : palette.muted.opacity(0.6))
            Text(t).font(.subheadline).lineLimit(1).fixedSize(horizontal: false, vertical: true); Spacer(minLength: 4); Text("\(have)/\(of)").font(.footnote.monospacedDigit()).foregroundStyle(palette.muted)
        }.accessibilityElement(children: .combine)
    }

    private func seasonRow(_ h: HomeInfo) -> some View {
        Button { season = true } label: {
            Card(padding: 12) {
                HStack(spacing: 12) {
                    Text("\(h.season.level)").font(.system(.headline, design: .rounded, weight: .heavy)).foregroundStyle(.white).frame(width: 36, height: 36).background(Color(hex: h.season.color), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) { Text("Season: " + h.season.name).font(.subheadline.weight(.semibold)); Bar(value: h.season.level >= 100 ? 1 : h.season.xp / max(1, h.season.need), color: Color(hex: h.season.color), height: 5) }
                    if let p = h.pass { HStack(spacing: 5) { EventMark(id: p.id, size: 26); Text("\(p.have)/\(p.of)") }.font(.footnote.weight(.semibold).monospacedDigit()).foregroundStyle(palette.muted).accessibilityLabel("\(p.name): \(p.have) of \(p.of)") }
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(palette.muted)
                }
            }
        }.buttonStyle(Press())
    }
}

struct StartingCheckSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Binding var go: String
    @State private var last = 3.0
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("How far have you gotten in 8th grade math?").font(.system(.title2, design: .serif, weight: .bold)).fixedSize(horizontal: false, vertical: true)
                Text("Atom asks a few questions from each unit up to there. Then you skip what you know.").foregroundStyle(palette.muted)
                Picker("Last unit", selection: $last) { ForEach(model.units) { Text("\($0.label): \($0.name)").tag($0.n) } }.pickerStyle(.wheel)
                Button("Start") {
                    let list = model.units.map(\.n).filter { $0 <= last }
                    go = "[" + list.map { $0 == $0.rounded() ? String(Int($0)) : String($0) }.joined(separator: ",") + "]"; dismiss()
                }.buttonStyle(PrimaryButton())
            }.padding(22).frame(maxHeight: .infinity).background(palette.bg.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Not now") { dismiss() } } }.navigationBarTitleDisplayMode(.inline)
        }.presentationDetents([.height(500)])
    }
}

// MARK: - Learn

struct LearnView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var path: [Double] = []
    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    ForEach(model.units) { u in
                        NavigationLink(value: u.n) {
                            HStack(spacing: 13) {
                                Text(u.glyph).font(.system(size: 14, weight: .bold, design: .serif)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.5).padding(3).frame(width: 36, height: 36).background(Color(hex: u.color).gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(u.name).font(.callout.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.85)
                                    HStack(spacing: 8) { Bar(value: Double(u.mastered) / Double(max(1, u.topics.count)), color: Color(hex: u.color), height: 5).frame(maxWidth: 130); Text("\(u.mastered) of \(u.topics.count)").font(.caption.monospacedDigit()).foregroundStyle(palette.muted) }
                                }
                                Spacer(minLength: 0)
                                if u.passed { Image(systemName: u.perfect ? "star.circle.fill" : "checkmark.seal.fill").font(.title3).foregroundStyle(u.perfect ? Color(hex: "#d69a0c") : palette.good).accessibilityLabel(u.perfect ? "Perfect test" : "Test passed") }
                            }
                        }.listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14)).listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
                    }
                }
            }
            .scrollContentBackground(.hidden).background { ThemeBackground() }.contentMargins(.top, 4, for: .scrollContent).navigationTitle("Learn").navigationBarTitleDisplayMode(.inline).environment(\.defaultMinListRowHeight, 44)
            .navigationDestination(for: Double.self) { n in UnitView(n: n) }
            #if DEBUG
            .onAppear { if Demo.open == "unit" { Demo.open = ""; path = [4] } }
            #endif
        }
    }
}

struct UnitView: View {
    let n: Double
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    var body: some View {
        if let u = model.unit(n) {
            List {
                Section {
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            Button("Mix it up") { model.start("practice", "mix", u.n) }.buttonStyle(PrimaryButton(color: Color(hex: u.color)))
                            Button("Quick Play") { model.start("rapid", u.n) }.buttonStyle(QuietButton())
                        }
                    }.listRowInsets(EdgeInsets()).listRowBackground(Color.clear).listRowSeparator(.hidden)
                }
                Section("Topics") {
                    ForEach(u.topics) { t in
                        HStack(spacing: 10) {
                            Button { model.start("practice", t.id) } label: {
                                HStack(spacing: 12) {
                                    ZStack { Circle().stroke(palette.ink.opacity(0.12), lineWidth: 4); Circle().trim(from: 0, to: t.mastered ? 1 : Double(t.have) / Double(max(1, t.need))).stroke(t.mastered ? palette.good : Color(hex: u.color), style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90)); if t.mastered { Image(systemName: "checkmark").font(.caption2.weight(.heavy)).foregroundStyle(palette.good) } }.frame(width: 26, height: 26)
                                    VStack(alignment: .leading, spacing: 0) { Text(t.name).foregroundStyle(palette.ink).lineLimit(1).minimumScaleFactor(0.75); if t.flag { Text("Missed on the test. Get 4 of 5.").font(.caption).foregroundStyle(palette.flame) } }
                                    Spacer(minLength: 0)
                                }.contentShape(Rectangle())
                            }.buttonStyle(.plain).accessibilityLabel("\(t.name), \(t.mastered ? "mastered" : "\(t.have) of \(t.need) right")")
                            Button { model.start("lesson", t.id) } label: { Image(systemName: t.lesson ? "book.fill" : "book").font(.system(size: 16, weight: .semibold)).frame(width: 38, height: 34).background(palette.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous)) }.buttonStyle(.borderless).accessibilityLabel("Lesson: \(t.name)")
                        }.listRowInsets(EdgeInsets(top: 5, leading: 14, bottom: 5, trailing: 12)).listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
                    }
                }
                Section {
                    Button { model.start("test", u.n) } label: {
                        HStack(spacing: 12) {
                            Image(systemName: u.perfect ? "star.circle.fill" : u.passed ? "checkmark.seal.fill" : u.ready && !u.wait ? "pencil.and.list.clipboard" : "lock.fill").font(.title3).foregroundStyle(u.passed ? palette.good : palette.accent).frame(width: 30)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(u.testing ? "Finish the unit test" : u.passed ? "Take the test again" : "Unit test").font(.headline).foregroundStyle(palette.ink)
                                Text(u.wait ? "Practice today. Try again tomorrow." : u.passed ? "Best score: \(u.best)%" : u.ready ? "\(u.test) questions. 80% passes." : "Master every topic to open it.").font(.subheadline).foregroundStyle(palette.muted)
                            }
                            Spacer(); if u.ready { Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(palette.muted) }
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain).disabled(!u.ready && !u.testing).listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
                }
            }
            .listSectionSpacing(10).environment(\.defaultMinListRowHeight, 44).contentMargins(.top, 2, for: .scrollContent).scrollContentBackground(.hidden).background { ThemeBackground() }.navigationTitle(u.name).navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Rewards

struct RewardsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var cats: [RewardCat] = []
    @State private var box = false
    #if DEBUG
    @State private var demo: String?
    #endif
    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground()
                GeometryReader { g in
                    // how big a tile can be: as big as the screen allows, and only then does it scroll
                    let wide = g.size.width > 700, cols = wide ? 6 : cats.count > 12 || g.size.height < 560 ? 4 : 3, rows = CGFloat((cats.count + cols - 1) / cols)
                    let full: CGFloat = wide ? 210 : 178, free = g.size.height - 70 - rows * 8, roomy = (free - full) / rows, tight = (free - 74) / rows
                    let tile = min(wide ? 128 : 112, max(66, roomy >= 74 ? roomy : tight))
                    ViewThatFits(in: .vertical) { page(cols, tile, roomy >= 74); ScrollView { page(cols, max(80, tile), true) }.scrollIndicators(.hidden) }.frame(maxWidth: 900, maxHeight: .infinity, alignment: .top).frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Rewards").navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: load).onChange(of: model.look) { _, _ in load() }
            .sheet(isPresented: $box) { BoxSheet().presentationDetents([.height(440)]).themed(palette).environmentObject(model) }
            #if DEBUG
            .navigationDestination(item: $demo) { d in switch d { case "season": SeasonView(); case "badges": BadgesView(); case "themes": RewardListView(cat: RewardCat(id: "theme", name: "Themes", sub: "", have: 0, of: 0, using: "")); default: RewardListView(cat: RewardCat(id: "hat", name: "Hats", sub: "", have: 0, of: 0, using: "")) } }
            .onAppear { if !Demo.open.isEmpty { demo = Demo.open; Demo.open = "" } }
            #endif
        }
    }
    private func page(_ cols: Int, _ tile: CGFloat, _ big: Bool) -> some View {
        VStack(spacing: 10) {
            stage(big)
            HStack(spacing: 8) {
                NavigationLink { SeasonView() } label: { pill("Season", "Level \(season?.level ?? 1)", "ticket.fill") }.buttonStyle(Press())
                NavigationLink { BadgesView() } label: { pill("Badges", "See all", "medal.fill") }.buttonStyle(Press())
                if read, let r = model.reading {
                    Button { if r.boxes > 0 { box = true } else { model.say(r.boxDays == 1 ? "One more day of missions to the next box" : "\(r.boxDays) more days of missions to the next box") } } label: { pill("Box", r.boxes > 0 ? "Open it" : r.boxDays == 1 ? "1 more day" : "\(r.boxDays) days", "shippingbox.fill", hot: r.boxes > 0) }.buttonStyle(Press()).accessibilityLabel("Mystery box")
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: cols), spacing: 8) {
                ForEach(cats) { c in
                    NavigationLink { RewardListView(cat: c) } label: {
                        VStack(spacing: 2) {
                            CatPicture(cat: c.id, look: model.look, name: model.prefs.name).frame(maxWidth: .infinity, maxHeight: .infinity)
                            Text(c.name).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
                            Text("\(c.have) of \(c.of)").font(.caption2.monospacedDigit()).foregroundStyle(palette.muted).lineLimit(1)
                        }.padding(.top, 7).padding(.bottom, 6).padding(.horizontal, 4).frame(height: tile).background(palette.surface.opacity(palette.picture ? 0.94 : 1), in: RoundedRectangle(cornerRadius: 18, style: .continuous)).contentShape(Rectangle())
                    }.buttonStyle(Press()).accessibilityLabel("\(c.name), \(c.have) of \(c.of)")
                }
            }
        }.padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 8).fixedSize(horizontal: false, vertical: true)
    }
    /// Atom the way he looks right now, with the name, title and rank that go with him.
    private func stage(_ big: Bool) -> some View {
        HStack(spacing: big ? 18 : 12) {
            AtomView(look: model.look, float: !model.prefs.simple).frame(width: big ? 140 : 58, height: big ? 152 : 62)
            VStack(alignment: .leading, spacing: big ? 5 : 1) {
                Text(model.prefs.name.isEmpty ? "Your Atom" : model.prefs.name + "’s Atom").font(.system(big ? .title2 : .headline, design: .serif, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                if big { Text(model.look.title).font(.subheadline).foregroundStyle(palette.muted).lineLimit(2) }
                HStack(spacing: 6) { ArtImage(name: rank.0).frame(width: big ? 30 : 22, height: big ? 30 : 22); Text(rank.1).font(.subheadline.weight(.semibold)).lineLimit(1) }
            }
            Spacer(minLength: 0)
        }.padding(.horizontal, 8).padding(.vertical, big ? 4 : 0)
    }
    private func pill(_ t: String, _ s: String, _ icon: String, hot: Bool = false) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundStyle(hot ? palette.onAccent : palette.accent)
            VStack(alignment: .leading, spacing: 0) { Text(t).font(.footnote.weight(.bold)); Text(s).font(.caption2).opacity(0.7) }.lineLimit(1).minimumScaleFactor(0.8)
        }.foregroundStyle(hot ? palette.onAccent : palette.ink).padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 46).background(hot ? AnyShapeStyle(palette.accent) : AnyShapeStyle(palette.surface.opacity(palette.picture ? 0.94 : 1)), in: RoundedRectangle(cornerRadius: 16, style: .continuous)).contentShape(Rectangle())
    }
    private func load() { cats = model.engine.get([RewardCat].self, "cats") ?? [] }
    private var read: Bool { model.subject == "read" }
    private var rank: (String, String) { read ? (model.reading?.img ?? "", model.reading?.rank ?? "") : (model.home?.img ?? "", model.home?.rank ?? "") }
    private var season: HomeInfo.Season? { read ? model.reading?.season : model.home?.season }
}

/// What is in use right now, in place of a plain icon.
struct CatPicture: View {
    let cat: String, look: Look, name: String
    @Environment(\.palette) private var palette
    private func sign(_ i: String) -> some View { Image(systemName: i).font(.system(size: 21, weight: .medium)).foregroundStyle(palette.accent) }
    private func worn(_ img: String, _ icon: String) -> some View {
        Group { if img.isEmpty { sign(icon) } else { RewardPicture(cat: cat, id: cat, img: img, colors: []).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous)) } }
    }
    var body: some View {
        switch cat {
        case "theme": RewardPicture(cat: "theme", id: look.theme, img: "", colors: []).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.ink.opacity(0.12))).padding(.horizontal, 6).padding(.bottom, 2)
        case "hat": worn(look.hat, "crown")
        case "face": worn(look.face, "eyeglasses")
        case "neck": worn(look.neck, "tshirt")
        case "atomc": AtomView(look: { var l = Look(); l.color = look.color; return l }())
        case "title": Text(look.title).font(.system(size: 13, weight: .bold, design: .serif)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.6).padding(.horizontal, 3)
        case "nflair": let c = (look.name ?? []).map { Color(hex: $0) }; Text(name.isEmpty ? "Name" : name).font(.system(size: 17, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(c.count > 1 ? AnyShapeStyle(LinearGradient(colors: c, startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(palette.ink)).padding(.horizontal, 4)
        case "stamp": if look.stamp.isEmpty { sign("seal") } else { ArtImage(name: look.stamp).padding(4) }
        case "accent": Circle().fill(palette.accent).frame(width: 28, height: 28)
        case "font": Text("Aa").font(Fonts.font(look.font ?? "serif", 23, bold: true)).foregroundStyle(palette.ink)
        case "pivot": RewardPicture(cat: "pivot", id: "", img: "", colors: look.pivot.flatMap { $0.isEmpty ? nil : [$0] } ?? []).scaleEffect(0.8)
        case "wfx": Text("Aa").font(.system(size: 23, weight: .bold, design: .serif)).foregroundStyle(palette.ink).modifier(WordFX(kind: look.wfx ?? "", color: palette.accent))
        case "conf", "celeb": if look.celeb.isEmpty { sign("party.popper") } else { Text(look.celeb).font(.system(size: 26)) }
        case "sound", "chime": sign("music.note")
        case "greet": sign("bubble.left")
        default: sign("star")
        }
    }
}

struct RewardListView: View {
    let cat: RewardCat
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var items: [RewardItem] = []
    @State private var locked: RewardItem?
    @State private var burst = 0
    private var dress: Bool { ["hat", "face", "neck", "atomc"].contains(cat.id) }
    private var sorted: [RewardItem] { items.filter(\.on) + items.filter { !$0.on }.sorted { p($0) > p($1) } }
    private func p(_ i: RewardItem) -> Double { i.of > 0 ? i.have / i.of : 0 }

    var body: some View {
        ScrollView {
            if ["title", "sound", "chime", "greet", "nflair", "font"].contains(cat.id) {
                LazyVStack(spacing: 8) { ForEach(sorted) { i in tap(i) { row(i) } } }.padding(16)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104, maximum: 170), spacing: 12)], spacing: 12) { ForEach(sorted) { i in tap(i) { tile(i) } } }.padding(16)
            }
        }
        .environment(\.patient, true)
        .background { ThemeBackground().environment(\.patient, false) }.navigationTitle(cat.name).navigationBarTitleDisplayMode(.inline)
        .overlay { if burst > 0 { ConfettiView(emoji: model.look.celeb).id(burst).ignoresSafeArea() } }
        .safeAreaInset(edge: .top) { if dress { AtomView(look: model.look, float: true).environment(\.patient, false).frame(height: 138).frame(maxWidth: .infinity).padding(.vertical, 6).background(.bar) } }
        .onAppear { items = model.engine.get([RewardItem].self, "items", cat.id) ?? [] }
        .sheet(item: $locked) { i in LockedSheet(cat: cat.id, item: i).presentationDetents([.height(330)]).presentationDragIndicator(.visible).themed(palette).environmentObject(model) }
    }
    private func tap<V: View>(_ i: RewardItem, @ViewBuilder _ v: () -> V) -> some View {
        Button { if i.on { withAnimation(.snappy) { model.equip(cat.id, i.id); if ["conf", "celeb"].contains(cat.id), !model.prefs.simple { burst += 1 }; items = model.engine.get([RewardItem].self, "items", cat.id) ?? [] } } else { locked = i } } label: { v() }
            .buttonStyle(Press()).accessibilityLabel("\(i.name). \(i.use ? "In use" : i.on ? "Unlocked" : "Locked. " + i.need)")
    }
    private func tile(_ i: RewardItem) -> some View {
        VStack(spacing: 6) {
            RewardPicture(cat: cat.id, id: i.id, img: i.img, colors: i.c).frame(height: 92).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)).opacity(i.on ? 1 : 0.5)
                .overlay(alignment: .topTrailing) { if !i.on { Image(systemName: "lock.fill").font(.caption2).padding(5).background(.regularMaterial, in: Circle()).padding(4) } }
            Text(i.name).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            if !i.on, i.of > 0 { Bar(value: i.have / i.of, color: palette.accent, height: 4) }
        }
        .padding(8).background(palette.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(i.use ? palette.accent : .clear, lineWidth: 3)).contentShape(Rectangle())
    }
    private func name(_ i: RewardItem) -> some View {
        Group {
            if cat.id == "nflair", i.c.count > 1 { Text(i.name).foregroundStyle(LinearGradient(colors: i.c.map { Color(hex: $0) }, startPoint: .leading, endPoint: .trailing)) } else { Text(i.name) }
        }.font(cat.id == "font" ? Fonts.font(i.id, 18) : .system(.headline, design: cat.id == "title" || cat.id == "nflair" ? .serif : .default))
    }
    private func row(_ i: RewardItem) -> some View {
        HStack { VStack(alignment: .leading, spacing: 2) { name(i); if !i.on || cat.id == "greet" && !i.need.isEmpty { Text(i.need).font(.caption).foregroundStyle(palette.muted) } }; Spacer(); Image(systemName: i.use ? "checkmark.circle.fill" : i.on ? "circle" : "lock.fill").foregroundStyle(i.use ? palette.accent : palette.muted.opacity(0.7)) }
            .padding(.horizontal, 16).padding(.vertical, 11).frame(maxWidth: .infinity).background(palette.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 14, style: .continuous)).opacity(i.on ? 1 : 0.75).contentShape(Rectangle())
    }
}

struct RewardPicture: View {
    let cat: String, id: String, img: String, colors: [String]
    @Environment(\.palette) private var palette
    var body: some View {
        switch cat {
        case "theme":
            let p = id == "auto" ? Palette.make("light") : Palette.make(id)
            ZStack {
                p.bg
                if p.picture { GeometryReader { g in ArtImage(name: "tt_" + id, fill: true).frame(width: g.size.width, height: g.size.height, alignment: .bottom).clipped() } }
                if id == "auto" { GeometryReader { g in Path { q in q.addLines([CGPoint(x: g.size.width, y: 0), CGPoint(x: g.size.width, y: g.size.height), CGPoint(x: 0, y: g.size.height)]); q.closeSubpath() }.fill(Color(hex: "#1b1a17")) } }
                HStack(spacing: 5) { Text("Aa").font(.system(size: 17, weight: .bold, design: .serif)).foregroundStyle(p.ink); Circle().fill(p.accent).frame(width: 11, height: 11) }.padding(.horizontal, 9).padding(.vertical, 5).background(p.surface.opacity(0.92), in: Capsule())
            }
        case "hat", "face", "neck":
            if img.isEmpty { AtomView(look: Look()) } else { GeometryReader { g in zoom(g.size) } }
        case "atomc": AtomView(look: { var l = Look(); if !img.isEmpty { l.color = img }; return l }())
        case "stamp": if img.isEmpty { Image(systemName: "nosign").font(.title).foregroundStyle(palette.muted) } else { ArtImage(name: img).padding(8) }
        case "pivot": Text("\(Text("re"))\(Text("a").foregroundStyle(colors.first.map { Color(hex: $0) } ?? palette.accent))\(Text("d"))").font(.system(size: 30, weight: .semibold, design: .serif)).foregroundStyle(palette.ink)
        case "wfx": Text("Aa").font(.system(size: 34, weight: .bold, design: .serif)).foregroundStyle(palette.ink).modifier(WordFX(kind: id, color: palette.accent))
        case "nflair": if colors.count > 1 { LinearGradient(colors: colors.map { Color(hex: $0) }, startPoint: .leading, endPoint: .trailing).overlay { Text("Aa").font(.system(.title3, design: .serif, weight: .bold)).foregroundStyle(.white) } } else { Image(systemName: "character.cursor.ibeam").font(.title2).foregroundStyle(palette.muted) }
        case "title", "greet", "font", "sound", "chime": Image(systemName: cat == "sound" || cat == "chime" ? "music.note" : cat == "greet" ? "bubble.left.fill" : "textformat").font(.title2).foregroundStyle(palette.muted)
        case "accent": if colors.count == 2 { HStack(spacing: 0) { Color(hex: colors[0]); Color(hex: colors[1]) } } else { palette.accent.overlay { Text("Theme").font(.caption.weight(.bold)).foregroundStyle(.white) } }
        default: Text(id == "none" ? "–" : img).font(.system(size: 44))
        }
    }
    /// A close-up of the part of Atom that wears it.
    private func zoom(_ s: CGSize) -> some View {
        var l = Look(); if cat == "hat" { l.hat = img } else if cat == "face" { l.face = img } else { l.neck = img }
        let k: CGFloat = cat == "hat" ? 1.75 : cat == "face" ? 2.2 : 2.3, h = s.height * k, w = h * 264 / 286
        let at: (CGFloat, CGFloat) = cat == "hat" ? (0.76, 0.34) : cat == "face" ? (0.71, 0.48) : (0.61, 0.6)
        return AtomView(look: l).frame(width: w, height: h).position(x: s.width / 2 + w * (0.5 - at.0), y: s.height / 2 + h * (0.5 - at.1))
    }
}

struct LockedSheet: View {
    let cat: String, item: RewardItem
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 14) {
            RewardPicture(cat: cat, id: item.id, img: item.img, colors: item.c).frame(width: 150, height: 110).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            Text(item.name).font(.system(.title2, design: .serif, weight: .bold))
            Text(item.need).multilineTextAlignment(.center).foregroundStyle(palette.muted)
            if item.of > 0 { VStack(spacing: 6) { Bar(value: item.have / item.of, color: palette.accent, height: 9); Text("\(Int(item.have)) of \(Int(item.of))").font(.footnote.monospacedDigit()).foregroundStyle(palette.muted) } }
            Button("OK") { dismiss() }.buttonStyle(PrimaryButton())
        }.padding(24).padding(.top, 6).frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.surface.ignoresSafeArea())
    }
}

struct SeasonView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var s: SeasonInfo?
    var body: some View {
        List {
            if let s {
                let c = Color(hex: s.color)
                Section {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(s.name).font(.system(.largeTitle, design: .serif, weight: .bold))
                        HStack { Text("Level \(s.level)").font(.headline); Spacer(); Text("Ends \(s.ends)").font(.subheadline).opacity(0.85) }
                        ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.25)); GeometryReader { g in Capsule().fill(.white).frame(width: max(10, g.size.width * Double(s.level) / Double(s.max))) } }.frame(height: 9)
                        Text(s.level >= s.max ? "You reached the top. Every reward is yours." : s.mins != nil ? "\(BookInfo.time(s.mins ?? 1)) of reading to level \(s.level + 1). Math counts too." : "\(max(0, Int(s.need - s.xp))) more right to level \(s.level + 1). About 10 minutes a school day gets you to 100.").font(.subheadline).opacity(0.9).fixedSize(horizontal: false, vertical: true)
                    }.foregroundStyle(.white).padding(.vertical, 6).listRowBackground(Rectangle().fill(c.gradient))
                }
                Section("Rewards") {
                    ForEach(s.items) { i in
                        HStack(spacing: 13) {
                            Text("\(i.lvl)").font(.subheadline.weight(.bold).monospacedDigit()).foregroundStyle(i.got ? .white : palette.ink).frame(width: 36, height: 30).background(i.got ? c : palette.ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            Group { if i.cat == "title" { Image(systemName: "textformat").font(.title2).foregroundStyle(palette.muted) } else if i.cat == "sound" || i.cat == "chime" { Image(systemName: "music.note").font(.title2).foregroundStyle(palette.muted) } else { RewardPicture(cat: i.cat, id: i.id, img: i.img, colors: i.c ?? []) } }.frame(width: 52, height: 46).clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            VStack(alignment: .leading, spacing: 0) { Text(i.name).lineLimit(1).minimumScaleFactor(0.8); Text(i.label).font(.caption).foregroundStyle(palette.muted) }
                            Spacer(minLength: 0); Image(systemName: i.got ? "checkmark.circle.fill" : "lock.fill").foregroundStyle(i.got ? palette.good : palette.muted.opacity(0.6))
                        }
                    }
                }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
                Section(s.mins != nil ? "Events" : "Holiday passes") {
                    ForEach(s.passes) { p in
                        DisclosureGroup {
                            ForEach(Array(p.items.enumerated()), id: \.offset) { _, r in HStack { Text("\(r.need.formatted()) \(p.unit ?? "missions")").font(.footnote.monospacedDigit()).foregroundStyle(palette.muted).frame(width: 96, alignment: .leading); Text(r.name); Spacer(); Text(r.cat).font(.caption).foregroundStyle(palette.muted); if r.got { Image(systemName: "checkmark.circle.fill").foregroundStyle(palette.good) } } }
                        } label: { HStack(spacing: 12) { EventMark(id: p.id, size: 36); VStack(alignment: .leading, spacing: 0) { Text(p.name); Text(p.state == "active" ? "On now · \(p.have.formatted()) of \((p.goal ?? 15).formatted()) \(p.unit ?? "missions")" : p.state == "over" ? (p.unit == nil ? "Ended · \(p.have) of 15" : "Back next year") : p.when).font(.caption).foregroundStyle(p.state == "active" ? palette.accent : palette.muted) } } }
                    }
                }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
            }
        }
        .listSectionSpacing(14).scrollContentBackground(.hidden).background { ThemeBackground() }.contentMargins(.top, 2, for: .scrollContent).navigationTitle("Season pass").navigationBarTitleDisplayMode(.inline)
        .onAppear { s = model.engine.get(SeasonInfo.self, "season") }
    }
}

struct BadgesView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var list: [Badge] = []
    @State private var open: Badge?
    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92, maximum: 140), spacing: 12)], spacing: 16) {
                ForEach(list.filter(\.on) + list.filter { !$0.on }) { b in
                    Button { open = b } label: { VStack(spacing: 6) { medal(b, 64); Text(b.name).font(.caption.weight(.semibold)).lineLimit(2).multilineTextAlignment(.center).frame(height: 32, alignment: .top) } }.buttonStyle(Press()).accessibilityLabel("\(b.name). \(b.on ? "Earned" : b.how)")
                }
            }.padding(16)
        }
        .background { ThemeBackground() }.navigationTitle("\(list.filter(\.on).count) of \(list.count) badges").navigationBarTitleDisplayMode(.inline)
        .onAppear { list = model.engine.get([Badge].self, "badges") ?? [] }
        .sheet(item: $open) { b in VStack(spacing: 14) { medal(b, 110); Text(b.name).font(.system(.title2, design: .serif, weight: .bold)); Text(b.how).foregroundStyle(palette.muted).multilineTextAlignment(.center) }.padding(28).frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.surface.ignoresSafeArea()).presentationDetents([.height(300)]).presentationDragIndicator(.visible).themed(palette) }
    }
    private func medal(_ b: Badge, _ s: CGFloat) -> some View {
        ZStack { Circle().fill(b.on ? AnyShapeStyle(Color(hex: b.color).gradient) : AnyShapeStyle(palette.ink.opacity(0.1))); Circle().strokeBorder(.white.opacity(b.on ? 0.45 : 0.15), lineWidth: s * 0.05).padding(s * 0.05); if b.on { Text(b.mark).font(.system(size: s * 0.3, weight: .heavy, design: .rounded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.4).padding(s * 0.14) } else { Image(systemName: "lock.fill").font(.system(size: s * 0.28)).foregroundStyle(palette.muted) } }.frame(width: s, height: s)
    }
}

// MARK: - Stats

struct StatsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var s: StatsInfo?
    var body: some View {
        NavigationStack {
            ZStack {
                ThemeBackground()
                if let s { ViewThatFits(in: .vertical) { page(s).frame(maxHeight: .infinity, alignment: .top); ScrollView { page(s) }.scrollIndicators(.hidden) }.frame(maxWidth: 1000) }
            }.navigationTitle("Stats").navigationBarTitleDisplayMode(.inline).onAppear { s = Engine.math.get(StatsInfo.self, "stats") }.onChange(of: model.home?.rp) { _, _ in s = Engine.math.get(StatsInfo.self, "stats") }
        }
    }
    @ViewBuilder private func page(_ s: StatsInfo) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 14) { VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "right") }.frame(minWidth: 360); MonthCard(days: s.days, full: 10, unit: "right").frame(minWidth: 340) }
            VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "right"); MonthCard(days: s.days, full: 10, unit: "right") }
        }.padding(.horizontal, 16).padding(.bottom, 10)
    }
    private func numbers(_ s: StatsInfo) -> some View {
        NumberCard(items: [("\(s.right)", "right"), ("\(s.streak)", "day streak"), ("\(s.row)", "best in a row"), ("\(s.mastered)/\(s.topics)", "topics"), ("\(s.tests)/\(s.units)", "unit tests"), ("\(s.quick)", "Quick Play")])
    }
}

/// Six numbers on one card.
struct NumberCard: View {
    let items: [(String, String)]
    @Environment(\.palette) private var palette
    var body: some View {
        Card(padding: 14) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 14) {
                ForEach(items.indices, id: \.self) { k in
                    VStack(spacing: 1) { Text(items[k].0).font(.system(size: 24, weight: .bold, design: .serif)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7); Text(items[k].1).font(.caption).foregroundStyle(palette.muted).lineLimit(1).minimumScaleFactor(0.85) }
                        .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
                }
            }
        }
    }
}

struct WeekCard: View {
    let week: [StatsInfo.Day], unit: String
    @Environment(\.palette) private var palette
    var body: some View {
        let top = max(5, week.map(\.n).max() ?? 0)
        return Card(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack { Text("Last 7 days").font(.subheadline.weight(.bold)); Spacer(); Text("\(week.map(\.n).reduce(0, +)) \(unit)").font(.footnote).foregroundStyle(palette.muted) }
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, d in
                        VStack(spacing: 4) { Text(d.n > 0 ? short(d.n) : " ").font(.caption2.monospacedDigit()).foregroundStyle(palette.muted); RoundedRectangle(cornerRadius: 6, style: .continuous).fill(d.today ? palette.accent : palette.accent.opacity(0.4)).frame(height: max(4, 74 * CGFloat(d.n) / CGFloat(top))); Text(d.d).font(.caption2.weight(d.today ? .bold : .regular)) }.frame(maxWidth: .infinity)
                    }
                }.frame(height: 112, alignment: .bottom)
            }
        }
    }
    private func short(_ n: Int) -> String { n >= 10_000 ? "\(n / 1000)k" : n >= 1000 ? String(format: "%.1fk", Double(n) / 1000) : "\(n)" }
}

struct MonthCard: View {
    let days: [String: Int], full: Int, unit: String
    @Environment(\.palette) private var palette
    @State private var month = Date()
    var body: some View {
        let cal = Calendar.current, first = cal.date(from: cal.dateComponents([.year, .month], from: month)) ?? month, count = cal.range(of: .day, in: .month, for: first)?.count ?? 30, lead = cal.component(.weekday, from: first) - 1, y = cal.component(.year, from: first), m = cal.component(.month, from: first), now = cal.dateComponents([.year, .month, .day], from: Date())
        return Card(padding: 14) {
            VStack(spacing: 9) {
                HStack { Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 34, height: 28).contentShape(Rectangle()) }.accessibilityLabel("Last month"); Spacer(); Text(first, format: .dateTime.month(.wide).year()).font(.subheadline.weight(.bold)); Spacer(); Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 34, height: 28).contentShape(Rectangle()) }.disabled(cal.isDate(first, equalTo: Date(), toGranularity: .month)).accessibilityLabel("Next month") }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
                    ForEach(Array("SMTWTFS".enumerated()), id: \.offset) { _, c in Text(String(c)).font(.caption2.weight(.semibold)).foregroundStyle(palette.muted) }
                    ForEach(0..<42, id: \.self) { k in      // always six rows, so the card never changes height
                        if k < lead || k >= lead + count { Color.clear.frame(height: 30) } else {
                            let d = k - lead + 1, n = days["\(y)-\(m)-\(d)"] ?? 0
                            Text("\(d)").font(.caption.monospacedDigit().weight(n > 0 ? .bold : .regular)).foregroundStyle(n >= full ? (palette.dark ? Color.black.opacity(0.85) : .white) : palette.ink.opacity(n > 0 ? 1 : 0.55)).frame(maxWidth: .infinity, minHeight: 30)
                                .background(n > 0 ? palette.accent.opacity(n >= full ? 1 : 0.3) : palette.ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay { if now.year == y, now.month == m, now.day == d { RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(palette.ink, lineWidth: 1.6) } }.accessibilityLabel("\(d): \(n) \(unit)")
                        }
                    }
                }
            }
        }
    }
    private func move(_ n: Int) { month = Calendar.current.date(byAdding: .month, value: n, to: month) ?? month }
}

// MARK: - Settings

struct BackupFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json, .plainText]
    var text: String
    init(text: String) { self.text = text }
    init(configuration: ReadConfiguration) throws { text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
}

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var name = ""
    @State private var out: BackupFile?
    @State private var exporting = false
    @State private var importing = false
    @State private var pending: String?
    @State private var remind = false
    @State private var time = Calendar.current.date(bySettingHour: 16, minute: 0, second: 0, of: Date()) ?? Date()
    private func flag(_ key: String, _ v: Bool) -> Binding<Bool> { Binding(get: { v }, set: { model.set(key, $0) }) }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section { HStack { Text("Name"); TextField("Optional", text: $name).multilineTextAlignment(.trailing).submitLabel(.done).onSubmit { model.set("name", name) } } }
                    if model.subject == "read" { ReadSettings() } else { Section("Learning") {
                        Toggle("Show Spanish too", isOn: flag("spanish", model.prefs.spanish)); Toggle("Start with easier numbers", isOn: flag("ramp", model.prefs.ramp))
                    } }
                    Section("Every day") {
                        Toggle("Daily reminder", isOn: Binding(get: { remind }, set: { remind = $0; model.setReminder($0 ? time : nil) }))
                        if remind { DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute).onChange(of: time) { _, t in model.setReminder(t) } }
                    }
                    Section("Feel") { Toggle("Sounds", isOn: flag("sound", model.prefs.sound)); Toggle("Vibration", isOn: flag("haptics", model.prefs.haptics)); Toggle("Simple mode (no confetti)", isOn: flag("simple", model.prefs.simple)) }
                    Section {
                        Button { out = BackupFile(text: model.backup()); exporting = true } label: { Label("Save a backup", systemImage: "square.and.arrow.down").foregroundStyle(palette.ink) }
                        Button { importing = true } label: { Label("Load a backup", systemImage: "arrow.counterclockwise").foregroundStyle(palette.ink) }
                        NavigationLink("Privacy and about") { AboutView() }
                    }
                }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
            }
            .listSectionSpacing(14).scrollContentBackground(.hidden).background { ThemeBackground() }.contentMargins(.top, 4, for: .scrollContent).navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .onAppear { name = model.prefs.name; let p = model.prefs.reminder.split(separator: ":").compactMap { Int($0) }; remind = p.count == 2; if p.count == 2 { time = Calendar.current.date(bySettingHour: p[0], minute: p[1], second: 0, of: Date()) ?? time } }
            .onChange(of: model.prefs.reminder) { _, r in remind = !r.isEmpty }
            .onDisappear { if name != model.prefs.name { model.set("name", name) } }
            .fileExporter(isPresented: $exporting, document: out, contentType: .json, defaultFilename: "Atom backup") { if case .success = $0 { model.say("Backup saved") } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .plainText, .data]) { r in
                guard case .success(let url) = r else { return }
                let ok = url.startAccessingSecurityScopedResource(); defer { if ok { url.stopAccessingSecurityScopedResource() } }
                if let d = try? Data(contentsOf: url) { pending = String(decoding: d, as: UTF8.self) } else { model.say("That file could not be opened") }
            }
            .alert("Replace the progress on this device?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
                Button("Replace", role: .destructive) { let t = pending ?? ""; pending = nil; if model.restore(t) { model.say("Backup loaded") } else { model.say("That is not an Atom backup") } }
                Button("Cancel", role: .cancel) { pending = nil }
            }
        }
    }
}

struct ReadSettings: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var p = ReadPrefs()
    @State private var asking = false
    @State private var word = ""
    private func flag(_ k: String, _ v: Bool) -> Binding<Bool> { Binding(get: { v }, set: { save(k, $0) }) }
    private func save(_ k: String, _ v: Any) { model.setReading(k, v); load(); model.refresh() }
    private func load() { p = Engine.read.get(ReadPrefs.self, "settings") ?? ReadPrefs() }
    var body: some View {
        Section("Reading") {
            Stepper("Daily goal: \(p.goal.formatted()) words", value: Binding(get: { p.goal }, set: { save("goal", $0) }), in: 1000...20000, step: 500)
            Toggle("Streak counts weekdays only", isOn: flag("weekdays", p.weekdays)); Toggle("Start slow, then speed up", isOn: flag("ramp", p.ramp)); Toggle("Speed tips", isOn: flag("coach", p.coach)); Toggle("One question after a chapter", isOn: flag("recap", p.recap)); Toggle("Wikipedia and web articles", isOn: flag("web", p.web))
            Picker("Rest your eyes", selection: Binding(get: { p.eyes }, set: { save("eyes", $0) })) { Text("Off").tag(0); Text("Every 10 min").tag(10); Text("Every 20 min").tag(20); Text("Every 30 min").tag(30) }
            Button { if p.free { Engine.read.raw("free", [false]); load() } else { word = ""; asking = true } } label: { HStack { Text("Speed limit").foregroundStyle(palette.ink); Spacer(); Text(p.free ? "Unlocked" : "\(p.cap) wpm").foregroundStyle(palette.muted); Image(systemName: p.free ? "lock.open.fill" : "lock.fill").font(.footnote).foregroundStyle(palette.muted) } }
        }
        .onAppear(perform: load)
        .alert("Teacher password", isPresented: $asking) {
            SecureField("Password", text: $word); Button("Unlock") { if Teacher.check(word) { Engine.read.raw("free", [true]); load(); model.say("Speeds up to 600 are open") } else { model.say("That password isn’t right") } }; Button("Cancel", role: .cancel) {}
        } message: { Text(p.next.isEmpty ? "This opens every speed." : p.next + ". A teacher can open every speed now.") }
    }
}

struct AboutView: View {
    @Environment(\.palette) private var palette
    var body: some View {
        List {
            Group {
                Section("Privacy") { Text("Atom has no accounts, no ads and no tracking. Your name, answers, books and rewards stay on this device."); Text("Two things use the internet: Find free books, and Topics and articles. They send only the words you search for and the book or page you pick."); Text("A backup is a file you save yourself. You choose where it goes.") }
                Section("About") { Text("Made by Mr. Lovrien, an 8th grade math teacher."); Text("Topics come from Wikipedia, shared under CC BY-SA 4.0."); LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") }
            }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
        }.scrollContentBackground(.hidden).background { ThemeBackground() }.navigationTitle("Privacy and about").navigationBarTitleDisplayMode(.inline)
    }
}
