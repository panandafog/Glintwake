import AppKit
import SwiftUI

/// Run offline, not as an Xcode build step. The app ships with a complete catalog.
@main @MainActor
struct RenderBoardIcons {
    static func main() throws {
        guard CommandLine.arguments.count == 2 else {
            fatalError("Pass the output asset catalog path.")
        }
        NSApplication.shared.setActivationPolicy(.prohibited)
        let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let info: [String: Any] = ["version": 1, "author": "xcode"]
        var names = Set<String>()
        for style in BoardStyle.allCases {
            // A custom system tint replaces the palette. Keep its mask identical
            // even if the renderer dithers gradients slightly differently per pass.
            let mask = autoreleasepool { render(BoardIcon(style: style, theme: .mint), .tinted) }
            for theme in GameTheme.allCases {
                let icon = BoardIcon(style: style, theme: theme)
                guard let name = icon.alternateName else { continue }
                precondition(names.insert(name).inserted)
                let folder = output.appendingPathComponent(name + ".appiconset")
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                var images: [[String: Any]] = []
                for variant in BoardIconArt.Variant.allCases {
                    let filename = variant.rawValue + ".png"
                    var item: [String: Any] = ["idiom": "universal", "platform": "ios",
                                               "size": "1024x1024", "filename": filename]
                    if variant != .standard {
                        item["appearances"] = [["appearance": "luminosity", "value": variant.rawValue]]
                    }
                    images.append(item)
                    let bytes = variant == .tinted ? mask : autoreleasepool { render(icon, variant) }
                    try bytes.write(to: folder.appendingPathComponent(filename), options: .atomic)
                }
                let catalog = try JSONSerialization.data(withJSONObject: ["images": images, "info": info],
                                                         options: [.prettyPrinted, .sortedKeys])
                try catalog.write(to: folder.appendingPathComponent("Contents.json"), options: .atomic)
            }
        }
        print("Rendered \(names.count) alternate icons.")
    }

    static func render(_ icon: BoardIcon, _ variant: BoardIconArt.Variant) -> Data {
        let renderer = ImageRenderer(content: BoardIconArt(icon: icon, variant: variant))
        renderer.scale = 8
        let image = renderer.cgImage!
        precondition(image.width == 1024 && image.height == 1024)
        // Only the dark version has a transparent background. iOS supplies its material.
        let mono = variant == .tinted
        let space = mono ? CGColorSpaceCreateDeviceGray() : CGColorSpace(name: CGColorSpace.sRGB)!
        let alpha: CGImageAlphaInfo = mono ? .none : variant == .dark ? .premultipliedLast : .noneSkipLast
        let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8,
                                bytesPerRow: 0, space: space, bitmapInfo: alpha.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        // Suppress dithering in gradients. Five bits per color channel roughly halve
        // the size of the icon catalog. Preserve the mask and premultiplied alpha.
        let pixels = context.data!.assumingMemoryBound(to: UInt8.self)
        let stride = mono ? 1 : 4
        for y in 0..<context.height {
            for x in 0..<context.width {
                let offset = y * context.bytesPerRow + x * stride
                let limit = variant == .dark ? pixels[offset + 3] : 255
                for channel in offset..<(offset + (mono ? 1 : 3)) {
                    let value = pixels[channel]
                    pixels[channel] = min((value & 0xF8) | (value >> 5), limit)
                }
            }
        }
        let bitmap = NSBitmapImageRep(cgImage: context.makeImage()!)
        return bitmap.representation(using: .png, properties: [:])!
    }
}
