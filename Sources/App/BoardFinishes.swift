import SwiftUI

/// Four adjacent clipped corners form one little diamond at each grid crossing.
struct GlassPane: View {
    let wall: Bool
    let variation: Int
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            let light = palette.scheme == .light
            let lead = light ? palette.primary.opacity(0.65) : palette.background
            let tint = palette.accent
            let bounds = CGRect(x: 0, y: 0, width: 100, height: 100)
            let pane = CutGlass().path(in: bounds)
            context.fill(Path(bounds), with: .color(palette.panel))
            context.fill(Path(bounds), with: .color(tint.opacity(0.58)))
            context.fill(pane, with: .color(wall ? (light ? palette.secondary : palette.background) : palette.tile))
            if !wall {
                let glow = variation.isMultiple(of: 2) ? 0.13 : 0.23
                context.fill(pane, with: .linearGradient(Gradient(colors: [tint.opacity(glow), .clear]),
                                                         startPoint: .zero, endPoint: CGPoint(x: 80, y: 100)))
            }
            let inner = CutGlass().path(in: bounds.insetBy(dx: 10, dy: 10))
            var rim = pane
            rim.addPath(inner)
            context.fill(rim, with: .linearGradient(Gradient(colors: [tint.opacity(0.42), tint.opacity(0.09)]),
                                                    startPoint: .zero, endPoint: CGPoint(x: 100, y: 100)),
                         style: FillStyle(eoFill: true))
            context.stroke(pane, with: .color(lead), lineWidth: 3)
            context.stroke(inner, with: .color(lead.opacity(0.62)), lineWidth: 1.4)
            for corner in 0..<4 {
                var facet = context
                facet.translateBy(x: 50, y: 50)
                facet.rotate(by: .degrees(Double(corner * 90)))
                var joins = Path()
                joins.addLines([CGPoint(x: -50, y: -50), CGPoint(x: -40, y: -40)])
                joins.move(to: CGPoint(x: -30, y: -50))
                joins.addLine(to: CGPoint(x: -24, y: -40))
                joins.move(to: CGPoint(x: -50, y: -30))
                joins.addLine(to: CGPoint(x: -40, y: -24))
                facet.stroke(joins, with: .color(lead), lineWidth: 1.6)
            }
            if wall {
                var bars = Path()
                for x in stride(from: -100, through: 100, by: 20) {
                    bars.move(to: CGPoint(x: x, y: 100))
                    bars.addLine(to: CGPoint(x: x + 100, y: 0))
                }
                context.clip(to: inner)
                context.stroke(bars, with: .color(light ? .white.opacity(0.23) : palette.secondary.opacity(0.4)), lineWidth: 6)
            }
        }
    }
}

struct CutGlass: Shape {
    func path(in rect: CGRect) -> Path {
        let dx = rect.width * 0.2, dy = rect.height * 0.2
        let l = rect.minX, r = rect.maxX, t = rect.minY, b = rect.maxY
        var path = Path()
        path.addLines([CGPoint(x: l + dx, y: t), CGPoint(x: r - dx, y: t),
                       CGPoint(x: r, y: t + dy), CGPoint(x: r, y: b - dy),
                       CGPoint(x: r - dx, y: b), CGPoint(x: l + dx, y: b),
                       CGPoint(x: l, y: b - dy), CGPoint(x: l, y: t + dy)])
        path.closeSubpath()
        return path
    }
}

struct GlassCrystal: View {
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            let jewel = Path { p in
                p.addLines([CGPoint(x: 50, y: 0), CGPoint(x: 98, y: 50),
                            CGPoint(x: 50, y: 100), CGPoint(x: 2, y: 50)])
                p.closeSubpath()
            }
            context.fill(jewel, with: .color(palette.crystalFill))
            context.clip(to: jewel)
            let upper = Path(CGRect(x: 0, y: 0, width: 100, height: 50))
            context.fill(upper, with: .color(.white.opacity(0.32)))
            context.fill(Path(CGRect(x: 50, y: 0, width: 50, height: 100)), with: .color(.black.opacity(0.17)))
            let inset = jewel.applying(CGAffineTransform(translationX: 28, y: 28).scaledBy(x: 0.44, y: 0.44))
            context.fill(inset, with: .color(palette.tile))
            context.stroke(inset, with: .color(palette.gold), lineWidth: 3)
            context.stroke(jewel, with: .color(palette.gold), lineWidth: 5)
        }
    }
}

/// A broad lower bevel keeps the keys readable even when the board is small.
struct Keycap: View {
    let color: Color
    let radius: CGFloat
    let depth: CGFloat
    @Environment(\.gamePalette) private var palette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let light = palette.scheme == .light
        ZStack {
            shape.fill(color)
                .overlay { shape.fill(.black.opacity(light ? 0.23 : 0.42)) }
            shape.fill(color)
                .overlay {
                    shape.fill(LinearGradient(colors: [.white.opacity(light ? 0.4 : 0.13), .clear, .black.opacity(0.055)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                    shape.strokeBorder(.white.opacity(light ? 0.85 : 0.17), lineWidth: max(0.5, depth * 0.18))
                }
                .padding(.bottom, depth)
                .padding(.horizontal, depth * 0.23)
        }
    }
}

struct KeySurface: View {
    let wall: Bool
    let cell: CGFloat
    @Environment(\.gamePalette) private var palette

    var body: some View {
        let radius = min(cell * 0.19, 17)
        if wall {
            let shape = RoundedRectangle(cornerRadius: radius)
            shape.fill(palette.background)
                .overlay {
                    shape.fill(.black.opacity(palette.scheme == .light ? 0.19 : 0.23))
                    shape.strokeBorder(.black.opacity(0.12), lineWidth: cell * 0.045)
                    VStack(spacing: cell * 0.064) {
                        ForEach(0..<3) { _ in
                            Capsule().fill(palette.primary.opacity(0.29))
                                .frame(width: cell * 0.48, height: cell * 0.055)
                        }
                    }
                }
        } else {
            Keycap(color: palette.tile, radius: radius, depth: cell * 0.105)
        }
    }
}
