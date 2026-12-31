import SwiftUI

/// Keep the outgoing message intact while Undo or Next changes the live session.
struct LevelResult {
    enum Kind { case victory, exhausted, trap }
    let kind: Kind
    let detail: String

    @MainActor init?(_ game: GameStore, classic: Bool) {
        guard !game.isAnimating else { return nil }
        switch game.outcome {
        case .playing: return nil
        case .won:
            kind = .victory
            detail = classic ? "Result.Perfect".localized(game.moves)
                : "Result.SolvedCount".localized(game.difficulty.titleKey.localized, game.count(game.difficulty))
        case .exhausted:
            kind = .exhausted
            detail = "Result.Budget".localized(game.level.par)
        case .hazard:
            kind = .trap
            detail = "Result.Undo".localized
        }
    }

    var title: String {
        switch kind {
        case .victory: "Result.Victory".localized
        case .exhausted: "Result.Exhausted".localized
        case .trap: "Result.Defeat".localized
        }
    }

    var identifier: String {
        switch kind {
        case .victory: "victory"
        case .exhausted: "exhausted"
        case .trap: "defeat"
        }
    }
}

struct ResultCard: View {
    let result: LevelResult
    let style: BoardStyle
    let progress: Double
    let primaryAction: () -> Void
    let undo: () -> Void
    let restart: () -> Void

    @Environment(\.gamePalette) private var palette
    private var won: Bool { result.kind == .victory }
    private var tint: Color {
        switch result.kind {
        case .victory: palette.accent
        case .exhausted: palette.gold
        case .trap: palette.coral
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: style.frameRadius, style: .continuous)
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                ResultMark(kind: result.kind, tint: tint, gold: palette.gold, progress: progress)
                    .frame(width: 56, height: 56)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.title)
                        .font(.system(size: 19, weight: .bold, design: style.fontDesign))
                        .foregroundStyle(tint)
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .accessibilityIdentifier(result.identifier)
                        .accessibilityAddTraits(.isHeader)
                    Text(result.detail)
                        .font(.system(size: 13))
                        .foregroundStyle(palette.primary.opacity(0.82))
                        .lineLimit(2).minimumScaleFactor(0.85)
                        .accessibilityIdentifier("result-detail")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: .infinity)
            .padding(.bottom, 6)

            Button(action: primaryAction) {
                Label(won ? "Button.NextRoute".localized : "Button.Restart".localized,
                      systemImage: won ? "arrow.right" : "arrow.counterclockwise")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .foregroundStyle(palette.background)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(palette.accent, in: RoundedRectangle(cornerRadius: style.keyRadius))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("result-action")
            if style != .classic {
                HStack(spacing: 8) {
                    secondaryButton("Button.Undo", icon: "arrow.uturn.backward", id: "undo", action: undo)
                    if won {
                        secondaryButton("Button.Restart", icon: "arrow.counterclockwise", id: "restart", action: restart)
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, style == .classic ? 14 : 4)
        .background {
            shape.fill(palette.panel)
            shape.fill(RadialGradient(colors: [tint.opacity(0.12), .clear],
                                      center: UnitPoint(x: 0.13, y: 0.22), startRadius: 0, endRadius: 175))
            shape.strokeBorder(tint.opacity(0.24), lineWidth: 1)
        }
    }

    private func secondaryButton(_ title: String, icon: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title.localized, systemImage: icon)
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1).minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).foregroundStyle(palette.accent)
        .accessibilityIdentifier(id)
    }
}

/// One short stroke animation local to the result. No timers run on a settled card.
private struct ResultMark: View, Animatable {
    let kind: LevelResult.Kind
    let tint: Color
    let gold: Color
    var progress: Double
    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 64, y: size.height / 64)
            context.translateBy(x: 32, y: 32)
            let ring = ease(0.05, 0.74)
            let stroke = ease(0.26, 0.80)
            let pulse = sin(.pi * ease(0.12, 1))
            let scale = 0.82 + 0.18 * ring + 0.06 * pulse
            context.scaleBy(x: scale, y: scale)
            let circle = Path(ellipseIn: CGRect(x: -23, y: -23, width: 46, height: 46))
            context.fill(circle, with: .color(tint.opacity(0.12)))
            context.stroke(circle, with: .color(tint.opacity(0.22)), lineWidth: 2)
            var arc = Path()
            arc.addArc(center: .zero, radius: 23, startAngle: .degrees(-90),
                       endAngle: .degrees(-90 + 360 * ring), clockwise: false)
            context.stroke(arc, with: .color(tint),
                           style: StrokeStyle(lineWidth: 2.4, lineCap: .round, dash: kind == .exhausted ? [12, 6] : []))
            var symbol = Path()
            switch kind {
            case .victory:
                symbol.addLines([CGPoint(x: -10, y: 0), CGPoint(x: -3, y: 7), CGPoint(x: 11, y: -8)])
                let sparkle = ease(0.35, 0.77) + 0.5 * sin(.pi * ease(0.44, 1))
                for (x, y, radius) in [(19.0, -19.0, 6.5), (-22.0, 14.0, 4.5), (28.0, -6.0, 2.5)] {
                    let r = radius * sparkle
                    var star = Path()
                    star.move(to: CGPoint(x: x, y: y - r))
                    for (dx, dy) in [(1.0, 0.0), (0.0, 1.0), (-1.0, 0.0), (0.0, -1.0)] {
                        star.addQuadCurve(to: CGPoint(x: x + dx * r, y: y + dy * r), control: CGPoint(x: x, y: y))
                    }
                    context.fill(star, with: .color(gold))
                }
            case .exhausted:
                let tip = 4 - 7 * (1 - stroke)
                symbol.move(to: CGPoint(x: 11, y: -10))
                symbol.addLine(to: CGPoint(x: 11, y: 10))
                symbol.addLines([CGPoint(x: -12, y: 0), CGPoint(x: tip, y: 0)])
                symbol.addLines([CGPoint(x: tip - 6, y: -6), CGPoint(x: tip, y: 0), CGPoint(x: tip - 6, y: 6)])
            case .trap:
                symbol.addLines([CGPoint(x: 0, y: -10), CGPoint(x: 0, y: 2)])
                let r = 2.6 * stroke
                context.fill(Path(ellipseIn: CGRect(x: -r, y: 10 - r, width: 2 * r, height: 2 * r)), with: .color(tint))
                for _ in 0..<8 {
                    var ray = Path()
                    ray.addLines([CGPoint(x: 26, y: 0), CGPoint(x: 26 + 4 * pulse, y: 0)])
                    context.stroke(ray, with: .color(tint.opacity(pulse)), lineWidth: 2)
                    context.rotate(by: .degrees(45))
                }
            }
            context.stroke(symbol.trimmedPath(from: 0, to: stroke), with: .color(tint),
                           style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
        }
    }

    private func ease(_ start: Double, _ end: Double) -> Double {
        let t = min(1, max(0, (progress - start) / (end - start)))
        return 1 - (1 - t) * (1 - t)
    }
}
