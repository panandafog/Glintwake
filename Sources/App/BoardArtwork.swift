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
    @Environment(Appearance.self) private var appearance
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var palette: Palette { appearance.palette }

    var body: some View {
        ZStack {
            surface
            if kind == .stop { stopRing }
            if kind == .hazard { hazard }
            if exit { gate }
            if gem {
                crystal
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
        }
    }

    private var stopRing: some View {
        let large = style != .classic && (exit || gem || occupied)
        let size = cell * (large ? 0.75 : 0.48)
        return ZStack {
            Circle().stroke(palette.accent.opacity(0.80), lineWidth: min(3, cell * 0.045))
                .frame(width: size, height: size)
            if !large {
                Circle().fill(palette.accent.opacity(0.15)).frame(width: cell * 0.28)
            }
        }
    }

    @ViewBuilder private var hazard: some View {
        if style == .blueprint {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: cell * 0.43, weight: .semibold)).foregroundStyle(palette.coral)
        } else {
            Image(systemName: style == .orbit ? "sun.max.fill" : "burst.fill")
                .font(.system(size: cell * (style == .classic ? 0.40 : 0.48), weight: .medium))
                .foregroundStyle(palette.coral)
            if style == .prism {
                Circle().fill(palette.tile).frame(width: cell * 0.14)
            }
        }
    }

    @ViewBuilder private var gate: some View {
        let ink = open ? palette.accent : palette.secondary
        if style == .classic {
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

    @ViewBuilder private var crystal: some View {
        switch style {
        case .classic:
            Image(systemName: "diamond.fill").font(.system(size: cell * 0.31))
                .foregroundStyle(palette.gold).shadow(color: palette.gold.opacity(0.22), radius: 8)
        case .prism:
            FacetedCrystal(ink: palette.gold, light: palette.scheme == .light)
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
        }
    }
}

struct Traveller: View {
    let style: BoardStyle
    let cell: CGFloat
    var dead = false
    @Environment(Appearance.self) private var appearance

    var body: some View {
        let palette = appearance.palette
        let ink = dead ? palette.coral : palette.accent
        let diameter = cell * (style == .prism ? 0.58 : 0.53)
        ZStack {
            if style == .blueprint {
                RoundedRectangle(cornerRadius: cell * 0.08).fill(ink)
            } else {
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
            Image(systemName: dead ? "xmark" : "sparkle")
                .font(.system(size: diameter * 0.53, weight: .bold)).foregroundStyle(palette.background)
        }
        .frame(width: diameter, height: diameter)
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
    let light: Bool

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            let top = CGPoint(x: w / 2, y: 0), bottom = CGPoint(x: w / 2, y: h)
            let left = CGPoint(x: 0, y: h * 0.43), right = CGPoint(x: w, y: h * 0.43)
            let a = CGPoint(x: w * 0.31, y: left.y), b = CGPoint(x: w * 0.69, y: left.y)
            var crystal = Path()
            crystal.addLines([top, right, bottom, left, top])
            context.fill(crystal, with: .color(light ? Color(red: 1, green: 0.71, blue: 0.17) : ink))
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
