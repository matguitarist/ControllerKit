import CoreGraphics
import Foundation
import ImageIO

/// The buttons as pictures: 256 px HEIC files with transparency, from Universal Dynamic Input (CC0).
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
