import SwiftUI

/// Reused by the live board and the style swatches in Appearance.
struct BoardTile: View {
    let style: BoardStyle
    let kind: Tile
    let cell: CGFloat
    var gem = false
    var exit = false
    var open = false
    var occupied = false
    var variation = 0
    @Environment(\.gamePalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            surface
            if kind == .stop { stopRing.offset(y: style == .keycaps ? -cell * 0.04 : 0) }
            if kind == .hazard { hazard }
            if exit { gate.offset(y: style == .keycaps ? -cell * 0.04 : 0) }
            if gem {
                BoardCrystal(style: style, cell: cell)
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .animation(reduceMotion || style == .classic ? nil : .easeOut(duration: 0.17), value: gem)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.23), value: open)
    }

    @ViewBuilder private var surface: some View {
        let wall = kind == .wall
        let light = palette.scheme == .light
        let shape = RoundedRectangle(cornerRadius: min(cell * 0.17, 16))
        switch style {
        case .classic:
            let wallInk = light ? palette.secondary.opacity(0.23) : palette.background.opacity(0.8)
            RoundedRectangle(cornerRadius: min(8, cell * 0.19))
                .fill(wall ? wallInk : palette.tile)
            if wall {
                Capsule().fill(palette.primary.opacity(light ? 0.40 : 0.10))
                    .frame(width: cell * 0.28, height: min(3, cell * 0.08))
            }
        case .prism:
            if wall {
                shape.fill(light ? palette.panel : palette.background)
                    .overlay {
                        Stripes().stroke(palette.secondary.opacity(light ? 0.35 : 0.18), lineWidth: cell * 0.026)
                            .clipShape(shape)
                    }
            } else {
                shape.fill(LinearGradient(colors: [palette.accent.opacity(0.09), .clear],
                                          startPoint: .topLeading, endPoint: .bottomTrailing))
                    .background(palette.tile, in: shape)
                    .overlay { shape.strokeBorder(palette.primary.opacity(0.07), lineWidth: 1) }
            }
        case .orbit:
            if wall {
                Circle().fill(palette.background)
                    .overlay { Stripes().stroke(palette.secondary.opacity(0.38), lineWidth: cell * 0.03).clipShape(Circle()) }
                    .padding(cell * 0.08)
            } else {
                Circle().fill(palette.tile)
                    .overlay { Circle().strokeBorder(palette.accent.opacity(0.22), lineWidth: 1) }
                    .padding(cell * 0.018)
                if !gem && !exit && kind == .floor {
                    Circle().fill(palette.secondary.opacity(0.38)).frame(width: cell * 0.066)
                }
            }
        case .blueprint:
            Rectangle().fill(wall ? palette.panel : palette.tile)
                .overlay {
                    if wall {
                        Stripes().stroke(palette.primary.opacity(0.48), lineWidth: cell * 0.028)
                    }
                }
                .overlay { Rectangle().strokeBorder(palette.primary.opacity(0.22), lineWidth: 0.6) }
        case .arcade:
            ArcadeSurface(wall: wall)
        case .pond:
            PondSurface(wall: wall, variation: variation)
        case .glass:
            GlassPane(wall: wall, variation: variation)
        case .keycaps:
            KeySurface(wall: wall, cell: cell)
        }
    }

    @ViewBuilder private var stopRing: some View {
        let large = style != .classic && (exit || gem || occupied)
        if style == .arcade {
            let size = cell * (large ? 0.83 : 0.48)
            ArcadeSprite(sprite: .stop, ink: palette.accent.opacity(occupied ? 0.60 : 1))
                .frame(width: size, height: size)
        } else {
            let size = cell * (large ? 0.75 : 0.48)
            Circle().stroke(palette.accent.opacity(0.80), lineWidth: min(3, cell * 0.045))
                .frame(width: size, height: size)
            if style == .pond || style == .glass {
                Circle().stroke(palette.accent.opacity(0.5), lineWidth: cell * 0.017)
                    .frame(width: size + cell * 0.09, height: size + cell * 0.09)
            }
            if !large {
                Circle().fill(palette.accent.opacity(0.15)).frame(width: cell * 0.28)
            }
        }
    }

    @ViewBuilder private var hazard: some View {
        if style == .arcade {
            ArcadeSprite(sprite: .skull, ink: palette.coral).frame(width: cell * 0.56, height: cell * 0.56)
        } else if style == .keycaps {
            Circle().fill(palette.coral).frame(width: cell * 0.48, height: cell * 0.48)
                .overlay {
                    Image(systemName: "exclamationmark")
                        .font(.system(size: cell * 0.29, weight: .heavy)).foregroundStyle(palette.background)
                }
                .offset(y: -cell * 0.04)
        } else if style == .blueprint {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: cell * 0.43, weight: .semibold)).foregroundStyle(palette.coral)
        } else {
            Image(systemName: style == .orbit ? "sun.max.fill" : "burst.fill")
                .font(.system(size: cell * (style == .classic ? 0.40 : 0.48), weight: .medium))
                .foregroundStyle(palette.coral)
            if style == .prism || style == .pond || style == .glass {
                Circle().fill(palette.tile).frame(width: cell * 0.14)
            }
        }
    }

    @ViewBuilder private var gate: some View {
        let ink = open ? palette.accent : palette.secondary
        if style == .arcade {
            let badge = occupied && !open
            let size = cell * (badge ? 0.28 : 0.50)
            if !occupied || !open {
                ArcadeSprite(sprite: open ? .exit : .lock, ink: ink)
                    .frame(width: size, height: size)
                    .offset(x: badge ? cell * 0.3 : 0, y: badge ? -cell * 0.3 : 0)
            }
            if open {
                Rectangle().strokeBorder(ink, lineWidth: cell * 0.04)
            }
        } else if style == .classic {
            Image(systemName: "arrow.down.right.and.arrow.up.left")
                .font(.system(size: cell * 0.36, weight: .medium)).foregroundStyle(ink)
            RoundedRectangle(cornerRadius: min(7, cell * 0.13))
                .stroke(open ? ink : ink.opacity(0.45), lineWidth: min(1.5, cell * 0.04))
                .padding(min(5, cell * 0.10))
        } else {
            if open {
                RoundedRectangle(cornerRadius: min(cell * 0.16, style.keyRadius))
                    .fill(ink.opacity(0.13)).overlay {
                        RoundedRectangle(cornerRadius: min(cell * 0.16, style.keyRadius))
                            .strokeBorder(ink, lineWidth: cell * 0.032)
                    }
            }
            if occupied && !open {
                Image(systemName: "lock.fill")
                    .font(.system(size: cell * 0.20))
                    .foregroundStyle(ink)
                    .padding(cell * 0.05)
                    .background(palette.tile, in: Circle())
                    .offset(x: cell * 0.29, y: -cell * 0.29)
            } else {
                Image(systemName: open ? "rectangle.portrait.and.arrow.right" : "lock")
                    .font(.system(size: cell * 0.34, weight: .semibold))
                    .foregroundStyle(ink)
                    .contentTransition(.opacity)
            }
        }
    }
}

