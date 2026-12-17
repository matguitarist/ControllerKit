import SwiftUI

/// A keyboard key drawn to sit beside the controller icons, with the Mac's own symbols (⌘, ⌥, ⇧, ↩). Drawn, not a
/// picture, so any key of any keyboard layout works. Takes a label ("F") or SDL's name for a key ("Left Shift").
public struct KeyCap: View {
    private let text: String
    private let spoken: String
    private let height: CGFloat

    public init(_ key: String, height: CGFloat = 18) {
        text = Self.label(for: key)
        spoken = key
        self.height = height
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.system(size: height * 0.55, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, height * 0.28)
            .frame(minWidth: height, minHeight: height, maxHeight: height)
            .background {
                // Dark with a white edge, like the controller icons: it shows on light and dark.
                RoundedRectangle(cornerRadius: height * 0.24, style: .continuous)
                    .fill(Color(white: 0.11).gradient)
                    .strokeBorder(.white, lineWidth: max(height * 0.06, 1))
            }
            .fixedSize()
            .accessibilityLabel(Text(verbatim: spoken))
    }

    /// What's on a Mac's key for SDL's name, or the name itself.
    static func label(for key: String) -> String {
        switch key.lowercased() {
        case "up": "↑"
        case "down": "↓"
        case "left": "←"
        case "right": "→"
        case "return", "enter", "keypad enter": "↩"
        case "escape": "esc"
        case "backspace": "⌫"
        case "delete": "⌦"
        case "tab": "⇥"
        case "space": "␣"
        case "capslock", "caps lock": "⇪"
        case "left shift", "right shift", "shift": "⇧"
        case "left ctrl", "right ctrl", "ctrl", "control": "⌃"
        case "left alt", "right alt", "alt", "option": "⌥"
        case "left gui", "right gui", "command": "⌘"
        case "pageup": "⇞"
        case "pagedown": "⇟"
        case "home": "↖"
        case "end": "↘"
        default: key.lowercased().hasPrefix("keypad ") ? String(key.dropFirst(7)) : key
        }
    }
}
