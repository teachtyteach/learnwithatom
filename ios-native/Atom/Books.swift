import Compression
import CoreText
import PDFKit
import SwiftUI

// MARK: - What Reading sends back

struct BookInfo: Decodable, Identifiable, Hashable {
    var id: String; var title: String; var author: String; var pct: Int; var pos: Int; var total: Int; var mins: Int; var state: String; var color: Int; var cover: Bool; var goal: String
    var left: String { state == "done" ? "Finished" : pos == 0 ? "About \(Self.time(mins))" : pct >= 100 ? "At the end" : "\(pct)% · \(Self.time(mins)) left" }
    static func time(_ m: Int) -> String { m < 60 ? "\(max(1, m)) min" : m % 60 == 0 ? "\(m / 60) h" : "\(m / 60) h \(m % 60) min" }
}
struct ReadHome: Decodable {
    struct Event: Decodable { var name: String; var color: String; var have: Int; var of: Int; var left: Int }
    var name: String; var hello: String; var rank: String; var img: String; var lo: Double; var hi: Double; var words: Double; var nextRank: String
    var title: String; var stamp: String; var streak: Int; var day: Int; var goal: Int; var book: BookInfo?; var recent: [BookInfo]; var count: Int
    var missions: [Mission]; var weekly: HomeInfo.Weekly; var season: HomeInfo.Season; var boxes: Int; var boxDays: Int; var event: Event?
    var toasts: [String]; var celeb: Celebration?
}
/// One book's text, kept in its own file on this device.
struct BookText: Codable, Identifiable {
    struct Chapter: Codable { var title: String; var start: Int; var depth: Int }
    var id: String; var title: String; var text: String; var chapters: [Chapter]; var total: Int
    var cover: String?
}
struct LibraryBook: Decodable, Identifiable {
    struct Chapter: Codable { var title: String; var text: String; var loose: Bool? }
    var id: String; var title: String; var author: String; var blurb: String; var words: Int; var grade: Int?; var shelf: String?; var chapters: [Chapter]
}

