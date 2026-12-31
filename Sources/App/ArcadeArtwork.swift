import SwiftUI

struct ArcadeSurface: View {
    let wall: Bool
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 16, y: size.height / 16)
            func block(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ color: Color) {
                let path = Path(CGRect(x: x, y: y, width: width, height: height))
                context.fill(path, with: .color(color), style: FillStyle(antialiased: false))
            }
            if wall {
                block(0, 0, 16, 16, palette.background)
                for row in 0..<3 {
                    let y = CGFloat(5 * row)
                    for x: CGFloat in (row == 1 ? [-5, 4, 13] : [-1, 8]) {
                        block(x, y, 8, 4, palette.secondary.opacity(0.48))
                        block(x, y, 8, 1, palette.secondary.opacity(0.58))
                        block(x + 7, y + 1, 1, 3, palette.background.opacity(0.28))
                    }
                }
            } else {
                block(0, 0, 16, 16, palette.tile)
                block(0, 0, 16, 1, palette.primary.opacity(0.08))
                block(0, 1, 1, 15, palette.primary.opacity(0.04))
                block(0, 15, 16, 1, .black.opacity(0.09))
                block(2, 2, 1, 1, palette.secondary.opacity(0.32))
                block(13, 13, 1, 1, palette.secondary.opacity(0.32))
            }
        }
    }
}

/// Small pixel masks shared by the style picker, help and the live board.
struct ArcadeSprite: View {
    enum Sprite {
        case gem, stop, skull, player, lock, exit

        var pixels: [String] {
            switch self {
            case .gem:
                ["....#....",
                 "...#+#...",
                 "..#++o#..",
                 ".#+ooo-#.",
                 "#++ooo--#",
                 ".#ooo--#.",
                 "..#o--#..",
                 "...#-#...",
                 "....#...."]
            case .stop:
                ["...#####...",
                 "..##...##..",
                 ".##.....##.",
                 "##.......##",
                 "#.........#",
                 "#.........#",
                 "#.........#",
                 "##.......##",
                 ".##.....##.",
                 "..##...##..",
                 "...#####..."]
            case .skull:
                ["...#####...",
                 ".##++++###.",
                 ".#########.",
                 "###########",
                 "##...#...##",
                 "##...#...##",
                 ".####.####.",
                 "..#######..",
                 "..#.#.#.#..",
                 "..#.#.#.#.."]
            case .player:
                ["...#####...",
                 ".#++++++##.",
                 ".+###.###-.",
                 "#+###.###--",
                 "#+##...##--",
                 "##.......--",
                 "####...##--",
                 "#####.###--",
                 ".####.##--.",
                 ".########-.",
                 "...-----..."]
            case .lock:
                ["..#####..",
                 ".##...##.",
                 ".##...##.",
                 ".##...##.",
                 "#########",
                 "#########",
                 "###...###",
                 "####.####",
                 "#########",
                 "---------"]
            case .exit:
                ["######.....",
                 "##.........",
                 "##.....#...",
                 "##.....##..",
                 "##..######.",
                 "##..#######",
                 "##..######.",
                 "##.....##..",
                 "##.....#...",
                 "##.........",
                 "######....."]
            }
        }
    }

    let sprite: Sprite
    let ink: Color
    @Environment(\.gamePalette) private var palette

    var body: some View {
        Canvas { context, size in
            let rows = sprite.pixels
            let unit = min(size.width, size.height) / CGFloat(max(rows[0].count, rows.count))
            context.translateBy(x: (size.width - unit * CGFloat(rows[0].count)) / 2,
                                y: (size.height - unit * CGFloat(rows.count)) / 2)
            context.scaleBy(x: unit, y: unit)
            var body = Path(), highlight = Path(), shade = Path(), face = Path()
            for (row, line) in rows.enumerated() {
                for (column, pixel) in line.enumerated() where pixel != "." {
                    let block = CGRect(x: column, y: row, width: 1, height: 1)
                    body.addRect(block)
                    if sprite == .gem && pixel != "#" { face.addRect(block) }
                    if pixel == "+" { highlight.addRect(block) }
                    if pixel == "-" { shade.addRect(block) }
                }
            }
            let crisp = FillStyle(antialiased: false)
            if sprite == .player {
                let center = Path(CGRect(x: 2, y: 2, width: 7, height: 7))
                context.fill(center, with: .color(palette.background), style: crisp)
            }
            context.fill(body, with: .color(ink), style: crisp)
            context.fill(face, with: .color(palette.crystalFill), style: crisp)
            context.fill(highlight, with: .color(.white.opacity(palette.scheme == .light ? 0.26 : 0.57)), style: crisp)
            context.fill(shade, with: .color(.black.opacity(0.25)), style: crisp)
        }
    }
}
