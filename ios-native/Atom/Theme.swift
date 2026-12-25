import SwiftUI

extension Color {
    init(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "#", with: "")
        if text.count == 3 { text = text.map { "\($0)\($0)" }.joined() }
        var value: UInt64 = 0
        Scanner(string: String(text.prefix(6))).scanHexInt64(&value)
        self.init(.sRGB, red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }
}

/// The colors of one theme.
struct Palette: Equatable {
    var id = "light"
    var bg = Color(hex: "#f6f4ef"), surface = Color(hex: "#fffdf8"), ink = Color(hex: "#1d1b18"), muted = Color(hex: "#6f6a61"), line = Color(hex: "#d9d4c9"), accent = Color(hex: "#d7372b")
    var dark = false
    var picture = false
    var good: Color { dark ? Color(hex: "#5fd08a") : Color(hex: "#1f7a45") }
    var bad: Color { dark ? Color(hex: "#ff8a80") : Color(hex: "#b3261e") }
    var onAccent: Color { dark ? Color.black.opacity(0.88) : .white }
    let flame = Color(hex: "#f08a24")

    struct Row: Decodable { var bg: String; var surface: String; var ink: String; var muted: String; var line: String; var accent: String; var dark: Bool; var img: Bool }
    static let all: [String: Row] = {
        guard let url = Bundle.main.url(forResource: "themes", withExtension: "json"), let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: Row].self, from: data)) ?? [:]
    }()

    static func make(_ id: String, accent: [String] = []) -> Palette {
        guard let row = all[id] else { return Palette() }
        var p = Palette(id: id, bg: Color(hex: row.bg), surface: Color(hex: row.surface), ink: Color(hex: row.ink), muted: Color(hex: row.muted), line: Color(hex: row.line), accent: Color(hex: row.accent), dark: row.dark, picture: row.img)
        if accent.count == 2 { p.accent = Color(hex: row.dark ? accent[1] : accent[0]) }
        return p
    }
}

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette() }
extension EnvironmentValues { var palette: Palette { get { self[PaletteKey.self] } set { self[PaletteKey.self] = newValue } } }

/// Pictures that ship with the app (gear, ranks, stamps, themes).
enum Art {
    private static let cache: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.totalCostLimit = 130 << 20; return c }()
    /// Already read and unpacked, so it costs nothing to show.
    static func ready(_ name: String) -> UIImage? { cache.object(forKey: name as NSString) }
    /// Reads and unpacks a picture. This also works away from the main thread.
    static func image(_ name: String) -> UIImage? {
        if let hit = ready(name) { return hit }
        guard !name.isEmpty, let url = Bundle.main.url(forResource: name, withExtension: "webp"), let raw = UIImage(contentsOfFile: url.path) else { return nil }
        let image = raw.preparingForDisplay() ?? raw
        cache.setObject(image, forKey: name as NSString, cost: Int(image.size.width * image.scale * image.size.height * image.scale) * 4)
        return image
    }
    static func warm(_ names: [String]) { Task.detached(priority: .utility) { for n in names { _ = image(n) } } }
    static let hidesAntenna: Set<String> = {
        guard let url = Bundle.main.url(forResource: "hides", withExtension: "json"), let data = try? Data(contentsOf: url), let list = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return Set(list)
    }()
}

private struct PatientKey: EnvironmentKey { static let defaultValue = false }
/// True inside long lists: pictures are read off to the side, so scrolling never waits for one.
extension EnvironmentValues { var patient: Bool { get { self[PatientKey.self] } set { self[PatientKey.self] = newValue } } }

struct ArtImage: View {
    let name: String
    var fill = false
    @Environment(\.patient) private var patient
    @State private var late: (name: String, image: UIImage)?
    private var image: UIImage? { Art.ready(name) ?? (late?.name == name ? late?.image : nil) ?? (patient ? nil : Art.image(name)) }
    var body: some View {
        if let image { Image(uiImage: image).resizable().aspectRatio(contentMode: fill ? .fill : .fit)
        } else { Color.clear.task(id: name) { let n = name; if patient, let i = await Task.detached(priority: .userInitiated, operation: { Art.image(n) }).value { late = (n, i) } } }
    }
}

/// A slow, small bob. It is worked out from the clock and only ever moves him up and down, so nothing else on the screen can pull him along.
struct Bob: ViewModifier {
    var on: Bool
    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: !on)) { t in
            content.offset(y: on ? -4 * sin(t.date.timeIntervalSinceReferenceDate * 2 * .pi / 3.4) : 0)
        }
    }
}

