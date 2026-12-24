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
    private static let cache = NSCache<NSString, UIImage>()
    static func image(_ name: String) -> UIImage? {
        if let hit = cache.object(forKey: name as NSString) { return hit }
        guard let url = Bundle.main.url(forResource: name, withExtension: "webp"), let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: name as NSString)
        return image
    }
    static let hidesAntenna: Set<String> = {
        guard let url = Bundle.main.url(forResource: "hides", withExtension: "json"), let data = try? Data(contentsOf: url), let list = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return Set(list)
    }()
}

struct ArtImage: View {
    let name: String
    var body: some View {
        if let image = Art.image(name) { Image(uiImage: image).resizable().scaledToFit() } else { Color.clear }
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
    @State private var up = false
    @Environment(\.accessibilityReduceMotion) private var still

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
        .offset(y: up ? -5 : 3)
        .animation(float && !still ? .easeInOut(duration: 1.7).repeatForever(autoreverses: true) : nil, value: up)
        .geometryGroup()      // the bobbing must not drag his place on the screen along with it
        .onAppear { if float && !still { DispatchQueue.main.async { up = true } } }
        .accessibilityLabel("Atom")
    }
}

// MARK: - Shared pieces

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
            .opacity(on ? 1 : 0.4).scaleEffect(configuration.isPressed ? 0.97 : 1).animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

struct QuietButton: ButtonStyle {
    @Environment(\.palette) private var palette
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, minHeight: 50).padding(.horizontal, 14)
            .background(palette.ink.opacity(0.08), in: Capsule()).foregroundStyle(palette.ink)
            .scaleEffect(configuration.isPressed ? 0.97 : 1).animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.98 : 1).opacity(configuration.isPressed ? 0.85 : 1).animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    /// The background, colors and light/dark setting for a full screen.
    func themed(_ palette: Palette) -> some View {
        environment(\.palette, palette).tint(palette.accent).foregroundStyle(palette.ink).preferredColorScheme(palette.id == "light" || palette.id == "dark" ? nil : (palette.dark ? .dark : .light))
    }
}
