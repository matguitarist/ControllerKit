import Foundation

/// The kind of controller, for showing its buttons as they're printed on it.
public enum ControllerFamily: String, Sendable, Codable, CaseIterable, Hashable, Identifiable {
    case xbox
    /// DualShock 3 and 4.
    case playStation
    /// DualSense: the same buttons, with Create where Share was.
    case playStation5
    case nintendo
    case stadia
    case eightBitDo

    public var id: String { rawValue }

    /// Guessed from what the controller calls itself (GCController's vendorName and productCategory) and its USB or
    /// Bluetooth IDs when available. Anything unknown gets Xbox's buttons, the layout most pads copy.
    public static func detect(name: String?, category: String? = nil, hardware: ControllerHardware? = nil) -> ControllerFamily {
        let text = [name, category, hardware?.productName].compactMap { $0?.lowercased() }.joined(separator: " ")
        func has(_ words: String...) -> Bool { words.contains { text.contains($0) } }
        if let hardware {
            let key = UInt32(hardware.vendorID) << 16 | UInt32(hardware.productID)
            switch hardware.vendorID {
            case 0x054c:
                if SDLNames.known[key]?.kind == .ps5 || has("dualsense", "ps5") { return .playStation5 }
                return .playStation
            case 0x057e:
                return .nintendo
            case 0x045e:
                return .xbox
            case 0x2dc8:
                // 8BitDo's Xbox-edition pads use Xbox's A/B/X/Y layout rather than Nintendo's.
                return has("xbox") ? .xbox : .eightBitDo
            case 0x18d1 where hardware.productID == 0x9400:
                return .stadia
            default:
                break
            }
        }
        // 8BitDo first: their Switch/standard pads also call themselves "Pro Controller", while Xbox-edition pads use Xbox layout.
        if has("8bitdo") { return has("xbox") ? .xbox : .eightBitDo }
        if has("stadia") { return .stadia }
        if has("dualsense", "ps5") { return .playStation5 }
        if has("dualshock", "playstation", "ps4", "ps3", "sony") { return .playStation }
        // Sony's own name for the DualShock 4 over USB.
        if text.hasPrefix("wireless controller") { return .playStation }
        if has("nintendo", "switch", "joy-con", "pro controller", "gamecube") { return .nintendo }
        return .xbox
    }

    /// A on the right and B at the bottom, the other way round from Xbox.
    public var hasNintendoLayout: Bool { self == .nintendo || self == .eightBitDo }

    /// The brand, the same in every language.
    public var title: String {
        switch self {
        case .xbox: "Xbox"
        case .playStation: "PlayStation 4"
        case .playStation5: "PlayStation 5"
        case .nintendo: "Nintendo Switch"
        case .stadia: "Stadia"
        case .eightBitDo: "8BitDo"
        }
    }
}
