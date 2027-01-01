import SwiftUI
import UniformTypeIdentifiers

// MARK: - Home

/// Today's three missions and the one for the week.
struct MissionCard: View {
    let today: [(String, Int, Int)], week: (String, Int, Int), snug: Bool
    var fill = false
    @Environment(\.palette) private var palette
    var body: some View {
        Card(padding: snug ? 10 : 14) {
            VStack(spacing: snug ? 5 : 9) {
                HStack { Tx("Today’s missions").font(.a(15, 800)); Spacer(); Tx("\(today.filter { $0.1 >= $0.2 }.count) of \(today.count)").font(.a(13, 550).monospacedDigit()).foregroundStyle(palette.muted) }
                ForEach(today.indices, id: \.self) { k in line(today[k]) }
                Divider(); line(("This week: " + week.0.replacingOccurrences(of: " this week", with: ""), week.1, week.2))
            }
        }
    }
    private func line(_ m: (String, Int, Int)) -> some View {
        let done = m.1 >= m.2
        return HStack(spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle").foregroundStyle(done ? palette.good : palette.muted.opacity(0.6)).contentTransition(.symbolEffect(.replace))
            Tx(m.0).font(.a(15, 550)).lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true); Spacer(minLength: 4)
            Tx(done ? "Done" : "\(m.1.formatted())/\(m.2.formatted())").font(.a(13, 550).monospacedDigit()).foregroundStyle(done ? palette.good : palette.muted).fixedSize()
        }.frame(maxHeight: fill ? .infinity : nil).accessibilityElement(children: .combine)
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
                Tx("How far have you gotten in 8th grade math?").font(.a(22, 900, 108)).fixedSize(horizontal: false, vertical: true)
                Tx("Atom asks a few questions from each unit up to there. Then you skip what you know.").foregroundStyle(palette.muted)
                Picker(L("Last unit"), selection: $last) { ForEach(model.units.filter { !$0.honors }) { Tx("\($0.label): \($0.name)").tag($0.n) } }.pickerStyle(.wheel)
                Button(L("Start")) {
                    let list = model.units.map(\.n).filter { $0 <= last }
                    go = "[" + list.map { $0 == $0.rounded() ? String(Int($0)) : String($0) }.joined(separator: ",") + "]"; dismiss()
                }.buttonStyle(PrimaryButton())
            }.padding(22).frame(maxHeight: .infinity).background(palette.bg.ignoresSafeArea())
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L("Not now")) { dismiss() } } }.navigationBarTitleDisplayMode(.inline)
        }.presentationDetents([.height(500)])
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
        Group {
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
            .navigationTitle(L("All rewards")).navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: load).onChange(of: model.look) { _, _ in load() }
            .sheet(isPresented: $box) { BoxSheet().presentationDetents([.height(440)]).themed(palette).environmentObject(model) }
            #if DEBUG
            .navigationDestination(item: $demo) { d in switch d { case "season": SeasonView(); case "badges": BadgesView(); case "fire": RewardListView(cat: RewardCat(id: "fire", name: "Boosters", sub: "", have: 0, of: 0, using: "")); case "themes": RewardListView(cat: RewardCat(id: "theme", name: "Themes", sub: "", have: 0, of: 0, using: "")); default: RewardListView(cat: RewardCat(id: "hat", name: "Hats", sub: "", have: 0, of: 0, using: "")) } }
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
                    Button { if r.boxes > 0 { box = true } else { model.say(r.boxDays == 1 ? "One more day of missions to the next box" : "\(r.boxDays) more days of missions to the next box") } } label: { pill("Box", r.boxes > 0 ? "Open it" : r.boxDays == 1 ? "1 more day" : "\(r.boxDays) days", "shippingbox.fill", hot: r.boxes > 0) }.buttonStyle(Press()).accessibilityLabel(L("Mystery box"))
                }
            }
            VStack(spacing: 8) { ForEach(Self.rows(cats, cols), id: \.first?.id) { line in HStack(spacing: 8) { ForEach(line) { c in tileLink(c, tile) } } } }
        }.pageSides().padding(.top, 4).padding(.bottom, 8).fixedSize(horizontal: false, vertical: true)
    }
    /// Every row is full. The first rows take one more tile when it does not come out even.
    private static func rows(_ l: [RewardCat], _ cols: Int) -> [[RewardCat]] {
        let n = max(1, (l.count + cols - 1) / cols), small = l.count / n, extra = l.count % n
        var out: [[RewardCat]] = [], at = 0
        for r in 0..<n { let k = small + (r < extra ? 1 : 0); out.append(Array(l[at..<min(l.count, at + k)])); at += k }
        return out.filter { !$0.isEmpty }
    }
    private func tileLink(_ c: RewardCat, _ tile: CGFloat) -> some View {
        NavigationLink { RewardListView(cat: c) } label: {
            VStack(spacing: 2) {
                CatPicture(cat: c.id, look: model.look, name: model.prefs.name, pic: c.pic ?? "").frame(maxWidth: .infinity, maxHeight: .infinity)
                Tx(c.name).font(.a(12.5, 700)).lineLimit(1).minimumScaleFactor(0.75)
                Tx("\(c.have) of \(c.of)").font(.a(11.5, 550).monospacedDigit()).foregroundStyle(palette.muted).lineLimit(1)
            }.padding(.top, 7).padding(.bottom, 6).padding(.horizontal, 4).frame(height: tile).background(palette.surface.opacity(palette.picture ? 0.94 : 1), in: RoundedRectangle(cornerRadius: 18, style: .continuous)).contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityLabel(L("\(c.name), \(c.have) of \(c.of)"))
    }
    /// Atom the way he looks right now, with the name, title and rank that go with him.
    private func stage(_ big: Bool) -> some View {
        HStack(spacing: big ? 18 : 12) {
            AtomView(look: model.look, float: !model.prefs.simple, part: .init(life: "dress", enter: "arrive")).frame(width: big ? 140 : 58, height: big ? 152 : 62)
            VStack(alignment: .leading, spacing: big ? 5 : 1) {
                Tx(model.prefs.name.isEmpty ? "Your Atom" : model.prefs.name + "’s Atom").font(big ? .big(24) : .a(17, 800)).lineLimit(1).minimumScaleFactor(0.7)
                if big { Tx(model.look.title).font(.a(15, 550)).foregroundStyle(palette.muted).lineLimit(2) }
                HStack(spacing: 6) { ArtImage(name: rank.0).frame(width: big ? 30 : 22, height: big ? 30 : 22); Tx(rank.1).font(.a(15, 700)).lineLimit(1) }
            }
            Spacer(minLength: 0)
        }.padding(.horizontal, 8).padding(.vertical, big ? 4 : 0)
    }
    private func pill(_ t: String, _ s: String, _ icon: String, hot: Bool = false) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundStyle(hot ? palette.onAccent : palette.accent)
            VStack(alignment: .leading, spacing: 0) { Tx(t).font(.a(13, 800)); Tx(s).font(.a(11.5, 550)).opacity(0.7) }.lineLimit(1).minimumScaleFactor(0.8)
        }.foregroundStyle(hot ? palette.onAccent : palette.ink).padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 46).background(hot ? AnyShapeStyle(palette.accent) : AnyShapeStyle(palette.surface.opacity(palette.picture ? 0.94 : 1)), in: RoundedRectangle(cornerRadius: 16, style: .continuous)).contentShape(Rectangle())
    }
    private func load() { cats = model.engine.get([RewardCat].self, "cats") ?? [] }
    private var read: Bool { model.subject == "read" }
    private var rank: (String, String) { read ? (model.reading?.img ?? "", model.reading?.rank ?? "") : (model.home?.img ?? "", model.home?.rank ?? "") }
    private var season: HomeInfo.Season? { read ? model.reading?.season : model.home?.season }
}