struct BoardCrystal: View {
    let style: BoardStyle
    let cell: CGFloat
    @Environment(\.gamePalette) private var palette

    var body: some View {
        switch style {
        case .classic:
            Image(systemName: "diamond.fill").font(.system(size: cell * 0.31))
                .foregroundStyle(palette.gold).shadow(color: palette.gold.opacity(0.22), radius: 8)
        case .prism:
            FacetedCrystal(ink: palette.gold, fill: palette.crystalFill, light: palette.scheme == .light)
                .frame(width: cell * 0.41, height: cell * 0.49)
                .shadow(color: palette.gold.opacity(0.26), radius: cell * 0.12)
        case .orbit:
            Image(systemName: "diamond.fill").font(.system(size: cell * 0.35))
                .foregroundStyle(palette.gold)
                .shadow(color: palette.gold.opacity(0.45), radius: cell * 0.12)
            Ellipse().stroke(palette.gold, lineWidth: max(1, cell * 0.022))
                .frame(width: cell * 0.56, height: cell * 0.20).rotationEffect(.degrees(-26))
        case .blueprint:
            Image(systemName: "diamond").font(.system(size: cell * 0.41, weight: .bold)).foregroundStyle(palette.gold)
            Image(systemName: "diamond.fill").font(.system(size: cell * 0.19)).foregroundStyle(palette.gold)
        case .arcade:
            ArcadeSprite(sprite: .gem, ink: palette.gold).frame(width: cell * 0.47, height: cell * 0.47)
        case .pond:
            Lotus().frame(width: cell * 0.64, height: cell * 0.64)
        case .glass:
            GlassCrystal().frame(width: cell * 0.40, height: cell * 0.58)
        case .keycaps:
            let gem = RoundedRectangle(cornerRadius: cell * 0.07)
            gem.fill(palette.crystalFill)
                .overlay {
                    gem.fill(LinearGradient(colors: [.white.opacity(0.4), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
                    gem.strokeBorder(palette.gold, lineWidth: cell * 0.025)
                }
                .frame(width: cell * 0.37, height: cell * 0.37)
                .rotationEffect(.degrees(45))
                .offset(y: -cell * 0.04)
        }
    }
}

struct Traveller: View {
    let style: BoardStyle
    let cell: CGFloat
    var dead = false
    @Environment(\.gamePalette) private var palette

    var body: some View {
        let ink = dead ? palette.coral : palette.accent
        let diameter = cell * (style == .prism || style == .pond || style == .arcade ? 0.58 : 0.53)
        ZStack {
            switch style {
            case .pond:
                PondFrog(dead: dead)
            case .arcade where !dead:
                ArcadeSprite(sprite: .player, ink: ink)
            case .arcade, .blueprint:
                RoundedRectangle(cornerRadius: cell * 0.08).fill(ink)
            case .glass:
                CutGlass().fill(ink)
                CutGlass().stroke(palette.tile, lineWidth: cell * 0.02).padding(cell * 0.045)
            case .keycaps:
                Circle().fill(ink)
                    .overlay { Circle().fill(LinearGradient(colors: [.white.opacity(0.4), .clear], startPoint: .top, endPoint: .center)) }
                    .shadow(color: .black.opacity(0.26), radius: cell * 0.02, y: cell * 0.045)
            case .classic, .prism, .orbit:
                Circle().fill(ink)
                    .shadow(color: ink.opacity(0.34), radius: cell * 0.19)
                if style == .prism {
                    Circle().fill(LinearGradient(colors: [.white.opacity(0.32), .clear],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                if style == .orbit {
                    Circle().stroke(ink, lineWidth: max(1, cell * 0.019)).padding(-cell * 0.06)
                }
            }
            if style != .pond && (style != .arcade || dead) {
                Image(systemName: dead ? "xmark" : "sparkle")
                    .font(.system(size: diameter * 0.53, weight: .bold)).foregroundStyle(palette.background)
            }
        }
        .frame(width: diameter, height: diameter)
        .offset(y: style == .keycaps ? -cell * 0.045 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct Stripes: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for i in 1...13 {
            let t = CGFloat(i) / 7
            path.move(to: CGPoint(x: rect.width * max(0, t - 1), y: rect.height * min(t, 1)))
            path.addLine(to: CGPoint(x: rect.width * min(t, 1), y: rect.height * max(0, t - 1)))
        }
        return path
    }
}

private struct FacetedCrystal: View {
    let ink: Color
    let fill: Color
    let light: Bool

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            let top = CGPoint(x: w / 2, y: 0), bottom = CGPoint(x: w / 2, y: h)
            let left = CGPoint(x: 0, y: h * 0.43), right = CGPoint(x: w, y: h * 0.43)
            let a = CGPoint(x: w * 0.31, y: left.y), b = CGPoint(x: w * 0.69, y: left.y)
            var crystal = Path()
            crystal.addLines([top, right, bottom, left, top])
            context.fill(crystal, with: .color(fill))
            for (points, color) in [([top, left, a], Color.white.opacity(0.53)),
                                    ([top, a, b], Color.white.opacity(0.24)),
                                    ([a, b, bottom], Color.white.opacity(0.15)),
                                    ([b, right, bottom], Color.black.opacity(0.19)),
                                    ([left, a, bottom], Color.black.opacity(0.08))] {
                var facet = Path()
                facet.addLines(points)
                context.fill(facet, with: .color(color))
            }
            if light { context.stroke(crystal, with: .color(ink), lineWidth: w * 0.045) }
        }
    }
}