struct ThemeBackground: View {
    @Environment(\.palette) private var palette
    var body: some View {
        palette.bg.overlay {
            if palette.picture, let image = Art.image("th_" + palette.id) {
                Image(uiImage: image).resizable().scaledToFill()
            }
        }
        .clipped().ignoresSafeArea().accessibilityHidden(true)
    }
}

/// Atom, wearing whatever the student picked.
struct AtomView: View {
    var look: Look
    var float = false
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.patient) private var patient
    @State private var dressed = false
    private var parts: [String] { [look.color, look.neck, look.face, look.hat].filter { !$0.isEmpty } }

    /// The antenna sticks out above most hats, so it is trimmed off under them.
    private struct Trim: Shape {
        var on: Bool
        func path(in r: CGRect) -> Path {
            guard on else { return Path(r.insetBy(dx: -40, dy: -40)) }
            let s = r.width / 264, p = { (x: CGFloat, y: CGFloat) in CGPoint(x: r.minX + (x + 4) * s, y: r.minY + (y + 40) * s) }
            return Path { q in q.addLines([p(162.6, -50), p(162.6, 38.4), p(251.8, 118.6), p(266, 131), p(266, 260), p(-10, 260), p(-10, -50)]); q.closeSubpath() }
        }
    }

    var body: some View {
        ZStack {
            ArtImage(name: look.color).clipShape(Trim(on: Art.hidesAntenna.contains(String(look.hat.dropFirst(6)))))
            if !look.neck.isEmpty { ArtImage(name: look.neck) }
            if !look.face.isEmpty { ArtImage(name: look.face) }
            if !look.hat.isEmpty { ArtImage(name: look.hat) }
        }
        .aspectRatio(264 / 286, contentMode: .fit)
        .modifier(Bob(on: float && !still))
        // in a long list he shows up once, with everything on, never bare first
        .opacity(!patient || dressed || parts.allSatisfy { Art.ready($0) != nil } ? 1 : 0).animation(.easeOut(duration: 0.15), value: dressed)
        .task(id: parts) { guard patient, !dressed else { return }; let all = parts; await Task.detached(priority: .userInitiated) { for n in all { _ = Art.image(n) } }.value; dressed = true }
        .accessibilityElement(children: .ignore).accessibilityLabel("Atom")
    }
}

// MARK: - Shared pieces

/// The one icon style in the app: the theme's own color, soft behind and strong in front.
struct Glyph: View {
    let icon: String
    var size: CGFloat = 34
    var color: Color?
    @Environment(\.palette) private var palette
    var body: some View {
        let c = color ?? palette.accent
        Image(systemName: icon).font(.system(size: size * 0.45, weight: .semibold)).foregroundStyle(c).frame(width: size, height: size)
            .background(c.opacity(palette.dark ? 0.2 : 0.12), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)).accessibilityHidden(true)
    }
}

/// A line to tap: icon, what it is, and a few words about it.
struct OptionRow: View {
    let icon: String, title: String, text: String
    @Environment(\.palette) private var palette
    var body: some View {
        HStack(spacing: 13) {
            Glyph(icon: icon, size: 38)
            VStack(alignment: .leading, spacing: 1) { Text(title).font(.body.weight(.semibold)); Text(text).font(.subheadline).foregroundStyle(palette.muted).lineLimit(1).minimumScaleFactor(0.85) }
            Spacer(minLength: 0); Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(palette.muted.opacity(0.7))
        }.padding(.horizontal, 14).padding(.vertical, 10).contentShape(Rectangle())
    }
}

/// Holiday passes and reading events.
struct EventMark: View {
    let id: String
    var size: CGFloat = 34
    @Environment(\.palette) private var palette
    private static let icons = ["halloween": "moon.stars.fill", "thanksgiving": "leaf.fill", "winter": "snowflake", "spring": "camera.macro", "patch": "leaf.fill", "spooky": "moon.stars.fill", "thanks": "book.fill", "snow": "snowflake", "fresh": "star.fill", "hearts": "heart.fill", "bloom": "camera.macro", "earth": "globe.americas.fill", "summer": "sun.max.fill"]
    var body: some View {
        if Art.ready("st_r_e_" + id) != nil || Bundle.main.url(forResource: "st_r_e_" + id, withExtension: "webp") != nil { ArtImage(name: "st_r_e_" + id).frame(width: size, height: size)
        } else if id == "piday" { Text("π").font(.system(size: size * 0.6, weight: .bold, design: .serif)).foregroundStyle(palette.accent).frame(width: size, height: size).background(palette.accent.opacity(palette.dark ? 0.2 : 0.12), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
        } else { Glyph(icon: Self.icons[id] ?? "star.fill", size: size) }
    }
}

struct Card<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content
    @Environment(\.palette) private var palette
    var body: some View {
        content.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface.opacity(palette.picture ? 0.94 : 1), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct Bar: View {
    var value: Double
    var color: Color
    var height: CGFloat = 7
    @Environment(\.palette) private var palette
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.ink.opacity(0.1))
                if value > 0 { Capsule().fill(color).frame(width: max(height, g.size.width * min(1, value))) }
            }
        }
        .frame(height: height).animation(.snappy, value: value).accessibilityHidden(true)
    }
}