/// What is in use right now, or the newest one they own, in place of a plain icon.
struct CatPicture: View {
    let cat: String, look: Look, name: String, pic: String
    @Environment(\.palette) private var palette
    private func sign(_ i: String) -> some View { Image(systemName: i).font(.system(size: 21, weight: .medium)).foregroundStyle(palette.accent) }
    private func worn(_ img: String, _ icon: String) -> some View {
        Group { if img.isEmpty { sign(icon) } else { RewardPicture(cat: cat, id: cat, img: img, colors: []).aspectRatio(1, contentMode: .fit).background(palette.accent.opacity(palette.dark ? 0.2 : 0.1)).clipShape(Circle()) } }
    }
    var body: some View {
        switch cat {
        case "theme": RewardPicture(cat: "theme", id: look.theme, img: "", colors: []).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.ink.opacity(0.12))).padding(.horizontal, 6).padding(.bottom, 2)
        case "hat": worn(look.hat.isEmpty ? pic : look.hat, "crown")
        case "face": worn(look.face.isEmpty ? pic : look.face, "eyeglasses")
        case "neck": worn(look.neck.isEmpty ? pic : look.neck, "tshirt")
        case "fire": ArtImage(name: look.fire.isEmpty ? pic.isEmpty ? "bo_classic" : pic : "bo_" + look.fire).padding(2)
        case "atomc": AtomView(look: { var l = Look(); l.color = look.color; return l }())
        case "title": Tx(look.title).font(.a(13, 800)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.6).padding(.horizontal, 3)
        case "nflair": let c = (look.name ?? []).map { Color(hex: $0) }; Tx(name.isEmpty ? "Name" : name).font(.a(17, 800)).lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(c.count > 1 ? AnyShapeStyle(LinearGradient(colors: c, startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(palette.ink)).padding(.horizontal, 4)
        case "stamp": if look.stamp.isEmpty, pic.isEmpty { sign("seal") } else { ArtImage(name: look.stamp.isEmpty ? pic : look.stamp).padding(4) }
        case "accent": Circle().fill(palette.accent).frame(width: 28, height: 28)
        case "font": Tx("Aa").font(Fonts.font(look.font ?? "serif", 23, bold: true)).foregroundStyle(palette.ink)
        case "pivot": RewardPicture(cat: "pivot", id: "", img: "", colors: look.pivot.flatMap { $0.isEmpty ? nil : [$0] } ?? []).scaleEffect(0.8)
        case "wfx": Tx("Aa").font(.a(23, 800)).foregroundStyle(palette.ink).modifier(WordFX(kind: look.wfx ?? "", color: palette.accent))
        case "conf", "celeb": if look.celeb.isEmpty, pic.isEmpty { sign("party.popper") } else { Tx(look.celeb.isEmpty ? pic : look.celeb).font(.system(size: 26)) }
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
    private var dress: Bool { ["hat", "face", "neck", "fire", "atomc"].contains(cat.id) }
    private var sorted: [RewardItem] { items.filter(\.on) + items.filter { !$0.on }.sorted { p($0) > p($1) } }
    private func p(_ i: RewardItem) -> Double { i.of > 0 ? i.have / i.of : 0 }

    var body: some View {
        ScrollView {
            if ["title", "sound", "chime", "greet", "nflair", "font"].contains(cat.id) {
                LazyVStack(spacing: 8) { ForEach(sorted) { i in tap(i) { row(i) } } }.padding(.vertical, 16).pageSides()
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104, maximum: 170), spacing: 12)], spacing: 12) { ForEach(sorted) { i in tap(i) { tile(i) } } }.padding(.vertical, 16).pageSides()
            }
        }
        .environment(\.patient, true)
        .background { ThemeBackground().environment(\.patient, false) }.navigationTitle(L(cat.name)).navigationBarTitleDisplayMode(.inline)
        .overlay { if burst > 0 { ConfettiView(emoji: model.look.celeb).id(burst).ignoresSafeArea() } }
        .safeAreaInset(edge: .top) { if dress { AtomView(look: model.look, float: true, part: .init(life: "dress", enter: "arrive", grow: cat.id == "fire" ? 0.94 : 0)).environment(\.patient, false).frame(height: cat.id == "fire" ? 156 : 138).frame(maxWidth: .infinity).padding(.vertical, 6).background(.bar) } }
        .onAppear { items = model.engine.get([RewardItem].self, "items", cat.id) ?? [] }
        .sheet(item: $locked) { i in LockedSheet(cat: cat.id, item: i).presentationDetents([.height(330)]).presentationDragIndicator(.visible).themed(palette).environmentObject(model) }
    }
    private func wear(_ i: RewardItem) { model.equip(cat.id, i.id); if ["conf", "celeb"].contains(cat.id), !model.prefs.simple { burst += 1 }; items = model.engine.get([RewardItem].self, "items", cat.id) ?? [] }
    private func tap<V: View>(_ i: RewardItem, @ViewBuilder _ v: () -> V) -> some View {
        Button { if i.on { if ["theme", "accent"].contains(cat.id) { Fade.over { wear(i) } } else { withAnimation(.snappy) { wear(i) } } } else { locked = i } } label: { v() }
            .buttonStyle(Press()).accessibilityLabel(L("\(i.name). \(i.use ? "In use" : i.on ? "Unlocked" : "Locked. " + i.need)"))
    }
    private func tile(_ i: RewardItem) -> some View {
        VStack(spacing: 6) {
            RewardPicture(cat: cat.id, id: i.id, img: i.img, colors: i.c).frame(height: 92).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)).opacity(i.on ? 1 : 0.5)
                .overlay(alignment: .topTrailing) { if !i.on { Image(systemName: "lock.fill").font(.caption2).padding(5).background(.regularMaterial, in: Circle()).padding(4) } }
            Tx(i.name).font(.a(12.5, 700)).lineLimit(1).minimumScaleFactor(0.8)
            if !i.on, i.of > 0 { Bar(value: i.have / i.of, color: palette.accent, height: 4) }
        }
        .padding(8).background(palette.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(i.use ? palette.accent : .clear, lineWidth: 3)).contentShape(Rectangle())
    }
    private func name(_ i: RewardItem) -> some View {
        Group {
            if cat.id == "nflair", i.c.count > 1 { Tx(i.name).foregroundStyle(LinearGradient(colors: i.c.map { Color(hex: $0) }, startPoint: .leading, endPoint: .trailing)) } else { Tx(i.name) }
        }.font(cat.id == "font" ? Fonts.font(i.id, 18) : .a(18, 800))
    }
    private func row(_ i: RewardItem) -> some View {
        HStack { VStack(alignment: .leading, spacing: 2) { name(i); if !i.on || cat.id == "greet" && !i.need.isEmpty { Tx(i.need).font(.a(12.5, 550)).foregroundStyle(palette.muted) } }; Spacer(); Image(systemName: i.use ? "checkmark.circle.fill" : i.on ? "circle" : "lock.fill").foregroundStyle(i.use ? palette.accent : palette.muted.opacity(0.7)) }
            .padding(.horizontal, 16).padding(.vertical, 11).frame(maxWidth: .infinity).background(palette.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 14, style: .continuous)).opacity(i.on ? 1 : 0.75).contentShape(Rectangle())
    }
}

