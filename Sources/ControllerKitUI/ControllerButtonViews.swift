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

/// A picture of the controller itself, as tall as `height`, in the text's color, like an SF Symbol. Decoration:
/// VoiceOver skips it.
public struct ControllerPicture: View {
    private let family: ControllerFamily?
    private let height: CGFloat

    public init(_ family: ControllerFamily?, height: CGFloat = 16) {
        self.family = family
        self.height = height
    }

    public var body: some View {
        Group {
            if let image = IconCache.shared.controller(family, height) {
                Image(nsImage: image)
            } else {
                Image(systemName: "gamecontroller.fill")
            }
        }
        .accessibilityHidden(true)
    }
}

/// Each picture at the size it's shown, so a menu doesn't decode the files again.
@MainActor
final class IconCache {
    static let shared = IconCache()
    private var images: [String: NSImage] = [:]

    /// The controller's picture, `height` tall at its own width.
    func controller(_ family: ControllerFamily?, _ height: CGFloat) -> NSImage? {
        let key = "controller/\(family?.rawValue ?? "none")/\(height)"
        if let image = images[key] { return image }
        guard let drawn = ControllerIcons.controllerImage(for: family) else { return nil }
        let width = (height * CGFloat(drawn.width) / CGFloat(drawn.height)).rounded()
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
            NSGraphicsContext.current?.imageInterpolation = .high
            NSGraphicsContext.current?.cgContext.draw(drawn, in: rect)
            return true
        }
        image.isTemplate = true
        images[key] = image
        return image
    }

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
