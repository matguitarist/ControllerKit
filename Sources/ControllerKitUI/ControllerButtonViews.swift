import AppKit
import ControllerKit
import SwiftUI

/// A button as it looks on the controller, or its SF Symbol when there's no picture or no family.
/// Decoration: VoiceOver skips it, so put the button's name beside it or give it a label.
public struct ControllerButtonIcon: View {
    private let button: ControllerButton
    private let family: ControllerFamily?
    private let height: CGFloat

    /// - Parameter height: in points; wide buttons (LB, L) keep their shape inside a square of it. The outline
    ///   takes the color of the text around it, like an SF Symbol.
    public init(_ button: ControllerButton, on family: ControllerFamily?, height: CGFloat = 18) {
        self.button = button
        self.family = family
        self.height = height
    }

    public var body: some View {
        Group {
            if let family, let image = IconCache.shared.image(button, family, height) {
                // Sized in the NSImage, not with .resizable(): a menu draws the NSImage as it is. A template, so
                // it's drawn in the foreground color, in a menu too.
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
        guard let drawn = ControllerIcons.image(for: button, on: family, side: Int((height * 2).rounded(.up))) else { return nil }
        let image = NSImage(cgImage: drawn, size: NSSize(width: height, height: height))
        image.isTemplate = true
        images[key] = image
        return image
    }
}
