import SwiftUI

enum BoardStyle: String, CaseIterable {
    case classic, prism, orbit, blueprint

    var title: String { "Appearance.Style.\(rawValue)".localized }

    var keyRadius: CGFloat {
        switch self {
        case .classic: 11
        case .prism: 14
        case .orbit: 40
        case .blueprint: 5
        }
    }

    var fontDesign: Font.Design { self == .blueprint ? .monospaced : .rounded }
}

enum GameTheme: String, CaseIterable {
    case mint, twilight, graphite, sand, ice, bloom

    var title: String { "Appearance.Theme.\(rawValue)".localized }

    var palette: Palette {
        switch self {
        case .mint:
            Palette(.dark, background: 0x091118, panel: 0x111B24, tile: 0x17252E,
                    primary: 0xFFFFFF, secondary: 0x92ACBA, accent: 0x75F0C9, gold: 0xFFCA6E, coral: 0xFF7068)
        case .twilight:
            Palette(.dark, background: 0x140F26, panel: 0x241C3A, tile: 0x36294D,
                    primary: 0xFAF5FF, secondary: 0xC2B2D8, accent: 0xCFABFF, gold: 0xFFDA70, coral: 0xFF7892)
        case .graphite:
            Palette(.dark, background: 0x000000, panel: 0x161719, tile: 0x292B2F,
                    primary: 0xFFFFFF, secondary: 0xB6BBC3, accent: 0xF5FAFF, gold: 0xFFCC44, coral: 0xFF7169)
        case .sand:
            Palette(.light, background: 0xF7EFDF, panel: 0xE9DDC7, tile: 0xFFFBF1,
                    primary: 0x262F28, secondary: 0x5E584E, accent: 0x11634F, gold: 0x895000, coral: 0xB3332C)
        case .ice:
            Palette(.light, background: 0xECF5FB, panel: 0xD6E6F3, tile: 0xFFFFFF,
                    primary: 0x112A44, secondary: 0x445C76, accent: 0x125BB3, gold: 0x914D00, coral: 0xBE2748)
        case .bloom:
            Palette(.light, background: 0xFFF2F5, panel: 0xF1DDE9, tile: 0xFFFAFC,
                    primary: 0x431F3B, secondary: 0x6C5166, accent: 0x822D7B, gold: 0x885000, coral: 0xBC2B32)
        }
    }
}

struct Palette {
    let scheme: ColorScheme
    let background, panel, tile, primary, secondary, accent, gold, coral: Color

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

/// Appearance is independent of the current puzzle and shared by all Mac windows.
@MainActor @Observable
final class Appearance {
    private let defaults: UserDefaults?
    var style: BoardStyle { didSet { defaults?.set(style.rawValue, forKey: "appearance.style") } }
    var theme: GameTheme { didSet { defaults?.set(theme.rawValue, forKey: "appearance.theme") } }
    var arrowsOnRight: Bool { didSet { defaults?.set(arrowsOnRight, forKey: "appearance.arrowsOnRight") } }
    var palette: Palette { theme.palette }

    init() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if ScreenshotSupport.isRequested {
            // Store captures always start from a known appearance and never write preferences.
            defaults = nil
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
        theme = defaults?.string(forKey: "appearance.theme").flatMap(GameTheme.init) ?? .mint
        arrowsOnRight = defaults?.bool(forKey: "appearance.arrowsOnRight") ?? false
    }

    func restoreDefaults() {
        style = .classic
        theme = .mint
        arrowsOnRight = false
    }
}
