import SwiftUI

struct RouteProgress: View {
    @ObservedObject var game: GameStore
    @Environment(Appearance.self) private var appearance
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.gamePalette) private var palette
    private var remaining: Int { max(0, game.level.par - game.moves) }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 5) {
                Text(moveLabel)
                    .font(.system(size: 16, weight: .semibold, design: appearance.style.fontDesign))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityIdentifier("moves")
                Spacer(minLength: 0)
                crystalStatus.accessibilityIdentifier("crystals")
            }
            HStack(spacing: 4) {
                ForEach(0..<game.level.par, id: \.self) { index in
                    Capsule().fill(index < (game.finished ? game.moves : remaining)
                                   ? progressColor : palette.secondary.opacity(0.22))
                }
            }
            .frame(height: 4).accessibilityHidden(true)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: remaining)
        }
        .padding(.horizontal, 3).frame(height: 36)
    }

    private var moveLabel: String {
        if game.finished { return "Game.MovesUsed".localized(game.moves, game.level.par) }
        switch remaining {
        case 1: return "Game.LastMove".localized
        case 2...4: return "Game.FewMoves".localized(remaining)
        default: return "Game.ManyMoves".localized(remaining)
        }
    }

    private var progressColor: Color {
        if game.finished { return game.won ? palette.accent : palette.coral }
        return remaining <= 2 ? palette.gold : palette.accent
    }

    @ViewBuilder private func token(collected: Bool) -> some View {
        switch appearance.style {
        case .arcade, .pond, .glass, .keycaps:
            BoardCrystal(style: appearance.style, cell: 26)
                .frame(width: 16, height: 16)
                .saturation(collected ? 1 : 0)
                .opacity(collected ? 1 : 0.42)
        default:
            Image(systemName: collected ? "diamond.fill" : "diamond")
        }
    }

    @ViewBuilder private var crystalStatus: some View {
        let total = game.level.gems.count
        let count = game.position.collected
        if count == total && !game.finished {
            Label("Cell.ExitOpen".localized, systemImage: "rectangle.portrait.and.arrow.right")
                .font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.75)
                .foregroundStyle(palette.accent)
        } else {
            HStack(spacing: 6) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 3) {
                        ForEach(0..<total, id: \.self) { i in
                            token(collected: i < count)
                        }
                    }.fixedSize()
                    token(collected: true)
                }
                .font(.system(size: 11, weight: .medium))
                Text("\(count)/\(total)").font(.system(size: 14, weight: .semibold, design: .monospaced))
            }
            .foregroundStyle(palette.gold)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Game.Crystals".localized(count, total))
        }
    }
}
