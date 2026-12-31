import SwiftUI

struct BoardView: View {
    @ObservedObject var game: GameStore
    @Environment(Appearance.self) private var appearance
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.gamePalette) private var palette
    private var style: BoardStyle { appearance.style }

    // The generator surrounds the board with walls. Keep all logical coordinates
    // intact, and fall back to the full grid for saves with a playable edge.
    private var inset: Int {
        guard style != .classic, game.level.size > 2 else { return 0 }
        let last = game.level.size - 1
        let borderIsWall = (0...last).allSatisfy { i in
            game.level.tile(at: Point(x: i, y: 0)) == .wall &&
            game.level.tile(at: Point(x: i, y: last)) == .wall &&
            game.level.tile(at: Point(x: 0, y: i)) == .wall &&
            game.level.tile(at: Point(x: last, y: i)) == .wall
        }
        return borderIsWall ? 1 : 0
    }

    var body: some View {
        let border = inset
        let side = game.level.size - 2 * border
        let frame = RoundedRectangle(cornerRadius: style.frameRadius)
        GeometryReader { geometry in
            let cell = geometry.size.width / CGFloat(side)
            let gap = style.gap(for: cell)
            ZStack(alignment: .topLeading) {
                if style == .orbit { orbitGrid(side: side, cell: cell) }
                if style == .pond { PondWater(cell: cell) }
                ForEach(0..<(side * side), id: \.self) { index in
                    let p = Point(x: index % side + border, y: index / side + border)
                    tile(p, cell: cell, border: border)
                        .frame(width: cell - gap, height: cell - gap)
                        .position(center(p, cell: cell, border: border))
                }
                if game.trail.count > 1 && !reduceMotion {
                    route(game.trail, cell: cell, border: border)
                        .stroke(palette.accent.opacity(style == .classic ? 0.18 : 0.38),
                                style: StrokeStyle(lineWidth: 3, lineCap: style == .arcade ? .square : .round, dash: [2, 6]))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if let hint = game.hint {
                    let path = Rules.move(game.position, in: game.level, action: hint).path
                    route([game.position.point] + path, cell: cell, border: border)
                        .stroke(palette.gold.opacity(0.9), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [5, 5]))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                Traveller(style: style, cell: cell, dead: game.position.dead)
                    .position(center(game.position.point, cell: cell, border: border))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: game.position.point)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 16).onEnded { value in
                if let direction = Direction.from(dx: value.translation.width, dy: value.translation.height) {
                    game.move(direction)
                }
            })
        }
        .aspectRatio(1, contentMode: .fit)
        .padding(style == .blueprint || style == .arcade || style == .glass ? 6 : 9)
        .background(palette.panel, in: frame)
        .overlay(frame.strokeBorder(palette.accent.opacity(style == .classic ? 0.09 : 0.28), lineWidth: 1))
        .accessibilityIdentifier("board")
    }

    private func center(_ p: Point, cell: CGFloat, border: Int) -> CGPoint {
        CGPoint(x: (CGFloat(p.x - border) + 0.5) * cell, y: (CGFloat(p.y - border) + 0.5) * cell)
    }

    private func route(_ points: [Point], cell: CGFloat, border: Int) -> Path {
        Path { path in
            // Every slide is straight. Leave the symbols on the two end cells unobscured.
            guard let first = points.first, let last = points.last, first != last else { return }
            let a = center(first, cell: cell, border: border)
            let b = center(last, cell: cell, border: border)
            let length = hypot(b.x - a.x, b.y - a.y)
            guard length > 0 else { return }
            let dx = (b.x - a.x) / length, dy = (b.y - a.y) / length
            let start = first == game.level.exit || game.level.tile(at: first) == .stop ? cell * 0.30 : 0
            let end = last == game.position.point ? 0 : cell * 0.25
            path.move(to: CGPoint(x: a.x + dx * start, y: a.y + dy * start))
            path.addLine(to: CGPoint(x: b.x - dx * end, y: b.y - dy * end))
        }
    }

    private func orbitGrid(side: Int, cell: CGFloat) -> some View {
        Path { path in
            let end = cell * (CGFloat(side) - 0.5)
            for index in 0..<side {
                let p = cell * (CGFloat(index) + 0.5)
                path.move(to: CGPoint(x: cell / 2, y: p))
                path.addLine(to: CGPoint(x: end, y: p))
                path.move(to: CGPoint(x: p, y: cell / 2))
                path.addLine(to: CGPoint(x: p, y: end))
            }
        }.stroke(palette.accent.opacity(0.2), lineWidth: 1).accessibilityHidden(true)
    }

    private func tile(_ p: Point, cell: CGFloat, border: Int) -> some View {
        let kind = game.level.tile(at: p)
        let gem = game.level.gems.firstIndex(of: p).map { game.position.gems & (1 << $0) == 0 } ?? false
        return BoardTile(style: style, kind: kind, cell: cell, gem: gem, exit: p == game.level.exit,
                         open: game.position.gems == game.level.allGems, occupied: p == game.position.point,
                         variation: p.y * game.level.size + p.x)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(cellLabel(p, kind: kind, gem: gem, border: border))
    }

    private func cellLabel(_ p: Point, kind: Tile, gem: Bool, border: Int) -> String {
        var parts = ["Cell.Coordinates".localized(p.y + 1 - border, p.x + 1 - border)]
        if p == game.position.point { parts.append("Cell.Traveller".localized) }
        if p == game.level.exit {
            parts.append(game.position.gems == game.level.allGems ? "Cell.ExitOpen".localized : "Cell.Exit".localized)
        }
        if gem { parts.append("Cell.Crystal".localized) }
        switch kind {
        case .wall: parts.append("Cell.Wall".localized)
        case .stop: parts.append("Cell.Stop".localized)
        case .hazard: parts.append("Cell.Hazard".localized)
        case .floor: break
        }
        return parts.joined(separator: ", ")
    }
}
