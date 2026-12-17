import SwiftUI

extension View {
    /// The app's accent color behind a controller button while it's held down. Nothing moves when it shows.
    public func pressedHighlight(_ isPressed: Bool, accent: Color, cornerRadius: CGFloat = 8) -> some View {
        background {
            if isPressed {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).fill(accent.opacity(0.3))
                    .strokeBorder(accent)
            }
        }
    }
}
