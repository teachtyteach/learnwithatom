import JavaScriptCore
import SwiftUI

enum ArticleError: LocalizedError {
    case offline, missing, blank, link
    var errorDescription: String? {
        switch self {
        case .offline: "Couldn’t reach that page. Check your internet, or try at home. School Wi-Fi may block it."
        case .missing: "That page isn’t there. Check the link."
        case .blank: "There’s no article on that page, or it needs a sign-in. You can copy the words and use Paste text."
        case .link: "That doesn’t look like a web link."
        }
    }
}

/// Gets the words of a web article or a Wikipedia page. The page is never shown, and nothing on it can run.
enum WebArticle {
    struct Topic: Decodable, Identifiable { var id: Int; var key: String; var title: String; var description: String? }

    /// A web link typed or pasted by the student, or nil when it is a topic to look up.
    static func link(_ text: String) -> URL? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var found = ""
        if let r = t.range(of: #"https?://\S+"#, options: [.regularExpression, .caseInsensitive]) { found = String(t[r]) }
        else if t.range(of: #"^[\w-]+(\.[\w-]+)+([/?]\S*)?$"#, options: .regularExpression) != nil, t.contains(where: \.isLetter) { found = "https://" + t }
        if found.lowercased().hasPrefix("http://") { found = "https://" + found.dropFirst(7) }
        guard !found.isEmpty, let u = URL(string: found), let h = u.host, h.contains(".") else { return nil }
        return u
    }

    /// Wikipedia pages about a topic. "Easier" uses the Simple English one.
    static func topics(_ words: String, easy: Bool) async throws -> [Topic] {
        struct Page: Decodable { var pages: [Topic] }
        var ok = CharacterSet.urlQueryAllowed; ok.remove(charactersIn: "&+=?#")
        guard let q = words.addingPercentEncoding(withAllowedCharacters: ok), let u = URL(string: "https://\(easy ? "simple" : "en").wikipedia.org/w/rest.php/v1/search/page?limit=20&q=\(q)") else { throw ArticleError.link }
        let d = try await load(u).0
        guard let p = try? JSONDecoder().decode(Page.self, from: d) else { throw ArticleError.offline }
        let skip = #"disambiguation|topics referred to|list of|porn|\bsex|erotic|nude|rape|suicid|genital|penis|vagina|incest"#
        return Array(p.pages.filter { ($0.title + " " + ($0.description ?? "")).range(of: skip, options: [.regularExpression, .caseInsensitive]) == nil }.prefix(10))
    }
    static func page(_ t: Topic, easy: Bool) -> URL? {
        var ok = CharacterSet.urlPathAllowed; ok.remove("/")
        return URL(string: "https://\(easy ? "simple" : "en").wikipedia.org/wiki/\(t.key.addingPercentEncoding(withAllowedCharacters: ok) ?? "")")
    }

    static func get(_ url: URL) async throws -> NewBook {
        let host = (url.host ?? "").replacingOccurrences(of: ".m.wikipedia.org", with: ".wikipedia.org")
        if host.hasSuffix(".wikipedia.org"), url.path.hasPrefix("/wiki/") {
            var ok = CharacterSet.urlPathAllowed; ok.remove("/")
            let name = String(url.path.dropFirst(6)).addingPercentEncoding(withAllowedCharacters: ok) ?? ""
            if let u = URL(string: "https://\(host)/w/rest.php/v1/page/\(name)/html"), let got = try? await load(u), var b = try? await read(got.0, got.1, url) {
                if b.title.contains("_") { b.title = b.title.replacingOccurrences(of: "_", with: " ") }
                b.author = host.hasPrefix("simple") ? "Simple Wikipedia" : "Wikipedia"; return b
            }
        }
        let (d, a) = try await load(url)
        var b = try await read(d, a, url); if host.hasSuffix("wikipedia.org") { b.author = "Wikipedia" }
        return b
    }

    private static func load(_ url: URL) async throws -> (Data, HTTPURLResponse) {
        var r = URLRequest(url: url, timeoutInterval: 20)
        r.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1 AtomReader/2.2", forHTTPHeaderField: "User-Agent")
        r.setValue("text/html,application/xhtml+xml,application/json,application/pdf;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept"); r.httpShouldHandleCookies = false
        let got: (Data, URLResponse)
        do { got = try await URLSession.shared.data(for: r) } catch { throw ArticleError.offline }
        guard let a = got.1 as? HTTPURLResponse else { throw ArticleError.offline }
        if a.statusCode == 404 || a.statusCode == 410 { throw ArticleError.missing }
        guard (200..<300).contains(a.statusCode) else { throw ArticleError.blank }
        return (got.0, a)
    }

    private static func read(_ d: Data, _ a: HTTPURLResponse, _ url: URL) async throws -> NewBook {
        let kind = (a.mimeType ?? "").lowercased(), charset = a.textEncodingName, name = url.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "_", with: " ")
        return try await Task.detached(priority: .userInitiated) { () throws -> NewBook in
            if kind.contains("pdf") || d.prefix(5) == Data("%PDF-".utf8) {
                let f = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf"); try d.write(to: f); defer { try? FileManager.default.removeItem(at: f) }
                return try Importer.pdf(f, name)
            }
            if kind.contains("epub") { return try Importer.epub(d, name) }
            let page = Self.text(d, charset)
            if kind == "text/plain" { return NewBook(title: name, author: url.host ?? "", chapters: [.init(title: "", text: page)]) }
            return try Self.article(page, url)
        }.value
    }
    private static func text(_ d: Data, _ charset: String?) -> String {
        var name = charset ?? ""
        if name.isEmpty { let head = String(decoding: d.prefix(3000), as: UTF8.self); if let r = head.range(of: #"charset\s*=\s*["']?[\w-]+"#, options: [.regularExpression, .caseInsensitive]) { name = String(head[r].split(whereSeparator: { "=\"' ".contains($0) }).last ?? "") } }
        if !name.isEmpty, name.lowercased() != "utf-8" {
            let e = CFStringConvertIANACharSetNameToEncoding(name as CFString)
            if e != kCFStringEncodingInvalidId, let s = String(data: d, encoding: String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(e))) { return s }
        }
        return String(data: d, encoding: .utf8) ?? String(data: d, encoding: .windowsCP1252) ?? String(decoding: d, as: UTF8.self)
    }
    private static func article(_ html: String, _ url: URL) throws -> NewBook {
        struct Found: Decodable { var title: String; var by: String; var words: Int; var chapters: [LibraryBook.Chapter] }
        guard let f = Bundle.main.url(forResource: "article", withExtension: "js"), let code = try? String(contentsOf: f, encoding: .utf8), let js = JSContext() else { throw ArticleError.blank }
        js.evaluateScript(code)
        let out = js.objectForKeyedSubscript("readArticle")?.call(withArguments: [html, url.absoluteString])?.toString() ?? ""
        guard let a = try? JSONDecoder().decode(Found.self, from: Data(out.utf8)), a.words >= 60 else { throw ArticleError.blank }
        return NewBook(title: a.title, author: a.by, chapters: a.chapters)
    }
}

/// Type a topic for Wikipedia, or paste a link to any article.
struct ArticleSheet: View {
    var done: (NewBook) -> Void
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @AppStorage("easyWiki") private var easy = true
    @State private var text = ""
    @State private var list: [WebArticle.Topic] = []
    @State private var note = ""
    @State private var busy = false
    @State private var getting: Int?
    @FocusState private var typing: Bool
    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    HStack { Image(systemName: "magnifyingglass").foregroundStyle(palette.muted); TextField("A topic or a web link", text: $text).focused($typing).submitLabel(.go).autocorrectionDisabled().textInputAutocapitalization(.never).onSubmit(go); if !text.isEmpty { Button { text = ""; list = []; note = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(palette.muted) }.accessibilityLabel("Clear") } }
                        .padding(.horizontal, 14).frame(height: 48).background(palette.surface, in: Capsule())
                    if text.isEmpty { PasteButton(payloadType: String.self) { s in Task { @MainActor in text = s.first ?? ""; if WebArticle.link(text) != nil { go() } } }.labelStyle(.iconOnly).buttonBorderShape(.capsule) } else { Button("Go", action: go).font(.body.weight(.semibold)).disabled(trimmed.isEmpty || busy) }
                }.padding(.horizontal, 16)
                Picker("Reading level", selection: $easy) { Text("Easier words").tag(true); Text("Regular").tag(false) }.pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                if list.isEmpty { blank } else { results }
            }
            .padding(.top, 8).frame(maxWidth: 700).frame(maxWidth: .infinity, maxHeight: .infinity).background(palette.bg.ignoresSafeArea())
            .navigationTitle("Topics and articles").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onChange(of: easy) { if !list.isEmpty { go() } }
            #if DEBUG
            .task { if Demo.open.hasPrefix("web:") { text = String(Demo.open.dropFirst(4)); Demo.open = ""; go() } }
            #endif
        }
    }
    private var blank: some View {
        VStack(spacing: 14) {
            Spacer()
            if busy { ProgressView(WebArticle.link(text) == nil ? "Looking…" : "Getting the article…")
            } else if !note.isEmpty { Text(note).multilineTextAlignment(.center).foregroundStyle(palette.muted).padding(.horizontal, 20)
            } else {
                Text("Read about anything").font(.system(.title2, design: .serif, weight: .bold))
                Text("Type a topic to read about it on Wikipedia. Or paste a link to an article.").multilineTextAlignment(.center).foregroundStyle(palette.muted).padding(.horizontal, 20)
                HStack(spacing: 8) { ForEach(["Black holes", "Sharks", "Pizza"], id: \.self) { t in Button(t) { text = t; go() }.font(.subheadline.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 9).background(palette.surface, in: Capsule()).buttonStyle(Press()) } }
            }
            Spacer(); Spacer()
        }
    }
    private var results: some View {
        List(list) { t in
            Button { open(t) } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) { Text(t.title).font(.system(.headline, design: .serif)).lineLimit(2); if let d = t.description, !d.isEmpty { Text(d).font(.subheadline).foregroundStyle(palette.muted).lineLimit(2) } }
                    Spacer(minLength: 0); if getting == t.id { ProgressView() } else { Text("Read").font(.subheadline.weight(.bold)).foregroundStyle(palette.accent) }
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(getting != nil).listRowBackground(palette.surface)
        }.scrollContentBackground(.hidden).contentMargins(.horizontal, 16, for: .scrollContent).contentMargins(.top, 2, for: .scrollContent)
    }
    private func go() {
        guard !trimmed.isEmpty, !busy else { return }
        typing = false; list = []; note = ""; busy = true
        let t = trimmed, simple = easy
        Task {
            do {
                if let u = WebArticle.link(t) { let b = try await WebArticle.get(u); dismiss(); done(b) } else { list = try await WebArticle.topics(t, easy: simple); if list.isEmpty { note = simple ? "Nothing with easier words. Try Regular, or another word." : "Nothing found. Try another word." } }
            } catch { note = error.localizedDescription }
            busy = false
        }
    }
    private func open(_ t: WebArticle.Topic) {
        guard let u = WebArticle.page(t, easy: easy) else { return }
        getting = t.id
        Task { do { let b = try await WebArticle.get(u); dismiss(); done(b) } catch { list = []; note = error.localizedDescription }; getting = nil }
    }
}
