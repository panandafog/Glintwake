import SwiftUI

struct PondWater: View {
    let cell: CGFloat
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            var waves = Path()
            let step = cell * 0.56
            guard step > 0 else { return }
            for row in 0..<Int(ceil(size.height / step)) {
                let y = step * (CGFloat(row) + 0.5)
                var x: CGFloat = row.isMultiple(of: 2) ? 0 : -step
                waves.move(to: CGPoint(x: x, y: y))
                while x < size.width {
                    waves.addCurve(to: CGPoint(x: x + 2 * step, y: y),
                                   control1: CGPoint(x: x + step * 0.66, y: y - 0.44 * step),
                                   control2: CGPoint(x: x + step * 1.33, y: y + 0.44 * step))
                    x += 2 * step
                }
            }
            context.stroke(waves, with: .color(palette.accent.opacity(0.14)), lineWidth: cell * 0.018)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct PondSurface: View {
    let wall: Bool
    let variation: Int
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            // Anchor the details to the cell, so moving or changing theme never rearranges them.
            if wall {
                if variation.isMultiple(of: 2) {
                    context.translateBy(x: 100, y: 0)
                    context.scaleBy(x: -1, y: 1)
                }
                stone(context, x: 41, y: 37, width: 68, height: 55, angle: -22)
                stone(context, x: 70, y: 68, width: 48, height: 39, angle: 32)
                stone(context, x: 27, y: 78, width: 28, height: 22, angle: 14)
                return
            }
            context.translateBy(x: 50, y: 50)
            context.rotate(by: .degrees(Double((variation * 137 + 33) % 360)))
            var pad = Path()
            pad.move(to: CGPoint(x: 14, y: 1))
            pad.addLine(to: CGPoint(x: 43, y: -11))
            pad.addCurve(to: CGPoint(x: -6, y: -44), control1: CGPoint(x: 36, y: -37), control2: CGPoint(x: 19, y: -46))
            pad.addCurve(to: CGPoint(x: -44, y: 7), control1: CGPoint(x: -34, y: -41), control2: CGPoint(x: -48, y: -23))
            pad.addCurve(to: CGPoint(x: 6, y: 44), control1: CGPoint(x: -40, y: 34), control2: CGPoint(x: -20, y: 47))
            pad.addCurve(to: CGPoint(x: 44, y: 9), control1: CGPoint(x: 26, y: 41), control2: CGPoint(x: 40, y: 28))
            pad.closeSubpath()
            context.fill(pad, with: .color(palette.tile))
            let ink = palette.accent
            context.fill(pad, with: .linearGradient(Gradient(colors: [ink.opacity(0.24), ink.opacity(0.055)]),
                                                    startPoint: CGPoint(x: -28, y: -28), endPoint: CGPoint(x: 28, y: 28)))
            context.stroke(pad, with: .color(ink.opacity(0.34)), lineWidth: 1.3)
            var veins = Path()
            for i in 1...6 {
                let angle = Double(i) * .pi / 3.5
                veins.move(to: CGPoint(x: 6, y: 0))
                veins.addQuadCurve(to: CGPoint(x: 39 * cos(angle), y: 39 * sin(angle)),
                                   control: CGPoint(x: 23 * cos(angle - 0.28), y: 23 * sin(angle - 0.28)))
            }
            context.stroke(veins, with: .color(ink.opacity(0.15)), lineWidth: 1.2)
            if variation.isMultiple(of: 3) {
                context.fill(Path(ellipseIn: CGRect(x: -34, y: -11, width: 8, height: 8)),
                             with: .color(.white.opacity(palette.scheme == .light ? 0.8 : 0.4)))
            }
        }
    }

    private func stone(_ canvas: GraphicsContext, x: CGFloat, y: CGFloat,
                       width: CGFloat, height: CGFloat, angle: Double) {
        var context = canvas
        context.translateBy(x: x, y: y)
        context.rotate(by: .degrees(angle))
        let rock = Path(ellipseIn: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
        let light = palette.scheme == .light
        context.fill(rock, with: .color(light ? palette.secondary : palette.background))
        context.fill(rock, with: .linearGradient(Gradient(colors: [palette.secondary.opacity(0.36), .black.opacity(0.12)]),
                                                 startPoint: CGPoint(x: 0, y: -height / 2), endPoint: CGPoint(x: 0, y: height / 2)))
        context.stroke(rock, with: .color(palette.panel), lineWidth: 2)
        context.fill(Path(ellipseIn: CGRect(x: -width * 0.24, y: -height * 0.34, width: width * 0.35, height: height * 0.13)),
                     with: .color(.white.opacity(0.22)))
    }
}

struct Lotus: View {
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            context.translateBy(x: 50, y: 80)
            for angle in [-66, 66, -33, 33, 0] {
                var petal = context
                petal.rotate(by: .degrees(Double(angle)))
                let length: CGFloat = angle == 0 ? 72 : abs(angle) == 33 ? 61 : 49
                var leaf = Path()
                leaf.move(to: .zero)
                leaf.addQuadCurve(to: CGPoint(x: 0, y: -length), control: CGPoint(x: -35, y: -length * 0.47))
                leaf.addQuadCurve(to: .zero, control: CGPoint(x: 35, y: -length * 0.47))
                petal.fill(leaf, with: .color(palette.crystalFill))
                petal.fill(leaf, with: .linearGradient(Gradient(colors: [.white.opacity(0.4), .clear]),
                                                       startPoint: CGPoint(x: 0, y: -length), endPoint: .zero))
                petal.stroke(leaf, with: .color(palette.scheme == .light ? palette.gold : palette.tile), lineWidth: 3.5)
            }
        }
    }
}

struct PondFrog: View {
    let dead: Bool
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            let skin = dead ? palette.coral : palette.accent
            func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                context.fill(Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)), with: .color(color))
            }
            oval(50, 57, 98, 68, skin)
            for x: CGFloat in [24, 76] {
                oval(x, 32, 44, 44, skin)
                oval(x, 32, 29, 29, .white)
                if dead {
                    var cross = Path()
                    for dx: CGFloat in [-7, 7] {
                        cross.move(to: CGPoint(x: x - dx, y: 25))
                        cross.addLine(to: CGPoint(x: x + dx, y: 39))
                    }
                    context.stroke(cross, with: .color(.black), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                } else {
                    oval(x, 33, 17, 19, .black)
                    oval(x + 3, 29, 5, 5, .white)
                    oval(x, 60, 14, 8, palette.coral.opacity(0.72))
                }
            }
            var smile = Path()
            smile.move(to: CGPoint(x: 36, y: 62))
            smile.addQuadCurve(to: CGPoint(x: 64, y: 62), control: CGPoint(x: 50, y: dead ? 54 : 76))
            context.stroke(smile, with: .color(palette.background), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
    }
}