/// Reading fonts that ship with the app.
enum Fonts {
    private static var done = false
    @MainActor static func register() {
        guard !done else { return }; done = true
        for (n, e) in [("Lexend-Regular", "ttf"), ("Lexend-Bold", "ttf"), ("OpenDyslexic-Regular", "otf"), ("OpenDyslexic-Bold", "otf"), ("Archivo", "ttf")] {
            if let url = Bundle.main.url(forResource: n, withExtension: e) { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
        }
        UINavigationBar.appearance().titleTextAttributes = [.font: Archivo.ui(18, 800)]; UINavigationBar.appearance().largeTitleTextAttributes = [.font: Archivo.ui(38, 900, 113)]
        UITabBarItem.appearance().setTitleTextAttributes([.font: Archivo.ui(10.5, 700)], for: .normal)
    }
    static func ui(_ id: String, _ size: CGFloat, bold: Bool = false) -> UIFont {
        func system(_ d: UIFontDescriptor.SystemDesign) -> UIFont {
            let f = UIFont.systemFont(ofSize: size, weight: bold ? .bold : .medium)
            return f.fontDescriptor.withDesign(d).map { UIFont(descriptor: $0, size: size) } ?? f
        }
        func named(_ n: String, _ b: String) -> UIFont { UIFont(name: bold ? b : n, size: size) ?? system(.default) }
        switch id {
        case "sans": return system(.default)
        case "mono": return system(.monospaced)
        case "rounded": return system(.rounded)
        case "typewriter": return named("AmericanTypewriter", "AmericanTypewriter-Bold")
        case "book": return named("IowanOldStyle-Roman", "IowanOldStyle-Bold")
        case "slab": return named("Rockwell-Regular", "Rockwell-Bold")
        case "lexend": return named("Lexend-Regular", "Lexend-Bold")
        case "dyslexic": return named("OpenDyslexic-Regular", "OpenDyslexic-Bold")
        default: return system(.serif)
        }
    }
    static func font(_ id: String, _ size: CGFloat, bold: Bool = false) -> Font { Font(ui(id, size, bold: bold)) }
}

// MARK: - The shelf on disk

enum BookError: LocalizedError {
    case unreadable, empty, scanned, locked, offline
    var errorDescription: String? {
        switch self {
        case .unreadable: "That file could not be opened."
        case .empty: "No words were found in that file."
        case .scanned: "This PDF is pictures of pages, so there are no words to read."
        case .locked: "This book is copy-protected, so Atom can’t open it."
        case .offline: "Couldn’t reach the free books. Check your internet, or try at home. School Wi-Fi may block it."
        }
    }
}

struct NewBook { var title = ""; var author = ""; var chapters: [LibraryBook.Chapter] = []; var cover: Data?; var color = -1; var library: String? }

@MainActor enum Shelf {
    private static var folder: URL {
        let f = Store.folder.appendingPathComponent("books"); try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true); return f
    }
    static func text(_ id: String) -> BookText? { (try? Data(contentsOf: folder.appendingPathComponent(id + ".json"))).flatMap { try? JSONDecoder().decode(BookText.self, from: $0) } }
    static func save(_ b: BookText) {
        var b = b
        if let c = b.cover, let d = Data(base64Encoded: c) { try? d.write(to: folder.appendingPathComponent(b.id + ".jpg")) }
        b.cover = nil
        if let d = try? JSONEncoder().encode(b) { try? d.write(to: folder.appendingPathComponent(b.id + ".json"), options: .atomic) }
    }
    static func remove(_ id: String) { for e in [".json", ".jpg"] { try? FileManager.default.removeItem(at: folder.appendingPathComponent(id + e)) }; covers[id] = nil; Engine.read.raw("remove", [id]) }
    static func all() -> [BookText] {
        ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "json" }.compactMap { text($0.deletingPathExtension().lastPathComponent) }
    }
    static func clear() { covers = [:]; try? FileManager.default.removeItem(at: folder) }

    private static var covers: [String: UIImage] = [:]
    static func cover(_ id: String) -> UIImage? {
        if let c = covers[id] { return c }
        guard let c = UIImage(contentsOfFile: folder.appendingPathComponent(id + ".jpg").path) else { return nil }
        covers[id] = c; return c
    }

    /// Adds a book and returns its id.
    static func add(_ b: NewBook) throws -> String {
        guard let json = try? JSONEncoder().encode(b.chapters), let text = String(data: json, encoding: .utf8),
              var made = Engine.read.get(BookText.self, "add", b.title, b.author, b.color, text, b.cover != nil, b.library ?? "") else { throw BookError.empty }
        made.cover = b.cover?.base64EncodedString(); save(made)
        return made.id
    }

    private static var library: [LibraryBook]?
    static func classLibrary() async -> [LibraryBook] {
        if let library { return library }
        let list = await Task.detached(priority: .userInitiated) { () -> [LibraryBook] in
            struct File: Decodable { var books: [LibraryBook] }
            return ["storylib", "classlib"].flatMap { n -> [LibraryBook] in
                guard let u = Bundle.main.url(forResource: n, withExtension: "json"), let d = try? Data(contentsOf: u) else { return [] }
                return (try? JSONDecoder().decode(File.self, from: d))?.books ?? []
            }
        }.value
        library = list; return list
    }

    private static var dictionary = false
    static func readyDictionary() async {
        if !dictionary, let u = Bundle.main.url(forResource: "dictionary", withExtension: "json") {
            let t = await Task.detached { try? String(contentsOf: u, encoding: .utf8) }.value
            if let t { dictionary = Engine.read.raw("dict", [t]) == "ok" }
        }
    }
    static func define(_ word: String) async -> WordMeaning? {
        await readyDictionary()
        return Engine.read.get(WordMeaning.self, "define", word)
    }
    static func forgetDictionary() { dictionary = false }
}
struct WordMeaning: Decodable, Identifiable { struct Def: Decodable { var kind: String; var text: String }; var word: String; var base: String; var defs: [Def]; var toasts: [String]; var id: String { word } }

