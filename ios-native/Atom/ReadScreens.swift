import SwiftUI
import UniformTypeIdentifiers

/// Math or Reading. The same switch sits at the top of both home screens.
struct SubjectSwitch: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var model: AppModel
    var body: some View {
        Picker("Subject", selection: Binding(get: { model.subject }, set: { s in withAnimation(.easeOut(duration: 0.2)) { model.show(s) } })) { Text("Math").tag("math"); Text("Reading").tag("read") }
            .pickerStyle(.segmented).frame(maxWidth: 420).environment(\.colorScheme, palette.dark ? .dark : .light).id(palette.dark)
    }
}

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
    static func made(_ title: String, _ by: String, _ k: Int, _ w: CGFloat) -> some View {
        ZStack {
            Rectangle().fill(Color(hex: colors[abs(k) % colors.count]).gradient)
            RoundedRectangle(cornerRadius: w * 0.03).strokeBorder(.white.opacity(0.5), lineWidth: max(1, w * 0.012)).padding(w * 0.06)
            VStack { Text(title).font(.system(size: w * 0.125, weight: .bold, design: .serif)).multilineTextAlignment(.center).minimumScaleFactor(0.5).lineLimit(5); Spacer(minLength: 0); Text(by.components(separatedBy: " ").last ?? "").font(.system(size: w * 0.085, design: .serif)).opacity(0.85).lineLimit(1) }.foregroundStyle(.white).padding(.horizontal, w * 0.11).padding(.vertical, w * 0.17)
        }
    }
}

// MARK: - Home

