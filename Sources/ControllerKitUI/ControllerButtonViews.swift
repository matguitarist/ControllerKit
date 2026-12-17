import AppKit
import ControllerKit
import SwiftUI

/// A button as it looks on the controller, or its SF Symbol when there's no picture or no family.
/// Decoration: VoiceOver skips it, so put the button's name beside it or give it a label.
public struct ControllerButtonIcon: View {
    private let button: ControllerButton
    private let family: ControllerFamily?
    private let height: CGFloat

    /// - Parameter height: in points; wide buttons (LB, L) keep their shape inside a square of it.
    public init(_ button: ControllerButton, on family: ControllerFamily?, height: CGFloat = 18) {
        self.button = button
        self.family = family
        self.height = height
    }

    public var body: some View {
        Group {
            if let family, let image = IconCache.shared.image(button, family, height) {
                // Sized in the NSImage, not with .resizable(): a menu draws the NSImage as it is.
                Image(nsImage: image)
            } else {
                Image(systemName: button.symbol(on: family))
            }
        }
        .accessibilityHidden(true)
    }
}

/// A button's icon and its name ("Cross", "LB"), for a list, a menu or a picker.
public struct ControllerButtonLabel: View {
    private let button: ControllerButton
    private let family: ControllerFamily?
    private let height: CGFloat

    public init(_ button: ControllerButton, on family: ControllerFamily?, height: CGFloat = 18) {
        self.button = button
        self.family = family
        self.height = height
    }

    public var body: some View {
        Label {
            Text(button.name(on: family))
        } icon: {
            ControllerButtonIcon(button, on: family, height: height)
        }
        .labelStyle(.titleAndIcon)
    }
}

/// Each picture at the size it's shown, so a menu doesn't decode the files again.
@MainActor
final class IconCache {
    static let shared = IconCache()
    private var images: [String: NSImage] = [:]

    /// The picture centered in a square of `height`, so a column of them lines up, drawn once at Retina size.
    func image(_ button: ControllerButton, _ family: ControllerFamily, _ height: CGFloat) -> NSImage? {
        let key = "\(family.rawValue)/\(button.rawValue)/\(height)"
        if let image = images[key] { return image }
        let side = Int((height * 2).rounded(.up))
        guard let picture = ControllerIcons.image(for: button, on: family),
              let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let scale = CGFloat(side) / CGFloat(max(picture.width, picture.height))
        let size = CGSize(width: CGFloat(picture.width) * scale, height: CGFloat(picture.height) * scale)
        context.interpolationQuality = .high
        context.draw(picture, in: CGRect(x: (CGFloat(side) - size.width) / 2, y: (CGFloat(side) - size.height) / 2,
                                         width: size.width, height: size.height))
        guard let drawn = context.makeImage() else { return nil }
        let image = NSImage(cgImage: drawn, size: NSSize(width: height, height: height))
        images[key] = image
        return image
    }
}