struct RewardPicture: View {
    let cat: String, id: String, img: String, colors: [String]
    @Environment(\.palette) private var palette
    var body: some View {
        switch cat {
        case "theme":
            if id == "auto" { WorldsPicture() } else {
            let p = Palette.make(id)
            ZStack {
                p.bg
                if p.picture { GeometryReader { g in ArtImage(name: "tt_" + id, fill: true).frame(width: g.size.width, height: g.size.height, alignment: .bottom).clipped() } }
                ViewThatFits {
                    HStack(spacing: 5) { Tx("Aa").font(.a(17, 800)).foregroundStyle(p.ink).fixedSize(); Circle().fill(p.accent).frame(width: 11, height: 11) }.padding(.horizontal, 9).padding(.vertical, 5).background(p.surface.opacity(0.92), in: Capsule())
                    Circle().fill(p.accent).frame(width: 14, height: 14).padding(5).background(p.surface.opacity(0.92), in: Circle())
                }
            }
            }
        case "hat", "face", "neck":
            if img.isEmpty { AtomView(look: Look()) } else { GeometryReader { g in zoom(g.size) } }
        case "fire": ArtImage(name: img.isEmpty ? "bo_classic" : img).padding(4)
        case "atomc": AtomView(look: { var l = Look(); if !img.isEmpty { l.color = img }; return l }())
        case "stamp": if img.isEmpty { Image(systemName: "nosign").font(.title).foregroundStyle(palette.muted) } else { ArtImage(name: img).padding(8) }
        case "pivot": Text("\(Text("re"))\(Text("a").foregroundStyle(colors.first.map { Color(hex: $0) } ?? palette.accent))\(Text("d"))").font(.a(30, 800)).foregroundStyle(palette.ink)
        case "wfx": Tx("Aa").font(.a(34, 800)).foregroundStyle(palette.ink).modifier(WordFX(kind: id, color: palette.accent))
        case "nflair": if colors.count > 1 { LinearGradient(colors: colors.map { Color(hex: $0) }, startPoint: .leading, endPoint: .trailing).overlay { Tx("Aa").font(.a(20, 900, 108)).foregroundStyle(.white) } } else { Image(systemName: "character.cursor.ibeam").font(.title2).foregroundStyle(palette.muted) }
        case "title", "greet", "font", "sound", "chime": Image(systemName: cat == "sound" || cat == "chime" ? "music.note" : cat == "greet" ? "bubble.left.fill" : "textformat").font(.title2).foregroundStyle(palette.muted)
        case "accent": if colors.count == 2 { HStack(spacing: 0) { Color(hex: colors[0]); Color(hex: colors[1]) } } else { palette.accent.overlay { Tx("Theme").font(.a(12.5, 800)).foregroundStyle(.white) } }
        default: Tx(id == "none" ? "–" : img).font(.system(size: 44))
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

/// The Worlds theme: a piece of the unit you are in.
private struct WorldsPicture: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    var body: some View {
        GeometryReader { g in
            if let d = picture(g.size) { ZStack { d.base; WorldPicture(d: d) }.clipped() }
        }
    }
    private func picture(_ s: CGSize) -> Sketch? {
        var b = Worlds.Box(); b.ph = true; b.w = s.width; b.h = s.height; b.ground = s.height * 0.85; b.fx = s.width * 0.6; b.fy = s.height * 0.45; b.s = s.height * 0.8
        return Worlds.scene(model.subject == "read" ? Worlds.place(model.reading?.book?.title).n : model.home?.world ?? 1, b, Palette.make(Worlds.first))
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
            Tx(item.name).font(.a(22, 900, 108))
            Tx(item.need).multilineTextAlignment(.center).foregroundStyle(palette.muted)
            if item.of > 0 { VStack(spacing: 6) { Bar(value: item.have / item.of, color: palette.accent, height: 9); Tx("\(Int(item.have)) of \(Int(item.of))").font(.a(13, 550).monospacedDigit()).foregroundStyle(palette.muted) } }
            Button(L("OK")) { dismiss() }.buttonStyle(PrimaryButton())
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
                        Tx(s.name).font(.a(34, 900, 108))
                        HStack { Tx("Level \(s.level)").font(.a(17, 800)); Spacer(); Tx("Ends \(s.ends)").font(.a(15, 550)).opacity(0.85) }
                        ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.25)); GeometryReader { g in Capsule().fill(.white).frame(width: max(10, g.size.width * Double(s.level) / Double(s.max))) } }.frame(height: 9)
                        Tx(s.level >= s.max ? "You reached the top. Every reward is yours." : s.mins != nil ? "\(BookInfo.time(s.mins ?? 1)) of reading to level \(s.level + 1). Math counts too." : "\(max(0, Int(s.need - s.xp))) more right to level \(s.level + 1). About 10 minutes a school day gets you to 100.").font(.a(15, 550)).opacity(0.9).fixedSize(horizontal: false, vertical: true)
                    }.foregroundStyle(.white).padding(.vertical, 6).listRowBackground(Rectangle().fill(c.gradient))
                }
                Section(L("Rewards")) {
                    ForEach(s.items) { i in
                        HStack(spacing: 13) {
                            Text("\(i.lvl)").font(.a(15, 800).monospacedDigit()).foregroundStyle(i.got ? .white : palette.ink).frame(width: 36, height: 30).background(i.got ? c : palette.ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            Group { if i.cat == "title" { Image(systemName: "textformat").font(.title2).foregroundStyle(palette.muted) } else if i.cat == "sound" || i.cat == "chime" { Image(systemName: "music.note").font(.title2).foregroundStyle(palette.muted) } else { RewardPicture(cat: i.cat, id: i.id, img: i.img, colors: i.c ?? []) } }.frame(width: 52, height: 46).clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            VStack(alignment: .leading, spacing: 0) { Tx(i.name).lineLimit(1).minimumScaleFactor(0.65); Tx(i.label).font(.a(12.5, 550)).foregroundStyle(palette.muted) }
                            Spacer(minLength: 0); Image(systemName: i.got ? "checkmark.circle.fill" : "lock.fill").foregroundStyle(i.got ? palette.good : palette.muted.opacity(0.6))
                        }
                    }
                }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
                Section(L(s.mins != nil ? "Events" : "Holiday passes")) {
                    ForEach(s.passes) { p in
                        DisclosureGroup {
                            ForEach(Array(p.items.enumerated()), id: \.offset) { _, r in HStack { Tx("\(r.need.formatted()) \(p.unit ?? "missions")").font(.a(13, 550).monospacedDigit()).foregroundStyle(palette.muted).frame(width: 96, alignment: .leading); Tx(r.name); Spacer(); Tx(r.cat).font(.a(12.5, 550)).foregroundStyle(palette.muted); if r.got { Image(systemName: "checkmark.circle.fill").foregroundStyle(palette.good) } } }
                        } label: { HStack(spacing: 12) { EventMark(id: p.id, size: 36); VStack(alignment: .leading, spacing: 0) { Tx(p.name); Tx(p.state == "active" ? "On now · \(p.have.formatted()) of \((p.goal ?? 15).formatted()) \(p.unit ?? "missions")" : p.state == "over" ? (p.unit == nil ? "Ended · \(p.have) of 15" : "Back next year") : p.when).font(.a(12.5, 550)).foregroundStyle(p.state == "active" ? palette.accent : palette.muted) } } }
                    }
                }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
            }
        }
        .listSectionSpacing(14).pageList(2).navigationTitle(L("Season pass")).navigationBarTitleDisplayMode(.inline)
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
                    Button { open = b } label: { VStack(spacing: 6) { Medal(b: b, size: 72); Tx(b.name).font(.a(12.5, 700)).lineLimit(2).multilineTextAlignment(.center).frame(height: 32, alignment: .top) } }.buttonStyle(Press()).accessibilityLabel(L("\(b.name). \(b.on ? "Earned" : b.how)"))
                }
            }.padding(.vertical, 16).pageSides()
        }
        .background { ThemeBackground() }.navigationTitle(L("\(list.filter(\.on).count) of \(list.count) badges")).navigationBarTitleDisplayMode(.inline)
        .onAppear { list = model.engine.get([Badge].self, "badges") ?? [] }
        .sheet(item: $open) { b in VStack(spacing: 14) { Medal(b: b, size: 124); Tx(b.name).font(.a(22, 900, 108)); Tx(b.how).foregroundStyle(palette.muted).multilineTextAlignment(.center) }.padding(28).frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.surface.ignoresSafeArea()).presentationDetents([.height(300)]).presentationDragIndicator(.visible).themed(palette) }
    }
}

