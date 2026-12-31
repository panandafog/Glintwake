#if os(iOS) || BOARD_ICON_RENDERER
import SwiftUI

/// iOS chooses the appearance of an icon. Only the board and palette identify it.
struct BoardIcon: Equatable {
    let style: BoardStyle
    let theme: GameTheme

    static let primary = BoardIcon(style: .classic, theme: .mint)

    var alternateName: String? {
        self == .primary ? nil : "Glint-\(style.rawValue)-\(theme.rawValue)"
    }
}

/// Both the settings preview and the offline asset generator draw this mark.
/// The two-by-two board keeps the pieces readable at Home Screen sizes.
struct BoardIconArt: View {
    enum Variant: String, CaseIterable { case standard, dark, tinted }

    let icon: BoardIcon
    var variant: Variant = .standard
    private var style: BoardStyle { icon.style }
    private var colors: Palette {
        if variant == .tinted {
            return Palette(.dark, background: 0x080808, panel: 0x262626, tile: 0x393939,
                           primary: 0xFFFFFF, secondary: 0x838383, accent: 0xFFFFFF, gold: 0xECECEC, coral: 0x929292)
        }
        return icon.theme.palette(for: variant == .dark || icon == .primary ? .dark : .light)
    }

    var body: some View {
        let palette = colors
        ZStack {
            if variant != .dark {
                if palette.scheme == .light {
                    palette.panel
                    palette.accent.opacity(0.10)
                } else {
                    palette.background
                }
            }
            if style == .classic {
                classic(palette)
            } else {
                board(palette)
            }
        }
        .frame(width: 128, height: 128)
        .environment(\.gamePalette, palette)
    }

    private func classic(_ palette: Palette) -> some View {
        Canvas { context, _ in
            // Same four-by-four layout as Scripts/render-icon.swift.
            context.scaleBy(x: 0.125, y: 0.125)
            for row in 0..<4 {
                for column in 0..<4 {
                    let tile = CGRect(x: 138 + column * 190, y: 138 + row * 190, width: 178, height: 178)
                    context.fill(Path(roundedRect: tile, cornerRadius: 28), with: .color(palette.tile))
                }
            }
            var path = Path()
            path.addLines([CGPoint(x: 227, y: 797), CGPoint(x: 607, y: 797), CGPoint(x: 607, y: 417)])
            context.stroke(path, with: .color(palette.accent.opacity(0.5)),
                           style: StrokeStyle(lineWidth: 28, lineCap: .round, lineJoin: .round))
            context.stroke(Path(ellipseIn: CGRect(x: 565, y: 755, width: 84, height: 84)),
                           with: .color(palette.accent), lineWidth: 10)
            context.fill(rhombus(width: 86, height: 116, x: 417, y: 797), with: .color(palette.gold))
            context.fill(Path(ellipseIn: CGRect(x: 539, y: 349, width: 136, height: 136)), with: .color(palette.accent))
            context.fill(spark(x: 607, y: 417, radius: 44), with: .color(palette.background))
        }
    }

    private func board(_ palette: Palette) -> some View {
        let side: CGFloat = style == .glass || style == .blueprint ? 50 : 46
        return ZStack {
            ForEach(0..<4) { index in
                BoardTile(style: style, kind: index == 0 ? .wall : .floor, cell: side,
                          occupied: index == 1, variation: index)
                    .brightness(index == 0 && palette.scheme == .dark ? 0.10 : 0)
                    .frame(width: side, height: side)
                    .position(x: index.isMultiple(of: 2) ? 39 : 89, y: index < 2 ? 39 : 89)
            }
            Canvas { context, _ in
                var line = Path()
                line.addLines([CGPoint(x: 39, y: 89), CGPoint(x: 89, y: 89), CGPoint(x: 89, y: 39)])
                context.stroke(line, with: .color(palette.accent.opacity(0.55)),
                               style: StrokeStyle(lineWidth: 5, lineJoin: style == .arcade ? .miter : .round))
                if style != .arcade {
                    let ring = Path(ellipseIn: CGRect(x: 80, y: 80, width: 18, height: 18))
                    context.stroke(ring, with: .color(palette.accent), lineWidth: 3)
                }
                if style == .orbit || style == .blueprint {
                    let gem = rhombus(width: 22, height: 25, x: 39, y: 89)
                    context.fill(gem, with: .color(palette.crystalFill))
                    context.stroke(gem, with: .color(palette.gold), lineWidth: 2)
                    if style == .orbit {
                        context.translateBy(x: 39, y: 89)
                        context.rotate(by: .degrees(-26))
                        context.stroke(Path(ellipseIn: CGRect(x: -18, y: -6, width: 36, height: 12)),
                                       with: .color(palette.gold), lineWidth: 2)
                    }
                }
            }
            if style == .arcade {
                ArcadeSprite(sprite: .stop, ink: palette.accent).frame(width: 22, height: 22).position(x: 89, y: 89)
            }
            if style != .blueprint && style != .orbit {
                BoardCrystal(style: style, cell: 56).frame(width: 40, height: 40).position(x: 39, y: 89)
            }
            player(palette).frame(width: 34, height: 34).position(x: 89, y: 39)
        }
    }

    @ViewBuilder private func player(_ palette: Palette) -> some View {
        switch style {
        case .arcade: ArcadeSprite(sprite: .player, ink: palette.accent)
        case .pond: PondFrog(dead: false)
        default:
            Canvas { context, size in
                let rect = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
                let piece: Path = switch style {
                case .blueprint: Path(roundedRect: rect, cornerRadius: 4)
                case .glass: CutGlass().path(in: rect)
                default: Path(ellipseIn: rect)
                }
                context.fill(piece, with: .color(palette.accent))
                context.fill(spark(x: 17, y: 17, radius: 11), with: .color(palette.background))
            }
        }
    }

    private func spark(x: CGFloat, y: CGFloat, radius: CGFloat) -> Path {
        Path { path in
            path.addLines((0..<8).map { index in
                let angle = CGFloat(index) * .pi / 4
                let r = index.isMultiple(of: 2) ? radius : radius * 0.28
                return CGPoint(x: x + cos(angle) * r, y: y + sin(angle) * r)
            })
            path.closeSubpath()
        }
    }

    private func rhombus(width: CGFloat, height: CGFloat, x: CGFloat, y: CGFloat) -> Path {
        Path { path in
            path.addLines([CGPoint(x: x, y: y - height / 2), CGPoint(x: x + width / 2, y: y),
                           CGPoint(x: x, y: y + height / 2), CGPoint(x: x - width / 2, y: y)])
            path.closeSubpath()
        }
    }
}
#endif
