import SwiftUI

extension View {
    /// The app's accent color (or the view's `.tint` when `accent` is nil) behind a controller button while it's
    /// held down. Nothing moves when it shows.
    public func pressedHighlight(_ isPressed: Bool, accent: Color? = nil, cornerRadius: CGFloat = 8) -> some View {
        background {
            if isPressed {
                let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                if let accent {
                    shape.fill(accent.opacity(0.3)).strokeBorder(accent)
                } else {
                    shape.fill(.tint.opacity(0.3)).strokeBorder(.tint)
                }
            }
        }
    }
}