/// A struck medal: a metal rim that gets better the harder it was, colored enamel, a picture, and the number it took.
struct Medal: View {
    let b: Badge, size: CGFloat
    @Environment(\.palette) private var palette
    /// The picture, and 0 bronze, 1 silver, 2 gold, 3 blue steel
    private var kind: (String, Int) {
        let n = Double(b.id.drop { !$0.isNumber }) ?? 0, word = String(b.id.prefix { !$0.isNumber })
        func tier(_ s: Double, _ g: Double, _ d: Double) -> Int { n >= d ? 3 : n >= g ? 2 : n >= s ? 1 : 0 }
        switch b.id {
        case "first": return ("star.fill", 0)
        case "c1000": return ("checkmark", 2)
        case "learnAll": return ("graduationcap.fill", 3)
        case "perfect": return ("sparkles", 2)
        case "master": return ("crown.fill", 3)
        case "mission": return ("flag.fill", 1)
        case "gold": return ("shield.fill", 2)
        case "diamond": return ("diamond.fill", 3)
        case "champ": return ("trophy.fill", 2)
        case "w10k": return ("text.alignleft", 0)
        case "w100k": return ("text.alignleft", 2)
        case "w1m": return ("text.alignleft", 3)
        case "steady": return ("chart.bar.fill", 1)
        case "day5k": return ("hare.fill", 2)
        default: break
        }
        switch word {
        case "streak": return ("flame.fill", tier(10, 20, 99))
        case "c": return ("checkmark", tier(250, 1000, 2500))
        case "days", "str": return ("calendar", tier(14, 42, 100))
        case "rapid": return ("bolt.fill", tier(15, 25, 35))
        case "place": return ("binoculars.fill", tier(5, 10, 99))
        case "topic": return ("target", 0)
        case "unit": return ("square.stack.3d.up.fill", tier(1, 10, 99))
        case "test": return ("checkmark.seal.fill", tier(1, 5, 10))
        case "learn": return ("book.fill", tier(10, 30, 99))
        case "myst": return ("magnifyingglass", tier(5, 15, 30))
        case "boss": return ("shield.lefthalf.filled", tier(1, 4, 9))
        case "robot": return ("cpu.fill", 3)
        case "hour": return ("clock.fill", tier(10, 50, 99))
        case "book": return ("books.vertical.fill", tier(5, 25, 50))
        case "journal": return ("pencil.line", 1)
        default: return (b.id.hasPrefix("wk_") ? "calendar.badge.checkmark" : b.id.hasPrefix("s_") ? "eye.fill" : "star.fill", 1)
        }
    }
    private var number: String {
        if b.id.hasPrefix("ev_") || b.id == "perfect" { return "" }
        let t = b.mark.filter { $0.isNumber || $0 == "." || $0 == "K" || $0 == "k" || $0 == "M" }
        return t.first?.isNumber == true && t != "1" ? t : ""
    }
    private static let metals: [[String]] = [["#f0b98a", "#b06a34", "#7a431c"], ["#f4f7fb", "#a9b4c4", "#6d7889"], ["#ffe9a3", "#dda520", "#94640a"], ["#cfe8ff", "#5b8fd6", "#2a4d8f"]]
    var body: some View {
        let k = kind, m = b.on ? Self.metals[k.1].map { Color(hex: $0) } : [palette.ink.opacity(0.13), palette.ink.opacity(0.09), palette.ink.opacity(0.13)]
        let c = Color(hex: b.color), ev = b.id.hasPrefix("ev_")
        ZStack {
            Scallop(points: 18).fill(LinearGradient(colors: m, startPoint: .topLeading, endPoint: .bottomTrailing)).shadow(color: .black.opacity(b.on ? 0.22 : 0), radius: size * 0.04, y: size * 0.025)
            Circle().fill(LinearGradient(colors: m.reversed(), startPoint: .topLeading, endPoint: .bottomTrailing)).padding(size * 0.085)
            Circle().fill(b.on ? AnyShapeStyle(c.gradient) : AnyShapeStyle(palette.surface)).overlay { if b.on { Circle().fill(LinearGradient(colors: [.white.opacity(0.32), .clear], startPoint: .top, endPoint: .center)) } }.padding(size * 0.125)
            Group { if ev { ArtImage(name: "st_r_e_" + b.id.dropFirst(3)).saturation(b.on ? 1 : 0).opacity(b.on ? 1 : 0.4).frame(width: size * 0.62, height: size * 0.62) } else { Image(systemName: k.0).font(.system(size: size * 0.3, weight: .bold)).foregroundStyle(b.on ? AnyShapeStyle(.white) : AnyShapeStyle(palette.ink.opacity(0.28))).shadow(color: .black.opacity(b.on ? 0.25 : 0), radius: 1, y: 1) } }.offset(y: number.isEmpty ? 0 : -size * 0.05)
            if !number.isEmpty {
                Tx(number).font(.a(size * 0.17, 900)).foregroundStyle(b.on ? Color.black.opacity(0.75) : palette.ink.opacity(0.5)).padding(.horizontal, size * 0.08).padding(.vertical, size * 0.012)
                    .background { Capsule().fill(b.on ? AnyShapeStyle(LinearGradient(colors: [m[0], m[1]], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(palette.bg)); Capsule().strokeBorder(b.on ? m[2].opacity(0.7) : palette.ink.opacity(0.16), lineWidth: 1) }.offset(y: size * 0.33)
            }
        }.frame(width: size, height: size).drawingGroup()
    }
}

/// A round edge with soft bumps, like a coin or a seal.
struct Scallop: Shape {
    let points: Int
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), big = min(r.width, r.height) / 2, n = points * 8
        return Path { p in
            for i in 0...n {
                let a = Double(i) / Double(n) * 2 * .pi, d = big * (0.965 + 0.035 * cos(a * Double(points)))
                let q = CGPoint(x: c.x + d * sin(a), y: c.y - d * cos(a)); if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            p.closeSubpath()
        }
    }
}

// MARK: - Stats

struct StatsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var s: StatsInfo?
    var body: some View {
        Group {
            ZStack {
                ThemeBackground()
                if let s { GeometryReader { g in let fits = MonthCard.fits(g.size.width > 700); ViewThatFits(in: .vertical) { ForEach(fits, id: \.self) { k in page(s, k).frame(maxHeight: .infinity, alignment: .top) }; ScrollView { page(s, fits[1]) }.scrollIndicators(.hidden) }.frame(maxWidth: 1000).frame(maxWidth: .infinity) } }
            }.navigationTitle(L("Stats")).navigationBarTitleDisplayMode(.inline).onAppear { s = Engine.math.get(StatsInfo.self, "stats") }.onChange(of: model.home?.rp) { _, _ in s = Engine.math.get(StatsInfo.self, "stats") }
        }
    }
    @ViewBuilder private func page(_ s: StatsInfo, _ k: MonthCard.Size) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 14) { VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "right", bars: k.bars) }.frame(minWidth: 360); MonthCard(days: s.days, full: 10, unit: "right", grid: k.grid).frame(minWidth: 340) }
            VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "right", bars: k.bars); MonthCard(days: s.days, full: 10, unit: "right", grid: k.grid) }
        }.pageSides().padding(.bottom, 10)
    }
    private func numbers(_ s: StatsInfo) -> some View {
        NumberCard(items: [("\(s.right)", "right"), ("\(s.streak)", "day streak"), ("\(s.row)", "best in a row"), ("\(s.mastered)/\(s.topics)", "topics"), ("\(s.tests)/\(s.units)", "unit tests"), ("\(s.quick)", "Speed Run")])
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
                    VStack(spacing: 1) { Tx(items[k].0).font(.a(24, 800)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7); Tx(items[k].1).font(.a(12.5, 550)).foregroundStyle(palette.muted).lineLimit(1).minimumScaleFactor(0.85) }
                        .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
                }
            }
        }
    }
}

