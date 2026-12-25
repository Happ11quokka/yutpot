import CoreText
import SwiftUI
import YutnoriRules

extension Image {
    /// A picture from `Assets/Images`, by its file name.
    init(file: String) { self.init(uiImage: UIImage(named: file)!) }
}

// The pictures from `Assets/Images`, in the parts the screens put together.
// Sizes and places are set by whoever uses them.

/// A sheet of hanji of any size, dyed indigo. Only the middle stretches; the torn edges keep their shape.
struct PaperArt: View {
    private static let sheet: UIImage = {
        let picture = UIImage(named: "sheet-night.png")!
        return UIImage(cgImage: picture.cgImage!, scale: 3, orientation: .up)
    }()

    var body: some View {
        Image(uiImage: Self.sheet).resizable(capInsets: EdgeInsets(top: 26, leading: 26, bottom: 26, trailing: 26), resizingMode: .stretch)
            .accessibilityHidden(true)
    }
}

extension ShapeStyle where Self == Color {
    /// The colour of the brush: pale gold, for words on the indigo paper.
    static var ink: Color { Color(red: 0.96, green: 0.89, blue: 0.72) }
    /// The indigo paper, where it is only a colour.
    static var night: Color { Color(red: 0.055, green: 0.105, blue: 0.21) }
    /// A little lighter, for rows and cards on the paper.
    static var dusk: Color { Color(red: 0.10, green: 0.165, blue: 0.30) }
}

extension View {
    /// The button to press next: gold with dark words.
    func prominentStyle() -> some View { modifier(ProminentStyle()) }

    /// For a list or a form: the indigo paper behind it. Its rows take `nightRow`.
    func onNight() -> some View {
        scrollContentBackground(.hidden).background { NightPaper().ignoresSafeArea() }
    }

    func nightRow() -> some View { listRowBackground(Color.dusk.opacity(0.88)) }

    /// Puts a view on a loose sheet of the indigo paper.
    func onPaper(bleeding edges: Edge.Set = []) -> some View {
        background {
            PaperArt()
                // The torn edge is outside, so that nothing is written on it.
                .padding(-12)
                .padding(edges, -16)
                .shadow(color: .black.opacity(0.45), radius: 6, y: 3)
                .ignoresSafeArea(edges: edges.contains(.bottom) ? .bottom : [])
        }
    }
}

private struct ProminentStyle: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content.buttonStyle(.borderedProminent).tint(Color("ProminentFill"))
            // The system would write in white, which cannot be read on gold.
            .foregroundStyle(isEnabled ? Color.night : Color.ink.opacity(0.6))
    }
}

/// Plain indigo paper, for whole screens.
struct NightPaper: View {
    var body: some View {
        Color.night
            .overlay { Image(file: "indigo.jpg").resizable().scaledToFill() }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Titles are written with a brush, everything to press or to read with the system's font.
enum BrushFont {
    /// One that has every letter of the language, so that no word is written with two brushes. The fonts for
    /// Japanese and Chinese hold only the letters of our texts; see `Assets/README.md`.
    static let name: String = {
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        return if language.hasPrefix("ja") { "YujiSyuku-Regular" }
        else if language.hasPrefix("zh-Hant") { "LXGWWenKaiTC-Bold" }
        else if language.hasPrefix("zh") { "MaShanZheng-Regular" }
        else if ["es", "fr", "de", "vi"].contains(where: language.hasPrefix) { "Charm-Bold" }
        else { "YeonSung-Regular" }
    }()

    /// The fonts draw their letters in different sizes. This makes them look alike.
    static let scale: CGFloat = name == "Charm-Bold" ? 0.84 : name == "YujiSyuku-Regular" ? 0.86 : 1

    /// Call once, before the first screen.
    static func install() {
        CTFontManagerRegisterFontsForURL(Bundle.main.url(forResource: name, withExtension: "ttf")! as CFURL, .process, nil)
        let bar = UINavigationBar.appearance(), gold = UIColor(Color.ink)
        bar.largeTitleTextAttributes = [.font: font(40, .largeTitle), .foregroundColor: gold]
        bar.titleTextAttributes = [.font: font(21, .headline), .foregroundColor: gold]
    }

    private static func font(_ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(name: name, size: size * scale)!)
    }
}

extension Font {
    /// The brush in about the size of a text style, growing with it.
    static func brush(_ style: TextStyle) -> Font {
        let size: CGFloat = switch style {
        case .largeTitle: 44
        case .title: 34
        case .title2: 27
        case .title3: 24
        default: 21
        }
        return .custom(BrushFont.name, size: size * BrushFont.scale, relativeTo: style)
    }
}

/// The ring of one station. The centre of the board is the pole star.
struct StationArt: View {
    enum Kind: String { case small = "station-small.png", corner = "station-corner.png", pole = "station-pole.png" }
    let kind: Kind

    var body: some View { Image(file: kind.rawValue).resizable().scaledToFit() }
}

/// One gold line between two stars, drawn lying flat.
struct GoldLineArt: View {
    var body: some View { Image(file: "gold-line.png").resizable() }
}

/// The piece of an animal: a wooden disc, each with its own animal and colour.
struct PieceArt: View {
    let animal: Animal

    var body: some View { Image(file: "piece-\(animal.rawValue).png").resizable().interpolation(.high).scaledToFit() }
}