// MARK: - Opening files

enum Importer {
    static func open(_ url: URL) throws -> NewBook {
        let ok = url.startAccessingSecurityScopedResource(); defer { if ok { url.stopAccessingSecurityScopedResource() } }
        let name = url.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "_", with: " ")
        switch url.pathExtension.lowercased() {
        case "epub": return try epub((try? Data(contentsOf: url)) ?? Data(), name)
        case "pdf": return try pdf(url, name)
        default:
            guard let d = try? Data(contentsOf: url), !d.isEmpty else { throw BookError.unreadable }
            guard let t = String(data: d, encoding: .utf8) ?? String(data: d, encoding: .utf16) ?? String(data: d, encoding: .windowsCP1252) else { throw BookError.unreadable }
            guard t.contains(where: \.isLetter) else { throw BookError.empty }
            return NewBook(title: name, chapters: [.init(title: "", text: url.pathExtension.lowercased().hasPrefix("htm") ? HTMLText.plain(t) : t)])
        }
    }

    static func pdf(_ url: URL, _ name: String) throws -> NewBook {
        guard let d = PDFDocument(url: url) else { throw BookError.unreadable }
        if d.isLocked { throw BookError.locked }
        var paras: [String] = [], open = ""
        for i in 0..<d.pageCount {
            let lines = (d.page(at: i)?.string ?? "").components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty && Int($0) == nil }
            let wide = lines.map(\.count).max() ?? 0
            for l in lines {
                if open.hasSuffix("-"), let f = l.first, f.isLowercase { open.removeLast(); open += l } else { open += (open.isEmpty ? "" : " ") + l }
                // a short line that ends a sentence is the end of a paragraph
                if let e = l.last(where: { !"\"'”’)".contains($0) }), ".!?:".contains(e), l.count * 10 < wide * 8 { paras.append(open); open = "" }
            }
        }
        if !open.isEmpty { paras.append(open) }
        let text = paras.joined(separator: "\n\n")
        guard text.filter(\.isLetter).count > max(40, d.pageCount * 15) else { throw BookError.scanned }
        let title = (d.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        var b = NewBook(title: title.count > 3 && !title.lowercased().contains("microsoft") && !title.lowercased().contains("untitled") ? title : name, chapters: [.init(title: "", text: text)])
        b.author = (d.documentAttributes?[PDFDocumentAttribute.authorAttribute] as? String) ?? ""
        b.cover = d.page(at: 0)?.thumbnail(of: CGSize(width: 300, height: 450), for: .cropBox).jpegData(compressionQuality: 0.8)
        return b
    }

    /// EPUB books: a zip of web pages plus a table of contents.
    static func epub(_ data: Data, _ name: String) throws -> NewBook {
        guard let zip = Zip(data), let box = zip.text("META-INF/container.xml"), let at = XMLTree.parse(box)?.first("rootfile")?.attr["full-path"], let opf = zip.text(at).flatMap(XMLTree.parse) else { throw BookError.unreadable }
        if zip.has("META-INF/encryption.xml"), zip.has("META-INF/rights.xml") || zip.has("META-INF/sinf.xml") { throw BookError.locked }
        let dir = (at as NSString).deletingLastPathComponent
        func path(_ href: String, from: String) -> String {
            var out = from.isEmpty ? [] : from.components(separatedBy: "/")
            for p in (href.removingPercentEncoding ?? href).components(separatedBy: "/") { if p == ".." { _ = out.popLast() } else if p != "." && !p.isEmpty { out.append(p) } }
            return out.joined(separator: "/")
        }
        var items: [String: XMLTree] = [:]
        opf.all("item").forEach { if let id = $0.attr["id"] { items[id] = $0 } }

        // table of contents: the newer nav page first, then the older ncx file
        struct Spot { var title: String; var path: String; var frag: String }
        var spots: [Spot] = []
        func spot(_ t: String, _ href: String, _ base: String) {
            let p = href.components(separatedBy: "#"), t = t.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if !t.isEmpty, !p[0].isEmpty { spots.append(Spot(title: String(t.prefix(90)), path: path(p[0], from: base), frag: p.count > 1 ? p[1] : "")) }
        }
        if let nav = items.values.first(where: { ($0.attr["properties"] ?? "").components(separatedBy: " ").contains("nav") })?.attr["href"], let t = zip.text(path(nav, from: dir)), let x = XMLTree.parse(t) {
            let toc = x.all("nav").first { ($0.attr["epub:type"] ?? $0.attr["type"] ?? "") == "toc" } ?? x.first("nav")
            toc?.all("a").forEach { spot($0.words, $0.attr["href"] ?? "", (path(nav, from: dir) as NSString).deletingLastPathComponent) }
        }
        if spots.isEmpty, let ncx = (opf.first("spine")?.attr["toc"].flatMap { items[$0] } ?? items.values.first { $0.attr["media-type"] == "application/x-dtbncx+xml" })?.attr["href"], let t = zip.text(path(ncx, from: dir)), let x = XMLTree.parse(t) {
            x.all("navPoint").forEach { spot($0.kids.first { $0.name == "navLabel" }?.words ?? "", $0.kids.first { $0.name == "content" }?.attr["src"] ?? "", (path(ncx, from: dir) as NSString).deletingLastPathComponent) }
        }

        var out: [LibraryBook.Chapter] = []
        for ref in opf.all("itemref") {
            guard let it = ref.attr["idref"].flatMap({ items[$0] }), let href = it.attr["href"] else { continue }
            let p = path(href, from: dir); guard let html = zip.text(p) else { continue }
            let mine = spots.filter { $0.path == p }
            let parts = HTMLText.split(html, at: mine.map(\.frag).filter { !$0.isEmpty }), found = Set(parts.map(\.frag))
            for (k, part) in parts.enumerated() {
                let title = k == 0 ? (mine.first { $0.frag.isEmpty } ?? mine.first { !found.contains($0.frag) })?.title : mine.first { $0.frag == part.frag }?.title
                guard title != nil || part.text.contains(where: { $0.isLetter || $0.isNumber }) else { continue }
                // a part with no name in the table of contents belongs to the chapter before it
                out.append(.init(title: title ?? "", text: part.text, loose: title == nil && !spots.isEmpty))
            }
        }
        guard out.contains(where: { $0.text.count > 20 }) else { throw BookError.empty }
        var b = NewBook(title: opf.first("title")?.words ?? name, author: String((opf.first("creator")?.words ?? "").prefix(80)), chapters: out)
        if b.title.isEmpty { b.title = name }
        let mark = opf.all("meta").first { $0.attr["name"] == "cover" }?.attr["content"]
        let art = mark.flatMap { items[$0] } ?? items.values.first { ($0.attr["properties"] ?? "").contains("cover-image") } ?? items.values.first { ($0.attr["media-type"] ?? "").hasPrefix("image/") && ($0.attr["href"] ?? "").lowercased().contains("cover") }
        if let h = art?.attr["href"], let d = zip.data(path(h, from: dir)), let i = UIImage(data: d), i.size.width > 0 {
            let s = CGSize(width: 300, height: 300 * i.size.height / i.size.width)
            b.cover = UIGraphicsImageRenderer(size: s, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { _ in i.draw(in: CGRect(origin: .zero, size: s)) }.jpegData(compressionQuality: 0.82)
        }
        return b
    }
}