struct PrimaryButton: ButtonStyle {
    var color: Color?
    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var on
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, minHeight: 50).padding(.horizontal, 14)
            .background(color ?? palette.accent, in: Capsule()).foregroundStyle(palette.dark && color == nil ? Color.black.opacity(0.88) : .white)
            .opacity(on ? 1 : 0.4).scaleEffect(configuration.isPressed ? 0.97 : 1).brightness(configuration.isPressed ? -0.05 : 0).animation(configuration.isPressed ? nil : .easeOut(duration: 0.22), value: configuration.isPressed)
    }
}

struct QuietButton: ButtonStyle {
    @Environment(\.palette) private var palette
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, minHeight: 50).padding(.horizontal, 14)
            .background(palette.ink.opacity(0.08), in: Capsule()).foregroundStyle(palette.ink)
            .scaleEffect(configuration.isPressed ? 0.97 : 1).brightness(configuration.isPressed ? -0.05 : 0).animation(configuration.isPressed ? nil : .easeOut(duration: 0.22), value: configuration.isPressed)
    }
}

struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        // down right away, back up softly
        configuration.label.scaleEffect(configuration.isPressed ? 0.97 : 1).opacity(configuration.isPressed ? 0.8 : 1).animation(configuration.isPressed ? nil : .easeOut(duration: 0.22), value: configuration.isPressed)
    }
}

extension View {
    /// The background, colors and light/dark setting for a full screen.
    func themed(_ palette: Palette) -> some View {
        environment(\.palette, palette).tint(palette.accent).foregroundStyle(palette.ink).preferredColorScheme(palette.id == "light" || palette.id == "dark" ? nil : (palette.dark ? .dark : .light))
    }
}

/// Math to Reading, or one theme to another: everything changes at once under a picture of how it looked, and the picture fades.
/// Two color sets never show half mixed.
@MainActor enum Fade {
    static func over(_ time: Double = 0.26, _ change: () -> Void) {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
        guard let w = scene?.keyWindow, let old = w.snapshotView(afterScreenUpdates: false) else { change(); return }
        old.isUserInteractionEnabled = false; old.frame = w.bounds; w.addSubview(old)
        var t = Transaction(); t.disablesAnimations = true; withTransaction(t, change)
        UIView.animate(withDuration: time, delay: 0.03, options: [.curveEaseInOut, .allowUserInteraction]) { old.alpha = 0 } completion: { _ in old.removeFromSuperview() }
    }
}

extension View {
    func pageList(_ top: CGFloat = 4) -> some View { scrollContentBackground(.hidden).background { ThemeBackground() }.contentMargins(.top, top, for: .scrollContent).modifier(ListSides()) }
    /// The space at the left and right of a page. Lists and cards line up on every screen.
    func pageSides() -> some View { modifier(PageSides()) }
    /// For the root of the app and of every sheet: finds out if the Duo's strip is beside it.
    func findsStrip() -> some View { modifier(StripFinder()) }
}

/// A closed iPhone Duo keeps the clock and the tabs in a strip down the right side. The strip is already the margin on that side.
private struct StripKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var strip: Bool { get { self[StripKey.self] } set { self[StripKey.self] = newValue } } }
private struct StripFinder: ViewModifier {
    @State private var strip = false
    func body(content: Content) -> some View { content.environment(\.strip, strip).onGeometryChange(for: Bool.self) { $0.safeAreaInsets.trailing > 50 && $0.size.width > 300 } action: { strip = $0 } }
}
private struct PageSides: ViewModifier {
    @Environment(\.strip) private var strip
    func body(content: Content) -> some View { content.padding(.leading, strip ? 20 : 16).padding(.trailing, strip ? 0 : 16) }
}
struct ListSides: ViewModifier {
    @Environment(\.strip) private var strip
    func body(content: Content) -> some View { content.contentMargins(.horizontal, strip ? nil : 16, for: .scrollContent) }
}

/// The space between cards: it can grow a little, so a page fills its screen without scrolling.
struct Gap: View {
    var least: CGFloat = 8, most: CGFloat = 16
    var body: some View { Spacer(minLength: least).frame(maxHeight: most) }
}
