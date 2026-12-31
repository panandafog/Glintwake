import SwiftUI

enum BoardStyle: String, CaseIterable {
    case classic, prism, orbit, blueprint, arcade, pond, glass, keycaps

    var title: String { "Appearance.Style.\(rawValue)".localized }

    var keyRadius: CGFloat {
        switch self {
        case .classic: 11
        case .prism: 14
        case .orbit: 40
        case .blueprint: 5
        case .arcade: 3
        case .pond: 20
        case .glass: 9
        case .keycaps: 12
        }
    }

    var fontDesign: Font.Design {
        switch self {
        case .blueprint, .arcade: .monospaced
        case .glass: .serif
        default: .rounded
        }
    }

    var frameRadius: CGFloat {
        switch self {
        case .blueprint, .arcade: 8
        case .glass: 12
        case .keycaps: 18
        default: 24
        }
    }

    func gap(for cell: CGFloat) -> CGFloat {
        switch self {
        case .blueprint, .pond, .glass: 0
        case .arcade: min(3, cell * 0.04)
        default: min(4, cell * 0.1)
        }
    }
}

enum AppearanceMode: String, CaseIterable {
    case automatic, day, night

    var title: String { "Appearance.Mode.\(rawValue)".localized }

    var preferredScheme: ColorScheme? {
        switch self {
        case .automatic: nil
        case .day: .light
        case .night: .dark
        }
    }
}

enum GameTheme: String, CaseIterable {
    case mint, twilight, graphite, sand, ice, bloom

    var title: String { "Appearance.Theme.\(rawValue)".localized }

    /// Before the mode selector, each palette had a single fixed appearance.
    var originalMode: AppearanceMode {
        switch self {
        case .mint, .twilight, .graphite: .night
        case .sand, .ice, .bloom: .day
        }
    }

    func palette(for scheme: ColorScheme) -> Palette {
        switch (self, scheme) {
        case (.mint, .light):
            Palette(scheme, background: 0xECF8F3, panel: 0xD5ECE4, tile: 0xFBFFFD,
                    primary: 0x11382D, secondary: 0x415D58, accent: 0x006346, gold: 0x884900, coral: 0xB72836)
        case (.mint, .dark):
            Palette(scheme, background: 0x091118, panel: 0x111B24, tile: 0x17252E,
                    primary: 0xFFFFFF, secondary: 0x92ACBA, accent: 0x75F0C9, gold: 0xFFCA6E, coral: 0xFF7068)
        case (.twilight, .light):
            Palette(scheme, background: 0xF4EFFC, panel: 0xE6DCF6, tile: 0xFFFCFF,
                    primary: 0x271D44, secondary: 0x605178, accent: 0x6233A6, gold: 0x844F00, coral: 0xAF244E)
        case (.twilight, .dark):
            Palette(scheme, background: 0x140F26, panel: 0x241C3A, tile: 0x36294D,
                    primary: 0xFAF5FF, secondary: 0xC2B2D8, accent: 0xCFABFF, gold: 0xFFDA70, coral: 0xFF7892)
        case (.graphite, .light):
            Palette(scheme, background: 0xF3F4F5, panel: 0xE1E3E5, tile: 0xFFFFFF,
                    primary: 0x121418, secondary: 0x50565F, accent: 0x282C33, gold: 0x805000, coral: 0xB51E30)
        case (.graphite, .dark):
            Palette(scheme, background: 0x000000, panel: 0x161719, tile: 0x292B2F,
                    primary: 0xFFFFFF, secondary: 0xB6BBC3, accent: 0xF5FAFF, gold: 0xFFCC44, coral: 0xFF7169)
        case (.sand, .light):
            Palette(scheme, background: 0xF7EFDF, panel: 0xE9DDC7, tile: 0xFFFBF1,
                    primary: 0x262F28, secondary: 0x5E584E, accent: 0x11634F, gold: 0x895000, coral: 0xB3332C)
        case (.sand, .dark):
            Palette(scheme, background: 0x19150F, panel: 0x2D251B, tile: 0x3A3023,
                    primary: 0xFFF8E8, secondary: 0xCEC1A6, accent: 0x8FDFB7, gold: 0xFFD27A, coral: 0xFF8372)
        case (.ice, .light):
            Palette(scheme, background: 0xECF5FB, panel: 0xD6E6F3, tile: 0xFFFFFF,
                    primary: 0x112A44, secondary: 0x445C76, accent: 0x125BB3, gold: 0x914D00, coral: 0xBE2748)
        case (.ice, .dark):
            Palette(scheme, background: 0x071523, panel: 0x11273D, tile: 0x1D344E,
                    primary: 0xEFF8FF, secondary: 0xAEC7E2, accent: 0x83C8FF, gold: 0xFFCE73, coral: 0xFF8491)
        case (.bloom, .light):
            Palette(scheme, background: 0xFFF2F5, panel: 0xF1DDE9, tile: 0xFFFAFC,
                    primary: 0x431F3B, secondary: 0x6C5166, accent: 0x822D7B, gold: 0x885000, coral: 0xBC2B32)
        case (.bloom, .dark):
            Palette(scheme, background: 0x210F1E, panel: 0x341B30, tile: 0x482840,
                    primary: 0xFFF2FA, secondary: 0xE3BBD5, accent: 0xFFA6D9, gold: 0xFFD479, coral: 0xFF867D)
        @unknown default:
            palette(for: .light)
        }
    }
}

