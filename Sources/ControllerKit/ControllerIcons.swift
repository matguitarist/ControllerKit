import CoreGraphics
import Foundation
import ImageIO

/// The buttons as pictures: 256 px HEIC files with transparency, from Universal Dynamic Input (CC0). White outlines
/// with an even edge: draw them as a template, in the text's color, and they suit light and dark alike.
public enum ControllerIcons {
    /// The picture's file, or nil when there's none: the logo buttons (Xbox, PS, Stadia) are trademarks, so
    /// they aren't included, and 8BitDo's home button has no picture. `ControllerButton.symbol(on:)` stands in.
    public static func url(for button: ControllerButton, on family: ControllerFamily) -> URL? {
        guard let folder = folder(for: button, on: family) else { return nil }
        return Bundle.module.url(forResource: button.rawValue, withExtension: "heic", subdirectory: "Icons/\(folder)")
    }

    /// The picture, decoded from its file each time: keep it if you draw it often (ControllerKitUI does).
    public static func image(for button: ControllerButton, on family: ControllerFamily) -> CGImage? {
        guard let url = url(for: button, on: family),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    /// The picture centered in a square of `side` pixels, so a column of them lines up. Its pixels are
    /// premultiplied ARGB, as `pixels` gives them.
    public static func image(for button: ControllerButton, on family: ControllerFamily, side: Int) -> CGImage? {
        draw(button, on: family, side: side)?.makeImage()
    }

    /// A picture of the controller itself, a white silhouette about 3:2, for a list of controllers. Xbox, Stadia and
    /// any other show a generic one: Xbox's has its logo, a trademark.
    public static func controllerURL(for family: ControllerFamily?) -> URL? {
        let name = switch family {
        case .playStation, .playStation5: "playStation"
        case .nintendo, .eightBitDo: "nintendo"
        case .xbox, .stadia, nil: "generic"
        }
        return Bundle.module.url(forResource: name, withExtension: "heic", subdirectory: "Icons/controllers")
    }

    /// The controller's picture, decoded from its file each time.
    public static func controllerImage(for family: ControllerFamily?) -> CGImage? {
        guard let url = controllerURL(for: family),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    /// The same as raw pixels, for a game's own drawing: `side` × `side`, row by row from the top, each a
    /// premultiplied 0xAARRGGBB (SDL_PIXELFORMAT_ARGB8888 with a premultiplied blend mode).
    public static func pixels(for button: ControllerButton, on family: ControllerFamily, side: Int) -> [UInt32]? {
        guard let context = draw(button, on: family, side: side), let data = context.data else { return nil }
        let row = context.bytesPerRow / MemoryLayout<UInt32>.size
        let all = data.assumingMemoryBound(to: UInt32.self)
        return (0..<side).flatMap { y in (0..<side).map { x in all[y * row + x] } }
    }

    private static func draw(_ button: ControllerButton, on family: ControllerFamily, side: Int) -> CGContext? {
        guard side > 0, let picture = image(for: button, on: family),
              let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        let scale = CGFloat(side) / CGFloat(max(picture.width, picture.height))
        let size = CGSize(width: CGFloat(picture.width) * scale, height: CGFloat(picture.height) * scale)
        let frame = CGRect(x: (CGFloat(side) - size.width) / 2, y: (CGFloat(side) - size.height) / 2,
                           width: size.width, height: size.height)
        context.interpolationQuality = .high
        context.draw(picture, in: frame)
        return context
    }

    /// Where a family's picture is. DualSense and 8BitDo borrow the ones that look like theirs.
    private static func folder(for button: ControllerButton, on family: ControllerFamily) -> String? {
        switch (family, button) {
        case (.nintendo, .home): "nintendo"
        case (_, .home): nil
        case (.playStation5, .select), (.playStation5, .start): "playStation5"
        case (.playStation5, _): "playStation"
        case (.eightBitDo, .l2), (.eightBitDo, .r2): "playStation"
        case (.eightBitDo, _): "nintendo"
        default: family.rawValue
        }
    }

    /// For an app's credits.
    public static let creditName = "Universal Dynamic Input"
    public static let creditAuthor = "Venomalia"
    public static let creditURL = URL(string: "https://github.com/Venomalia/UniversalDynamicInput")!
    public static let creditLicense = "CC0 1.0"
}