struct WeekCard: View {
    let week: [StatsInfo.Day], unit: String, bars: CGFloat
    @Environment(\.palette) private var palette
    var body: some View {
        let top = max(5, week.map(\.n).max() ?? 0)
        return Card(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack { Tx("Last 7 days").font(.a(15, 800)); Spacer(); Tx("\(week.map(\.n).reduce(0, +).formatted()) \(unit)").font(.a(13, 550)).foregroundStyle(palette.muted) }
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, d in
                        VStack(spacing: 4) { Tx(d.n > 0 ? short(d.n) : " ").font(.a(11.5, 550).monospacedDigit()).foregroundStyle(palette.muted); RoundedRectangle(cornerRadius: 6, style: .continuous).fill(d.today ? palette.accent : palette.accent.opacity(0.4)).frame(height: max(4, bars * CGFloat(d.n) / CGFloat(top))); Tx(d.d).font(.a(11.5, 550).weight(d.today ? .bold : .regular)) }.frame(maxWidth: .infinity)
                    }
                }.frame(height: bars + 38, alignment: .bottom)
            }
        }
    }
    private func short(_ n: Int) -> String { n >= 10_000 ? "\(n / 1000)k" : n >= 1000 ? String(format: "%.1fk", Double(n) / 1000) : "\(n)" }
}