/// Free classics, through the same helper the website uses. Only the words typed in the search box are sent.
enum FreeBooks {
    struct Hit: Decodable, Identifiable { struct Person: Decodable { var name: String }
        var id: Int; var title: String; var authors: [Person]?; var subjects: [String]?; var bookshelves: [String]?; var copyright: Bool?; var media_type: String?; var formats: [String: String]?
        var name: String { String((title.components(separatedBy: CharacterSet(charactersIn: ";:")).first ?? title).prefix(90)) }
        var by: String { let p = (authors?.first?.name ?? "").components(separatedBy: ", "); return p.count == 2 ? p[1] + " " + p[0] : authors?.first?.name ?? "Unknown author" }
    }
    private static let home = "https://books.readwithatom.org"
    private static func load(_ path: String, _ seconds: Double) async throws -> Data {
        guard let u = URL(string: home + path) else { throw BookError.offline }
        var r = URLRequest(url: u, timeoutInterval: seconds); r.setValue("https://learnwithatom.org", forHTTPHeaderField: "Origin")
        do { let (d, a) = try await URLSession.shared.data(for: r); guard (a as? HTTPURLResponse)?.statusCode == 200 else { throw BookError.offline }; return d } catch { throw BookError.offline }
    }
    static func search(_ words: String) async throws -> [Hit] {
        struct Page: Decodable { var results: [Hit] }
        var allowed = CharacterSet.urlQueryAllowed; allowed.remove(charactersIn: "&+=?#")
        let d = try await load("/search?q=" + (words.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""), 15)
        guard let p = try? JSONDecoder().decode(Page.self, from: d) else { throw BookError.offline }
        let bad = ["erotic", "sexual", "sex instruction", "pornograph", "obscen"]
        return Array(p.results.filter { h in
            let about = ((h.subjects ?? []) + (h.bookshelves ?? [])).joined(separator: " ").lowercased()
            return h.media_type == "Text" && h.copyright != true && h.formats?["application/epub+zip"] != nil && !bad.contains { about.contains($0) }
        }.prefix(20))
    }
    static func get(_ h: Hit) async throws -> NewBook {
        let d = try await load("/epub/\(h.id)", 60)
        var b = try await Task.detached(priority: .userInitiated) { try Importer.epub(d, h.name) }.value
        // drop the legal pages wrapped around the story
        if let i = b.chapters.firstIndex(where: { $0.text.range(of: #"\*\*\*\s*START OF (THE|THIS) PROJECT GUTENBERG[^*]*\*\*\*"#, options: .regularExpression) != nil }), let r = b.chapters[i].text.range(of: #"\*\*\*\s*START OF (THE|THIS) PROJECT GUTENBERG[^*]*\*\*\*"#, options: .regularExpression) {
            b.chapters[i].text = String(b.chapters[i].text[r.upperBound...]); b.chapters.removeFirst(i)
        }
        if let i = b.chapters.firstIndex(where: { $0.text.range(of: #"\*\*\*\s*END OF (THE|THIS) PROJECT GUTENBERG"#, options: .regularExpression) != nil }), let r = b.chapters[i].text.range(of: #"\*\*\*\s*END OF (THE|THIS) PROJECT GUTENBERG"#, options: .regularExpression) {
            b.chapters[i].text = String(b.chapters[i].text[..<r.lowerBound]); b.chapters.removeSubrange((i + 1)...)
        }
        b.chapters.removeAll { !$0.text.contains(where: \.isLetter) || $0.title.lowercased().contains("project gutenberg") && $0.text.count < 4000 }
        guard !b.chapters.isEmpty else { throw BookError.empty }
        b.title = h.name; b.author = h.by; return b
    }
}

// MARK: - Small parsers

/// Just enough zip to open an EPUB.
struct Zip {
    private struct Entry { var method: Int, size: Int, full: Int, at: Int }
    private let d: Data
    private var list: [String: Entry] = [:]
    init?(_ data: Data) {
        d = Data(data); let n = d.count; guard n > 22 else { return nil }
        var e = n - 22; while e >= max(0, n - 66_000), u32(e) != 0x06054b50 { e -= 1 }
        guard e >= 0, u32(e) == 0x06054b50 else { return nil }
        var p = u32(e + 16)
        for _ in 0..<u16(e + 10) {
            guard p + 46 <= n, u32(p) == 0x02014b50 else { break }
            let nl = u16(p + 28), xl = u16(p + 30), cl = u16(p + 32); guard p + 46 + nl <= n else { break }
            list[String(decoding: d[(p + 46)..<(p + 46 + nl)], as: UTF8.self)] = Entry(method: u16(p + 10), size: u32(p + 20), full: u32(p + 24), at: u32(p + 42))
            p += 46 + nl + xl + cl
        }
        if list.isEmpty { return nil }
    }
    private func u16(_ i: Int) -> Int { i >= 0 && i + 2 <= d.count ? Int(d[i]) | Int(d[i + 1]) << 8 : 0 }
    private func u32(_ i: Int) -> Int { u16(i) | u16(i + 2) << 16 }
    func has(_ n: String) -> Bool { list[n] != nil }
    func data(_ n: String) -> Data? {
        guard let e = list[n] ?? list.first(where: { $0.key.lowercased() == n.lowercased() })?.value, u32(e.at) == 0x04034b50 else { return nil }
        let s = e.at + 30 + u16(e.at + 26) + u16(e.at + 28); guard s + e.size <= d.count, e.full < 200_000_000 else { return nil }
        let raw = d.subdata(in: s..<(s + e.size)); if e.method == 0 { return raw }; guard e.method == 8, e.full > 0 else { return nil }
        var out = Data(count: e.full)
        let got = out.withUnsafeMutableBytes { o in raw.withUnsafeBytes { i in compression_decode_buffer(o.bindMemory(to: UInt8.self).baseAddress!, e.full, i.bindMemory(to: UInt8.self).baseAddress!, raw.count, nil, COMPRESSION_ZLIB) } }
        return got > 0 ? out.prefix(got) : nil
    }
    func text(_ n: String) -> String? { data(n).map { String(decoding: $0, as: UTF8.self) } }
}

final class XMLTree: NSObject, XMLParserDelegate {
    var name = "", attr: [String: String] = [:], kids: [XMLTree] = [], own = ""
    private var stack: [XMLTree] = []
    var words: String { (own + kids.map(\.words).joined()).trimmingCharacters(in: .whitespacesAndNewlines) }
    func all(_ n: String) -> [XMLTree] { (name == n ? [self] : []) + kids.flatMap { $0.all(n) } }
    func first(_ n: String) -> XMLTree? { if name == n { return self }; for k in kids { if let f = k.first(n) { return f } }; return nil }
    static func parse(_ text: String) -> XMLTree? {
        var t = text; for (a, b) in ["&nbsp;": " ", "&mdash;": "—", "&ndash;": "–", "&rsquo;": "’", "&lsquo;": "‘", "&ldquo;": "“", "&rdquo;": "”", "&hellip;": "…"] { t = t.replacingOccurrences(of: a, with: b) }
        let root = XMLTree(), p = XMLParser(data: Data(t.utf8)); root.stack = [root]; p.delegate = root; p.parse()
        return root.kids.isEmpty ? nil : root
    }
    private func short(_ n: String) -> String { n.components(separatedBy: ":").last ?? n }
    func parser(_ parser: XMLParser, didStartElement e: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) { let x = XMLTree(); x.name = short(e); x.attr = attributes; stack.last?.kids.append(x); stack.append(x) }
    func parser(_ parser: XMLParser, didEndElement e: String, namespaceURI: String?, qualifiedName: String?) { if stack.count > 1 { stack.removeLast() } }
    func parser(_ parser: XMLParser, foundCharacters s: String) { stack.last?.own += s }
}

/// Web page to plain paragraphs, cut at the spots the table of contents points to.
/// A paragraph that starts with \u{2} is a heading, and one that is only \u{3} is a break between scenes.
enum HTMLText {
    struct Part { var frag = ""; var text = "" }
    private static let blocks: Set<String> = ["p", "div", "h1", "h2", "h3", "h4", "h5", "h6", "li", "blockquote", "section", "article", "tr", "pre", "dt", "dd", "figcaption", "hr", "body", "table", "ul", "ol"]
    private static let named = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{a0}", "mdash": "—", "ndash": "–", "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "hellip": "…", "eacute": "é", "egrave": "è", "aacute": "á", "iacute": "í", "oacute": "ó", "uacute": "ú", "ntilde": "ñ", "ccedil": "ç", "uuml": "ü", "ouml": "ö", "auml": "ä", "copy": "©", "deg": "°", "frac12": "½", "pound": "£", "shy": ""]
    static func plain(_ html: String) -> String { split(html, at: []).map(\.text).joined(separator: "\n\n") }

    static func split(_ html: String, at frags: [String]) -> [Part] {
        let s = Array(html.utf8), n = s.count, want = Set(frags)
        var i = 0, parts = [Part()], run: [UInt8] = [], skip: String?, head = false, title: [UInt8] = []
        var note = -1, link = false, hash = false                 // a small raised number that points to a footnote
        var para = -1, paras = 0, gaps = 0, art = false           // empty lines used as a break between scenes
        var drop = -1, dropTag = "", glue = false, held = 0       // a big first letter, cut off from its word
        func flush() { if !run.isEmpty { parts[parts.count - 1].text += entities(String(decoding: run, as: UTF8.self)); run.removeAll(keepingCapacity: true) }; note = -1; para = -1; drop = -1 }
        while i < n {
            if s[i] != 60 { // <
                if skip == nil {
                    let c: UInt8 = s[i] == 10 || s[i] == 13 || s[i] == 9 ? 32 : s[i]
                    if head { title.append(c) } else {
                        if glue { if c == 32 { held += 1; i += 1; continue }; if held > 0, !(97...122).contains(c) { run.append(32) }; glue = false; held = 0 }
                        run.append(c)
                    }
                }
                i += 1; continue
            }
            if i + 3 < n, s[i + 1] == 33, s[i + 2] == 45, s[i + 3] == 45 { // comment
                var j = i + 4; while j + 2 < n, !(s[j] == 45 && s[j + 1] == 45 && s[j + 2] == 62) { j += 1 }; i = j + 3; continue
            }
            var j = i + 1, quote: UInt8 = 0
            while j < n { if quote != 0 { if s[j] == quote { quote = 0 } } else if s[j] == 34 || s[j] == 39 { quote = s[j] } else if s[j] == 62 { break }; j += 1 }
            let tag = String(decoding: s[min(i + 1, n)..<min(j, n)], as: UTF8.self); i = j + 1
            let close = tag.hasPrefix("/"), solo = tag.hasSuffix("/"), name = String(tag.drop { $0 == "/" }.prefix { $0.isLetter || $0.isNumber }).lowercased()
            if let k = skip { if close, name == k { skip = nil }; continue }
            if !close, !solo {
                if ["script", "style", "head", "nav", "title", "svg"].contains(name) { skip = name; continue }
                if ["a", "aside", "span", "div"].contains(name), tag.contains("noteref") || tag.contains("pagebreak") || (name == "aside" && tag.contains("footnote")) { skip = name; continue }
            }
            if !want.isEmpty, !close, let id = mark(tag), want.contains(id) { flush(); parts.append(Part(frag: id)) }
            if ["h1", "h2", "h3", "h4"].contains(name) {
                if !close { if !solo { head = true; title = [] } } else if head {
                    head = false; let t = entities(String(decoding: title, as: UTF8.self)).split(whereSeparator: \.isWhitespace).joined(separator: " ")
                    if !t.isEmpty { run += Array("\n\n\u{2}\(t)\n\n".utf8) }
                }
                continue
            }
            if head { if name == "br" || blocks.contains(name) { title.append(32) }; continue }
            switch name {
            case "br": run.append(10)
            case "hr": run += Array("\n\n\u{3}\n\n".utf8)
            case "img", "image": art = true
            case "a": hash = !close && tag.contains("#"); if hash { link = true }
            case "sup":
                if !close { note = solo ? -1 : run.count; link = hash } else if note >= 0, note <= run.count { if link, run.count - note < 14 { run.removeSubrange(note...) }; note = -1 }
            default: break
            }
            if name == "p" || name == "div" {
                if !close { para = run.count; art = false } else if para >= 0, para <= run.count {
                    if name == "p" { paras += 1 }
                    if !art, run.count - para > 1, run.count - para < 60 {
                        let t = entities(String(decoding: run[para...], as: UTF8.self))
                        if t.contains("\u{a0}"), !t.contains(where: { !$0.isWhitespace && $0 != "\u{a0}" }) { gaps += 1; run += [10, 10, 4, 10, 10] }
                    }
                    para = -1
                }
            }
            if !close, !solo, tag.contains("rop"), tag.range(of: #"class\s*=\s*["'][^"']*drop[-_]?cap"#, options: [.regularExpression, .caseInsensitive]) != nil { drop = run.count; dropTag = name
            } else if close, drop >= 0, name == dropTag, drop <= run.count { let t = String(decoding: run[drop...], as: UTF8.self); glue = (1...3).contains(t.count) && t != "A" && t != "I" && t.allSatisfy(\.isLetter); held = 0; drop = -1 }
            if name != "hr", blocks.contains(name) { run += [10, 10] }
        }
        flush()
        let real = gaps > 0 && gaps * 5 < paras
        for k in parts.indices where gaps > 0 { parts[k].text = parts[k].text.replacingOccurrences(of: "\u{4}", with: real ? "\u{3}" : "") }
        return parts
    }
    private static func mark(_ tag: String) -> String? {
        guard let r = tag.range(of: #"\b(id|name)\s*=\s*["'][^"']+["']"#, options: .regularExpression), let q = tag[r].firstIndex(where: { $0 == "\"" || $0 == "'" }) else { return nil }
        return String(tag[r][tag[r].index(after: q)...].dropLast())
    }
    private static func entities(_ t: String) -> String {
        guard t.contains("&") else { return t }
        var out = "", rest = Substring(t)
        while let a = rest.firstIndex(of: "&") {
            out += rest[..<a]; let tail = rest[rest.index(after: a)...]
            if let e = tail.prefix(10).firstIndex(of: ";") {
                let k = String(tail[..<e])
                if k.hasPrefix("#"), let v = k.dropFirst().lowercased().hasPrefix("x") ? UInt32(k.dropFirst(2), radix: 16) : UInt32(k.dropFirst()), let u = Unicode.Scalar(v) { out.unicodeScalars.append(u); rest = tail[tail.index(after: e)...]; continue }
                if let v = named[k] { out += v; rest = tail[tail.index(after: e)...]; continue }
            }
            out += "&"; rest = tail
        }
        return out + rest
    }
}

import CryptoKit
/// The same teacher password as learnwithatom.org. Only a scrambled copy is in the app.
enum Teacher {
    static func check(_ word: String) -> Bool {
        let h = SHA256.hash(data: Data(("wordsmith:" + word).utf8)).map { String(format: "%02x", $0) }.joined()
        return ["2a0e2789c7e50a2fd0141e007182e4e4b3ba4d67912cbffe197c2343a88ae2a5", "f9604c4592b1e9cebddcbfa7d64cf9b33a93bdeb0428ea52e56530da1e6b0f06"].contains(h)
    }
}