struct Palette {
    let scheme: ColorScheme
    let background, panel, tile, primary, secondary, accent, gold, coral: Color
    var modeTitle: String { (scheme == .dark ? AppearanceMode.night : .day).title }
    // On light boards the darker gold remains the outline around the lit face.
    var crystalFill: Color { scheme == .light ? Color(red: 1, green: 0.71, blue: 0.17) : gold }

    init(_ scheme: ColorScheme, background: UInt32, panel: UInt32, tile: UInt32,
         primary: UInt32, secondary: UInt32, accent: UInt32, gold: UInt32, coral: UInt32) {
        func color(_ rgb: UInt32) -> Color {
            Color(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
        }
        self.scheme = scheme
        self.background = color(background)
        self.panel = color(panel)
        self.tile = color(tile)
        self.primary = color(primary)
        self.secondary = color(secondary)
        self.accent = color(accent)
        self.gold = color(gold)
        self.coral = color(coral)
    }
}

extension EnvironmentValues {
    @Entry var gamePalette = GameTheme.mint.palette(for: .dark)
}

/// Resolve the palette once per game window. Sheets inherit the same colors.
struct GameColors: ViewModifier {
    @Environment(Appearance.self) private var appearance
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let preferred = appearance.mode.preferredScheme
        let palette = appearance.theme.palette(for: preferred ?? colorScheme)
        content
            .environment(\.gamePalette, palette)
            .tint(palette.accent)
            .preferredColorScheme(preferred)
    }
}

/// Appearance is independent of the current puzzle and shared by all Mac windows.
@MainActor @Observable
final class Appearance {
    private let defaults: UserDefaults?
    var style: BoardStyle { didSet { defaults?.set(style.rawValue, forKey: "appearance.style") } }
    var theme: GameTheme { didSet { defaults?.set(theme.rawValue, forKey: "appearance.theme") } }
    var mode: AppearanceMode { didSet { defaults?.set(mode.rawValue, forKey: "appearance.mode") } }
    var arrowsOnRight: Bool { didSet { defaults?.set(arrowsOnRight, forKey: "appearance.arrowsOnRight") } }
    #if os(iOS)
    var matchHomeIcon: Bool { didSet { defaults?.set(matchHomeIcon, forKey: "appearance.matchHomeIcon") } }
    var homeIcon: BoardIcon {
        matchHomeIcon ? BoardIcon(style: style, theme: theme) : .primary
    }
    #endif

    init() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if ScreenshotSupport.isRequested {
            // Store captures always start from a known appearance and never write preferences.
            defaults = nil
            let preset = ScreenshotSupport.appearance
            style = preset.style
            theme = preset.theme
            mode = preset.mode
            arrowsOnRight = false
            #if os(iOS)
            matchHomeIcon = true
            #endif
            return
        } else if arguments.contains("--ui-testing") {
            let suite = "Glintwake.AppearanceUITests"
            defaults = UserDefaults(suiteName: suite)
            if !arguments.contains("--keep-test-session") { defaults?.removePersistentDomain(forName: suite) }
        } else {
            defaults = .standard
        }
        #else
        defaults = .standard
        #endif
        style = defaults?.string(forKey: "appearance.style").flatMap(BoardStyle.init) ?? .classic
        let savedTheme = defaults?.string(forKey: "appearance.theme").flatMap(GameTheme.init)
        theme = savedTheme ?? .mint
        arrowsOnRight = defaults?.bool(forKey: "appearance.arrowsOnRight") ?? false
        #if os(iOS)
        matchHomeIcon = defaults?.object(forKey: "appearance.matchHomeIcon") as? Bool ?? true
        #endif
        if let defaults {
            let savedMode = defaults.string(forKey: "appearance.mode").flatMap(AppearanceMode.init)
            mode = savedMode ?? savedTheme?.originalMode ?? .automatic
            // Migrate only once. Picking a different palette must never change Auto on relaunch.
            if savedMode == nil { defaults.set(mode.rawValue, forKey: "appearance.mode") }
        } else {
            mode = .night
        }
    }

    func restoreDefaults() {
        style = .classic
        theme = .mint
        mode = .automatic
        arrowsOnRight = false
        #if os(iOS)
        matchHomeIcon = true
        #endif
    }
}