struct ReadHomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var season = false
    @State private var library = false
    @State private var fun = false

    var body: some View {
        GeometryReader { g in
            if let h = model.reading {
                let wide = g.size.width > 700
                ViewThatFits(in: .vertical) {
                    page(h, wide, false).frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
                    page(h, wide, true).frame(maxHeight: .infinity, alignment: .top)
                    ScrollView { page(h, wide, true) }.scrollIndicators(.hidden)
                }.frame(maxWidth: wide ? 1040 : 640).frame(maxWidth: .infinity)
            }
        }
        .navigationDestination(isPresented: $season) { SeasonView() }
        .navigationDestination(isPresented: $library) { ClassLibraryView() }
        .navigationDestination(isPresented: $fun) { BreakView() }
        #if DEBUG
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("demo-fun"))) { _ in fun = true }
        #endif
    }

    @ViewBuilder private func page(_ h: ReadHome, _ wide: Bool, _ snug: Bool) -> some View {
        VStack(spacing: snug ? 8 : 12) {
            if wide { HStack(alignment: .top, spacing: 14) { VStack(spacing: 12) { hero(h, snug); book(h, snug); goal(h, snug) }; VStack(spacing: 12) { recent(h, snug); missions(h, snug); extras(h) } }
            } else { hero(h, snug); book(h, snug); goal(h, snug); if !snug { recent(h, snug) }; missions(h, snug); extras(h) }
        }.padding(.horizontal, 16).padding(.bottom, snug ? 4 : 8)
    }

    private func hero(_ h: ReadHome, _ snug: Bool) -> some View {
        Card(padding: snug ? 10 : 14) {
            VStack(spacing: snug ? 4 : 10) {
                HStack(spacing: 12) {
                    if model.prefs.simple { ArtImage(name: h.img).frame(width: 60, height: 60) } else { AtomView(look: model.look, float: true).frame(width: snug ? 60 : 84, height: snug ? 64 : 90) }
                    VStack(alignment: .leading, spacing: 2) {
                        hello(h).font(.system(.title2, design: .serif, weight: .bold)).lineLimit(snug ? 1 : 2).minimumScaleFactor(0.7)
                        HStack(spacing: 5) { if !h.stamp.isEmpty { ArtImage(name: h.stamp).frame(width: 18, height: 18) }; Text(h.title.isEmpty ? "\(Int(h.words).formatted()) words read" : h.title).font(.subheadline).foregroundStyle(palette.muted).lineLimit(1) }
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 0) { Image(systemName: "flame.fill").font(.title3).foregroundStyle(h.streak > 0 ? palette.flame : palette.muted.opacity(0.5)); Text("\(h.streak)").font(.headline.monospacedDigit()) }.accessibilityElement(children: .ignore).accessibilityLabel("\(h.streak) day streak")
                }
                HStack(spacing: 10) {
                    ArtImage(name: h.img).frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack { Text(h.rank).font(.subheadline.weight(.bold)); Spacer(); Text(h.nextRank.isEmpty ? "Top rank" : "\(Int(h.hi - h.words).formatted()) words to \(h.nextRank)").font(.footnote.monospacedDigit()).foregroundStyle(palette.muted).lineLimit(1).minimumScaleFactor(0.75) }
                        Bar(value: h.hi > h.lo ? (h.words - h.lo) / (h.hi - h.lo) : 1, color: palette.accent)
                    }
                }
            }
        }
    }
    private func hello(_ h: ReadHome) -> Text {
        if h.name.isEmpty { return Text(h.hello) }
        let c = (model.look.name ?? []).map { Color(hex: $0) }
        return Text(h.hello + ", ") + (c.count > 1 ? Text(h.name).foregroundStyle(LinearGradient(colors: c, startPoint: .leading, endPoint: .trailing)) : Text(h.name))
    }

    @ViewBuilder private func book(_ h: ReadHome, _ snug: Bool) -> some View {
        if let b = h.book {
            Button { model.open(b.id) } label: {
                HStack(spacing: 14) {
                    BookCover(b: b).frame(width: snug ? 40 : 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(b.state == "done" ? "Read it again" : b.pos == 0 ? "Start reading" : "Continue reading").font(.footnote.weight(.semibold)).opacity(0.85)
                        Text(b.title).font(.system(.headline, design: .serif)).lineLimit(2).multilineTextAlignment(.leading).minimumScaleFactor(0.85)
                        Text(b.left).font(.footnote).opacity(0.85).lineLimit(1)
                    }
                    Spacer(minLength: 0); Image(systemName: "play.fill").font(.system(size: 15, weight: .bold)).frame(width: 36, height: 36).background(palette.onAccent.opacity(0.18), in: Circle())
                }
                .padding(.horizontal, 14).padding(.vertical, snug ? 8 : 11).frame(maxWidth: .infinity).background(palette.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous)).foregroundStyle(palette.onAccent).contentShape(Rectangle())
            }.buttonStyle(Press())
        } else {
            Button { library = true } label: {
                HStack(spacing: 14) {
                    Image(systemName: "books.vertical.fill").font(.title3).frame(width: 40, height: 40).background(palette.onAccent.opacity(0.18), in: Circle())
                    VStack(alignment: .leading, spacing: 1) { Text("Pick your first book").font(.system(.title3, design: .serif, weight: .bold)); Text("18 stories and classics, ready to read").font(.subheadline).opacity(0.85).lineLimit(1).minimumScaleFactor(0.8) }
                    Spacer(minLength: 0); Image(systemName: "chevron.right").font(.footnote.weight(.bold)).opacity(0.7)
                }.padding(.horizontal, 18).padding(.vertical, snug ? 10 : 14).frame(maxWidth: .infinity).background(palette.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous)).foregroundStyle(palette.onAccent).contentShape(Rectangle())
            }.buttonStyle(Press())
        }
    }

    private func goal(_ h: ReadHome, _ snug: Bool) -> some View {
        Card(padding: snug ? 10 : 14) {
            VStack(spacing: 7) {
                HStack { Text("Today’s goal").font(.subheadline.weight(.bold)); Spacer(); Text(h.day >= h.goal ? "Done! \(h.day.formatted()) words" : "\(h.day.formatted()) of \(h.goal.formatted()) words").font(.footnote.monospacedDigit()).foregroundStyle(h.day >= h.goal ? palette.good : palette.muted) }
                Bar(value: Double(h.day) / Double(max(1, h.goal)), color: h.day >= h.goal ? palette.good : palette.flame, height: 8)
            }
        }
    }

    @ViewBuilder private func recent(_ h: ReadHome, _ snug: Bool) -> some View {
        if !h.recent.isEmpty {
            HStack(alignment: .top, spacing: 12) {
                ForEach(h.recent) { b in Button { model.open(b.id) } label: { VStack(spacing: 4) { BookCover(b: b); Text(b.title).font(.caption2.weight(.semibold)).lineLimit(1) } }.buttonStyle(Press()).frame(maxWidth: 72).accessibilityLabel("\(b.title), \(b.left)") }
                Spacer(minLength: 0)
            }.padding(.horizontal, 4)
        }
    }

    private func missions(_ h: ReadHome, _ snug: Bool) -> some View {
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
            Text(t).font(.subheadline).lineLimit(1).minimumScaleFactor(0.8); Spacer(minLength: 4); Text("\(have.formatted())/\(of.formatted())").font(.footnote.monospacedDigit()).foregroundStyle(palette.muted)
        }.accessibilityElement(children: .combine)
    }

    private func extras(_ h: ReadHome) -> some View {
        VStack(spacing: 10) {
            if let e = h.event { Card(padding: 12) { VStack(spacing: 6) { HStack { Glyph(icon: "sparkles", size: 24, color: Color(hex: e.color)); Text(e.name).font(.subheadline.weight(.semibold)); Spacer(); Text(e.left <= 0 ? "Last day" : "\(e.left) days left").font(.footnote).foregroundStyle(palette.muted) }; Bar(value: Double(e.have) / Double(max(1, e.of)), color: Color(hex: e.color), height: 5) } } }
            HStack(spacing: 10) {
                Button { season = true } label: {
                    Card(padding: 12) {
                        HStack(spacing: 10) {
                            Text("\(h.season.level)").font(.system(.headline, design: .rounded, weight: .heavy)).foregroundStyle(.white).frame(width: 36, height: 36).background(Color(hex: h.season.color), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            VStack(alignment: .leading, spacing: 5) { Text(h.season.name).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75); Bar(value: h.season.level >= 100 ? 1 : h.season.xp / max(1, h.season.need), color: Color(hex: h.season.color), height: 5) }
                        }
                    }
                }.buttonStyle(Press()).accessibilityLabel("Season: \(h.season.name), level \(h.season.level)")
                Button { fun = true } label: {
                    Card(padding: 12) {
                        HStack(spacing: 10) {
                            Glyph(icon: "gamecontroller.fill", size: 36)
                            VStack(alignment: .leading, spacing: 0) { Text("Break room").font(.subheadline.weight(.semibold)); Text("Games and calm").font(.caption).foregroundStyle(palette.muted) }.lineLimit(1).minimumScaleFactor(0.75)
                            Spacer(minLength: 0)
                        }
                    }
                }.buttonStyle(Press()).accessibilityLabel("Break room")
            }
        }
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
                            if books.count > 3 { Picker("Show", selection: $show) { Text("All").tag("all"); Text("Reading").tag("reading"); Text("New").tag("new"); Text("Finished").tag("done") }.pickerStyle(.segmented) }
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 98, maximum: 150), spacing: 16)], alignment: .leading, spacing: 18) { ForEach(list) { b in tile(b) } }
                            if list.isEmpty { Text(find.isEmpty ? "Nothing here yet." : "No matches.").foregroundStyle(palette.muted).padding(.top, 30) }
                        }.padding(16).frame(maxWidth: 1000).frame(maxWidth: .infinity)
                    }.scrollBounceBehavior(.basedOnSize)
                }
                if busy { ProgressView("Opening your book…").padding(24).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)) }
            }
            .navigationTitle("My books").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .primaryAction) { Menu { adds } label: { Image(systemName: "plus") }.accessibilityLabel("Add a book") } }
            .modifier(SearchIfNeeded(on: books.count > 11, text: $find))
            .navigationDestination(item: $page) { p in if p == "free" { FreeBooksView() } else { ClassLibraryView() } }
            .sheet(isPresented: $pasting) { PasteSheet { b in add { b } }.themed(palette).environmentObject(model) }
            .sheet(isPresented: $looking) { ArticleSheet { b in add { b } }.themed(palette).environmentObject(model) }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.epub, .pdf, .plainText, .html, UTType(filenameExtension: "md") ?? .plainText]) { r in if case .success(let u) = r { add { try Importer.open(u) } } }
            .alert("That didn’t work", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) { Button("OK") {} } message: { Text(problem ?? "") }
            .alert("Remove this book?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) { Button("Remove", role: .destructive) { if let b = removing { Shelf.remove(b.id); load() } }; Button("Cancel", role: .cancel) {} } message: { Text("Your place, bookmarks and recaps for it go away too. Your words still count.") }
            .alert("Rename", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) { TextField("Title", text: $newName); Button("Save") { if let b = renaming { Engine.read.raw("rename", [b.id, newName]); load() } }; Button("Cancel", role: .cancel) {} }
            .onAppear(perform: load).onChange(of: model.reader == nil) { _, closed in if closed { load() } }
            #if DEBUG
            .onAppear { if ["classlib", "free"].contains(Demo.open) { page = Demo.open; Demo.open = "" }; if Demo.open.hasPrefix("web:") { looking = true } }
            #endif
        }
    }
    @ViewBuilder private var adds: some View {
        Button { page = "class" } label: { Label("Stories and classics", systemImage: "books.vertical") }
        Button { page = "free" } label: { Label("Find free books", systemImage: "magnifyingglass") }
        if web { Button { looking = true } label: { Label("Topics and articles", systemImage: "globe") } }
        Button { picking = true } label: { Label("Open a file (EPUB, PDF, text)", systemImage: "folder") }
        Button { pasting = true } label: { Label("Paste text", systemImage: "doc.on.clipboard") }
    }
    /// Nothing on the shelf yet: a few clear ways to start, all in one place.
    private var empty: some View {
        GeometryReader { g in
            let tall = g.size.height > 520
            ScrollView {
                VStack(spacing: tall ? 18 : 10) {
                    VStack(spacing: tall ? 10 : 4) {
                        AtomView(look: model.look, float: true).frame(width: tall ? 130 : 78, height: tall ? 140 : 84)
                        Text("What do you want to read?").font(.system(.title2, design: .serif, weight: .bold)).multilineTextAlignment(.center)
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
                }.padding(.horizontal, 16).padding(.vertical, 8).frame(maxWidth: 520).frame(maxWidth: .infinity, minHeight: g.size.height)
            }.scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
        }
    }
    private var line: some View { Divider().padding(.leading, 65) }
    private func way(_ i: String, _ t: String, _ s: String, _ go: @escaping () -> Void) -> some View { Button(action: go) { OptionRow(icon: i, title: t, text: s) }.buttonStyle(Press()) }
    private func tile(_ b: BookInfo) -> some View {
        Button { model.open(b.id) } label: {
            VStack(alignment: .leading, spacing: 5) {
                BookCover(b: b).overlay(alignment: .topTrailing) { if b.state == "done" { Image(systemName: "checkmark.circle.fill").font(.title3).symbolRenderingMode(.palette).foregroundStyle(.white, palette.good).padding(5) } }
                Text(b.title).font(.footnote.weight(.semibold)).lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                Bar(value: Double(b.pct) / 100, color: palette.accent, height: 4)
            }.contentShape(Rectangle())
        }.buttonStyle(Press()).accessibilityLabel("\(b.title). \(b.left)")
        .contextMenu { Button { newName = b.title; renaming = b } label: { Label("Rename", systemImage: "pencil") }; Button(role: .destructive) { removing = b } label: { Label("Remove", systemImage: "trash") } }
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
                TextField("Title (optional)", text: $title).padding(14).background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                TextEditor(text: $text).focused($typing).scrollContentBackground(.hidden).padding(10).background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous)).accessibilityLabel("Text to read")
                HStack { PasteButton(payloadType: String.self) { s in Task { @MainActor in text = s.joined(separator: "\n\n") } }; Spacer(); Text("\(count.formatted()) words").font(.footnote.monospacedDigit()).foregroundStyle(palette.muted) }
            }.padding(18).background(palette.bg.ignoresSafeArea()).navigationTitle("Paste text").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Read") { let first = text.split(whereSeparator: \.isWhitespace).prefix(5).joined(separator: " "); dismiss(); done(NewBook(title: title.trimmingCharacters(in: .whitespaces).isEmpty ? first : title, chapters: [.init(title: "", text: text)])) }.disabled(count == 0) }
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
        .listSectionSpacing(12).scrollContentBackground(.hidden).background { ThemeBackground() }.contentMargins(.top, 4, for: .scrollContent).navigationTitle("Stories and classics").navigationBarTitleDisplayMode(.inline)
        .overlay { if list.isEmpty { ProgressView() } }
        .task { let ids = Set((Engine.read.get([BookInfo].self, "books") ?? []).map(\.id)); have = (Engine.read.get([String: String].self, "have") ?? [:]).filter { ids.contains($0.value) }; list = await Shelf.classLibrary() }
    }
    private func section(_ t: String, _ l: [LibraryBook]) -> some View {
        Section(l.isEmpty ? "" : t) {
            ForEach(l) { b in
                Button { read(b) } label: {
                    HStack(spacing: 13) {
                        BookCover.made(b.title, b.author, k(b), 46).frame(width: 46, height: 69).clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(b.title).font(.system(.headline, design: .serif)).lineLimit(2); Text(b.blurb).font(.subheadline).foregroundStyle(palette.muted).lineLimit(2)
                            Text("\(b.author) · \(BookInfo.time(max(1, b.words / max(50, wpm))))" + (b.grade.map { " · Grade \($0)" } ?? "")).font(.caption).foregroundStyle(palette.muted)
                        }
                        Spacer(minLength: 0); Text(have[b.id] == nil ? "Read" : "Open").font(.subheadline.weight(.bold)).foregroundStyle(palette.accent)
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
                HStack { Image(systemName: "magnifyingglass").foregroundStyle(palette.muted); TextField("Treasure Island, Poe, Verne…", text: $words).focused($typing).submitLabel(.search).autocorrectionDisabled().onSubmit(search) }.padding(.horizontal, 14).frame(height: 48).background(palette.surface, in: Capsule())
                Button("Find", action: search).font(.body.weight(.semibold)).disabled(words.trimmingCharacters(in: .whitespaces).isEmpty || busy)
            }.padding(.horizontal, 16).padding(.top, 6)
            if hits.isEmpty { Spacer(); if busy { ProgressView() } else { Text(note).multilineTextAlignment(.center).foregroundStyle(palette.muted).padding(.horizontal, 36) }; Spacer(); Spacer()
            } else {
                List(hits) { h in
                    Button { get(h) } label: {
                        HStack(spacing: 13) {
                            BookCover.made(h.name, h.by, h.id, 40).frame(width: 40, height: 60).clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) { Text(h.name).font(.system(.headline, design: .serif)).lineLimit(2); Text(h.by).font(.subheadline).foregroundStyle(palette.muted).lineLimit(1) }
                            Spacer(minLength: 0); if getting == h.id { ProgressView() } else { Text("Read").font(.subheadline.weight(.bold)).foregroundStyle(palette.accent) }
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain).disabled(getting != nil).listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1))
                }.scrollContentBackground(.hidden)
            }
        }
        .background { ThemeBackground() }.navigationTitle("Find free books").navigationBarTitleDisplayMode(.inline)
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
            ForEach(list) { b in Section(b.title) { ForEach(b.notes) { n in VStack(alignment: .leading, spacing: 3) { Text((n.chapter.isEmpty ? "" : n.chapter + " · ") + n.day).font(.caption).foregroundStyle(palette.muted); Text(n.ask).font(.subheadline.weight(.semibold)); Text(n.text) } } }.listRowBackground(palette.surface.opacity(palette.picture ? 0.94 : 1)) }
        }
        .overlay { if list.isEmpty { Text("Finish a chapter and Atom asks one quick question. Your answers land here.").multilineTextAlignment(.center).foregroundStyle(palette.muted).padding(40) } }
        .scrollContentBackground(.hidden).background { ThemeBackground() }.navigationTitle("Reading journal").navigationBarTitleDisplayMode(.inline)
        .toolbar { if !list.isEmpty { ShareLink(item: plain).accessibilityLabel("Share journal") } }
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
                    Text(p.tier).font(.subheadline.weight(.bold)).foregroundStyle(Color(hex: p.color)); Text(p.name).font(.system(.title2, design: .serif, weight: .bold))
                    Text(p.dupe ? "You have this one, so it turned into season points." : "New gear for Atom!").foregroundStyle(palette.muted).multilineTextAlignment(.center)
                    HStack(spacing: 10) { if !p.dupe { Button("Wear it") { model.equip(p.cat, p.id); dismiss() }.buttonStyle(PrimaryButton()) }; Button("Done") { dismiss() }.buttonStyle(QuietButton()) }
                } else {
                    Image(systemName: "shippingbox.fill").font(.system(size: 96)).foregroundStyle(palette.accent.gradient).rotationEffect(.degrees(shake % 2 == 0 ? -5 : 5)).animation(.easeInOut(duration: 0.09), value: shake)
                    Text("Mystery box").font(.system(.title2, design: .serif, weight: .bold)); Text("Finish all 3 missions 5 days in a row to earn one.").foregroundStyle(palette.muted).multilineTextAlignment(.center)
                    Button("Open it", action: open).buttonStyle(PrimaryButton()).disabled(shake > 0)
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
        NavigationStack {
            ZStack {
                ThemeBackground()
                if let s { ViewThatFits(in: .vertical) { page(s).frame(maxHeight: .infinity, alignment: .top); ScrollView { page(s) }.scrollIndicators(.hidden) }.frame(maxWidth: 1000) }
            }
            .navigationTitle("Stats").navigationBarTitleDisplayMode(.inline)
            .toolbar { NavigationLink { JournalView() } label: { Image(systemName: "book.closed") }.accessibilityLabel("Reading journal") }
            .onAppear(perform: load).onChange(of: model.reading?.words) { _, _ in load() }
        }
    }
    private func load() { s = Engine.read.get(Info.self, "stats") }
    @ViewBuilder private func page(_ s: Info) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 14) { VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "words") }.frame(minWidth: 360); MonthCard(days: s.days, full: s.goal, unit: "words").frame(minWidth: 340) }
            VStack(spacing: 12) { numbers(s); WeekCard(week: s.week, unit: "words"); MonthCard(days: s.days, full: s.goal, unit: "words") }
        }.padding(.horizontal, 16).padding(.bottom, 10)
    }
    private func numbers(_ s: Info) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            num(s.words.formatted(), "words"); num(s.minutes < 100 ? "\(s.minutes) min" : "\(s.minutes / 60) h", "reading"); num("\(s.books)", s.books == 1 ? "book done" : "books done")
            num("\(s.streak)", "day streak"); num("\(s.wpm)", "words a minute"); num(s.best.formatted(), "best day")
        }
    }
    private func num(_ v: String, _ t: String) -> some View {
        VStack(spacing: 1) { Text(v).font(.system(.title2, design: .rounded, weight: .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5); Text(t).font(.caption).foregroundStyle(palette.muted).lineLimit(1).minimumScaleFactor(0.8) }
            .padding(.vertical, 11).padding(.horizontal, 6).frame(maxWidth: .infinity).background(palette.surface.opacity(palette.picture ? 0.94 : 1), in: RoundedRectangle(cornerRadius: 18, style: .continuous)).accessibilityElement(children: .combine)
    }
}