struct MonthCard: View {
    /// How tall the days and the week's bars are. The biggest that fits the screen wins.
    struct Size: Hashable { var grid: CGFloat; var bars: CGFloat }
    static func fits(_ wide: Bool) -> [Size] { (wide ? [270, 220, 160, 110].map { Size(grid: $0 + 152, bars: $0) } : []) + small }
    private static let small = [Size(grid: 205, bars: 74), Size(grid: 178, bars: 74), Size(grid: 160, bars: 60), Size(grid: 140, bars: 48), Size(grid: 126, bars: 40)]
    let days: [String: Int], full: Int, unit: String, grid: CGFloat
    @Environment(\.palette) private var palette
    @State private var month = Date()
    var body: some View {
        let cal = Calendar.current, first = cal.date(from: cal.dateComponents([.year, .month], from: month)) ?? month, count = cal.range(of: .day, in: .month, for: first)?.count ?? 30, lead = cal.component(.weekday, from: first) - 1, y = cal.component(.year, from: first), m = cal.component(.month, from: first), rows = (lead + count + 6) / 7, cell = (grid - CGFloat(rows - 1) * 5) / CGFloat(rows), now = cal.dateComponents([.year, .month, .day], from: Date())
        return Card(padding: 14) {
            VStack(spacing: 9) {
                HStack { Button { move(-1) } label: { Image(systemName: "chevron.left").frame(width: 34, height: 28).contentShape(Rectangle()) }.accessibilityLabel(L("Last month")); Spacer(); Text(first, format: .dateTime.month(.wide).year()).font(.a(15, 800)); Spacer(); Button { move(1) } label: { Image(systemName: "chevron.right").frame(width: 34, height: 28).contentShape(Rectangle()) }.disabled(cal.isDate(first, equalTo: Date(), toGranularity: .month)).accessibilityLabel(L("Next month")) }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 7), spacing: 5) {
                    ForEach(Array((Lang.now.es ? "DLMMJVS" : "SMTWTFS").enumerated()), id: \.offset) { _, c in Text(String(c)).font(.a(11.5, 700)).foregroundStyle(palette.muted) }
                    ForEach(0..<rows * 7, id: \.self) { k in      // the rows share one height, so the card never changes size
                        if k < lead || k >= lead + count { Color.clear.frame(height: cell) } else {
                            let d = k - lead + 1, n = days["\(y)-\(m)-\(d)"] ?? 0
                            Text("\(d)").font(.a(12.5, 550).monospacedDigit().weight(n > 0 ? .bold : .regular)).foregroundStyle(n >= full ? (palette.dark ? Color.black.opacity(0.85) : .white) : palette.ink.opacity(n > 0 ? 1 : 0.55)).frame(maxWidth: .infinity).frame(height: cell)
                                .background(n > 0 ? palette.accent.opacity(n >= full ? 1 : 0.3) : palette.ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay { if now.year == y, now.month == m, now.day == d { RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(palette.ink, lineWidth: 1.6) } }.accessibilityLabel(L("\(d): \(n) \(unit)"))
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
        Group {
            Form {
                Group {
                    Section {
                        Picker(L("Language"), selection: Binding(get: { Lang.now.es }, set: { model.speakSpanish($0) })) { Text("English").tag(false); Text("Español").tag(true) }.pickerStyle(.segmented)
                    }
                    Section { HStack { Tx("Name"); TextField(L("Optional"), text: $name).multilineTextAlignment(.trailing).submitLabel(.done).onSubmit { model.set("name", name) } } }
                    if model.subject == "read" { ReadSettings() } else { Section(L("Learning")) {
                        Toggle(L("Show Spanish too"), isOn: flag("spanish", model.prefs.spanish)); Toggle(L("Start with easier numbers"), isOn: flag("ramp", model.prefs.ramp)); Toggle(isOn: flag("honors", model.prefs.honors ?? false)) { VStack(alignment: .leading, spacing: 2) { Tx("Honors math"); Tx("Five more units on the Map").font(.a(14, 550)).foregroundStyle(palette.muted) } }
                    } }
                    Section(L("Every day")) {
                        Toggle(L("Daily reminder"), isOn: Binding(get: { remind }, set: { remind = $0; model.setReminder($0 ? time : nil) }))
                        if remind { DatePicker(L("Time"), selection: $time, displayedComponents: .hourAndMinute).onChange(of: time) { _, t in model.setReminder(t) } }
                    }
                    Section(L("Feel")) { Toggle(L("Sounds"), isOn: flag("sound", model.prefs.sound)); Toggle(L("Vibration"), isOn: flag("haptics", model.prefs.haptics)); Toggle(L("Simple mode (no confetti)"), isOn: flag("simple", model.prefs.simple)) }
                    Section {
                        Button { out = BackupFile(text: model.backup()); exporting = true } label: { Label(L("Save a backup"), systemImage: "square.and.arrow.down").foregroundStyle(palette.ink) }
                        Button { importing = true } label: { Label(L("Load a backup"), systemImage: "arrow.counterclockwise").foregroundStyle(palette.ink) }
                        NavigationLink(L("Privacy and about")) { AboutView() }
                    }
                }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
            }
            .listSectionSpacing(14).pageList().navigationTitle(L("Settings")).navigationBarTitleDisplayMode(.inline)
            .onAppear { name = model.prefs.name; let p = model.prefs.reminder.split(separator: ":").compactMap { Int($0) }; remind = p.count == 2; if p.count == 2 { time = Calendar.current.date(bySettingHour: p[0], minute: p[1], second: 0, of: Date()) ?? time } }
            .onChange(of: model.prefs.reminder) { _, r in remind = !r.isEmpty }
            .onDisappear { if name != model.prefs.name { model.set("name", name) } }
            .fileExporter(isPresented: $exporting, document: out, contentType: .json, defaultFilename: "Atom backup") { if case .success = $0 { model.say("Backup saved") } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .plainText, .data]) { r in
                guard case .success(let url) = r else { return }
                let ok = url.startAccessingSecurityScopedResource(); defer { if ok { url.stopAccessingSecurityScopedResource() } }
                if let d = try? Data(contentsOf: url) { pending = String(decoding: d, as: UTF8.self) } else { model.say("That file could not be opened") }
            }
            .alert(L("Replace the progress on this device?"), isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
                Button(L("Replace"), role: .destructive) { let t = pending ?? ""; pending = nil; if model.restore(t) { model.say("Backup loaded") } else { model.say("That is not an Atom backup") } }
                Button(L("Cancel"), role: .cancel) { pending = nil }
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
        Section(L("Reading")) {
            Stepper(L("Daily goal: \(p.goal.formatted()) words"), value: Binding(get: { p.goal }, set: { save("goal", $0) }), in: 1000...20000, step: 500)
            Toggle(L("Streak counts weekdays only"), isOn: flag("weekdays", p.weekdays)); Toggle(L("Start slow, then speed up"), isOn: flag("ramp", p.ramp)); Toggle(L("Speed tips"), isOn: flag("coach", p.coach)); Toggle(L("One question after a chapter"), isOn: flag("recap", p.recap)); Toggle(L("Wikipedia and web articles"), isOn: flag("web", p.web))
            Picker(L("Rest your eyes"), selection: Binding(get: { p.eyes }, set: { save("eyes", $0) })) { Tx("Off").tag(0); Tx("Every 10 min").tag(10); Tx("Every 20 min").tag(20); Tx("Every 30 min").tag(30) }
            Button { if p.free { Engine.read.raw("free", [false]); load() } else { word = ""; asking = true } } label: { HStack { Tx("Speed limit").foregroundStyle(palette.ink); Spacer(); Tx(p.free ? "Unlocked" : "\(p.cap) wpm").foregroundStyle(palette.muted); Image(systemName: p.free ? "lock.open.fill" : "lock.fill").font(.footnote).foregroundStyle(palette.muted) } }
        }
        .onAppear(perform: load)
        .alert(L("Teacher password"), isPresented: $asking) {
            SecureField(L("Password"), text: $word); Button(L("Unlock")) { if Teacher.check(word) { Engine.read.raw("free", [true]); load(); model.say("Speeds up to 600 are open") } else { model.say("That password isn’t right") } }; Button(L("Cancel"), role: .cancel) {}
        } message: { Tx(p.next.isEmpty ? "This opens every speed." : p.next + ". A teacher can open every speed now.") }
    }
}

struct AboutView: View {
    @Environment(\.palette) private var palette
    var body: some View {
        List {
            Group {
                Section(L("Privacy")) { Tx("Atom has no accounts, no ads and no tracking. Your name, answers, books and rewards stay on this device."); Tx("Two things use the internet: Find free books, and Topics and articles. They send only the words you search for and the book or page you pick."); Tx("A backup is a file you save yourself. You choose where it goes.") }
                Section(L("About")) { Tx("Made by Mr. Lovrien, an 8th grade math teacher."); Tx("Topics come from Wikipedia, shared under CC BY-SA 4.0."); LabeledContent(L("Version"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") }
            }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
        }.pageList().navigationTitle(L("Privacy and about")).navigationBarTitleDisplayMode(.inline)
    }
}
