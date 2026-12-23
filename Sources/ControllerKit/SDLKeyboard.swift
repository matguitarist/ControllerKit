import Foundation

/// Maps between macOS virtual key codes (`NSEvent.keyCode`), SDL2 `SDL_Scancode` integers (USB HID Usage Page 0x07),
/// and SDL key names (`SDL_GetScancodeName`). SDL names a key by where it sits on a US keyboard, matching macOS
/// virtual key codes so one key code maps to one SDL key name and scancode regardless of keyboard layout.
public enum SDLKeyboard {
    private static let entries: [(macKeyCode: UInt16, name: String, scancode: Int)] = [
        // Letters
        (0, "A", 4), (11, "B", 5), (8, "C", 6), (2, "D", 7), (14, "E", 8), (3, "F", 9),
        (5, "G", 10), (4, "H", 11), (34, "I", 12), (38, "J", 13), (40, "K", 14), (37, "L", 15),
        (46, "M", 16), (45, "N", 17), (31, "O", 18), (35, "P", 19), (12, "Q", 20), (15, "R", 21),
        (1, "S", 22), (17, "T", 23), (32, "U", 24), (9, "V", 25), (13, "W", 26), (7, "X", 27),
        (16, "Y", 28), (6, "Z", 29),
        // Digits
        (18, "1", 30), (19, "2", 31), (20, "3", 32), (21, "4", 33), (23, "5", 34),
        (22, "6", 35), (26, "7", 36), (28, "8", 37), (25, "9", 38), (29, "0", 39),
        // Control & whitespace
        (36, "Return", 40), (53, "Escape", 41), (51, "Backspace", 42), (48, "Tab", 43), (49, "Space", 44),
        // Punctuation
        (27, "-", 45), (24, "=", 46), (33, "[", 47), (30, "]", 48), (42, "\\", 49),
        (41, ";", 51), (39, "'", 52), (50, "`", 53), (43, ",", 54), (47, ".", 55), (44, "/", 56),
        (57, "CapsLock", 57),
        // Function keys
        (122, "F1", 58), (120, "F2", 59), (99, "F3", 60), (118, "F4", 61), (96, "F5", 62), (97, "F6", 63),
        (98, "F7", 64), (100, "F8", 65), (101, "F9", 66), (109, "F10", 67), (103, "F11", 68), (111, "F12", 69),
        (105, "F13", 104), (107, "F14", 105), (113, "F15", 106),
        // Navigation
        (114, "Insert", 73), (115, "Home", 74), (116, "PageUp", 75), (117, "Delete", 76),
        (119, "End", 77), (121, "PageDown", 78),
        (124, "Right", 79), (123, "Left", 80), (125, "Down", 81), (126, "Up", 82),
        // Keypad
        (71, "Numlock", 83), (75, "Keypad /", 84), (67, "Keypad *", 85), (78, "Keypad -", 86),
        (69, "Keypad +", 87), (76, "Keypad Enter", 88),
        (83, "Keypad 1", 89), (84, "Keypad 2", 90), (85, "Keypad 3", 91), (86, "Keypad 4", 92),
        (87, "Keypad 5", 93), (88, "Keypad 6", 94), (89, "Keypad 7", 95), (91, "Keypad 8", 96),
        (92, "Keypad 9", 97), (82, "Keypad 0", 98), (65, "Keypad .", 99), (81, "Keypad =", 103),
        // Modifiers
        (59, "Left Ctrl", 224), (56, "Left Shift", 225), (58, "Left Alt", 226), (55, "Left GUI", 227),
        (62, "Right Ctrl", 228), (60, "Right Shift", 229), (61, "Right Alt", 230), (54, "Right GUI", 231),
    ]

    private static let keyNamesByMacCode: [UInt16: String] = Dictionary(
        uniqueKeysWithValues: entries.map { ($0.macKeyCode, $0.name) }
    )
    private static let scancodesByMacCode: [UInt16: Int] = Dictionary(
        uniqueKeysWithValues: entries.map { ($0.macKeyCode, $0.scancode) }
    )
    private static let keyNamesByScancode: [Int: String] = Dictionary(
        uniqueKeysWithValues: entries.map { ($0.scancode, $0.name) }
    )
    private static let scancodesByLowerName: [String: Int] = Dictionary(
        uniqueKeysWithValues: entries.map { ($0.name.lowercased(), $0.scancode) }
    )

    /// The SDL key name for a macOS virtual key code (`NSEvent.keyCode`), or nil if unmapped.
    public static func keyName(forMacKeyCode code: UInt16) -> String? {
        keyNamesByMacCode[code]
    }

    /// The SDL2 `SDL_Scancode` integer for a macOS virtual key code (`NSEvent.keyCode`), or nil if unmapped.
    public static func scancode(forMacKeyCode code: UInt16) -> Int? {
        scancodesByMacCode[code]
    }

    /// The SDL key name for an SDL2 `SDL_Scancode` integer, or nil if unmapped.
    public static func keyName(forScancode scancode: Int) -> String? {
        keyNamesByScancode[scancode]
    }

    /// The SDL2 `SDL_Scancode` integer for an SDL key name (case-insensitive), or nil if unmapped.
    public static func scancode(forKeyName name: String) -> Int? {
        scancodesByLowerName[name.lowercased()]
    }

    /// The modifier virtual key codes, which macOS reports via `.flagsChanged` rather than `.keyDown`.
    public static let modifierKeyCodes: Set<UInt16> = [54, 55, 56, 57, 58, 59, 60, 61, 62]
}
