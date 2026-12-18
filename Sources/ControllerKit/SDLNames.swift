import Foundation

/// The name SDL gives a controller, which programs built on it (Dolphin, DuckStation, PCSX2, games) show and save in
/// their bindings: "PS4 Controller" for what macOS calls "DUALSHOCK 4 Wireless Controller". Follows SDL 3.4's rules:
/// the names its drivers give, then its list of known controllers, then the name the controller gives itself, tidied.
enum SDLNames {
    struct Known: Sendable {
        enum Kind: Sendable { case ps3, ps4, ps5, switchPro, other }
        let kind: Kind
        let name: String?
        init(_ kind: Kind, _ name: String?) {
            self.kind = kind
            self.name = name
        }
    }

    static func name(vendor: UInt16, product: UInt16, manufacturer: String?, productName: String?) -> String {
        let known = Self.known[UInt32(vendor) << 16 | UInt32(product)]
        if let driverName = driverName(vendor: vendor, product: product, kind: known?.kind) { return driverName }
        if let name = known?.name { return name }
        // A controller SDL knows is read through its own driver, which adds the maker; any other goes through
        // GameController, which only gives the product's name.
        return deviceName(vendor: vendor, product: product, manufacturer: known == nil ? nil : manufacturer, productName: productName)
    }

    /// The names SDL's controller drivers give.
    private static func driverName(vendor: UInt16, product: UInt16, kind: Known.Kind?) -> String? {
        switch (vendor, product) {
        case (0x057e, 0x2009): return "Nintendo Switch Pro Controller"
        case (0x057e, 0x2006): return "Nintendo Switch Joy-Con (L)"
        case (0x057e, 0x2007): return "Nintendo Switch Joy-Con (R)"
        case (0x18d1, 0x9400): return "Google Stadia Controller"
        case (0x1949, 0x0419), (0x0171, 0x0419): return "Amazon Luna Controller"
        case (0x2dc8, 0x6000), (0x2dc8, 0x6100): return "8BitDo SF30 Pro"
        case (0x2dc8, 0x6001), (0x2dc8, 0x6101): return "8BitDo SN30 Pro"
        case (0x2dc8, 0x6003), (0x2dc8, 0x6006): return "8BitDo Pro 2"
        case (0x2dc8, 0x6009): return "8BitDo Pro 3"
        default: break
        }
        switch kind {
        case .ps3: return "PS3 Controller"
        case .ps4 where vendor == 0x054c: return "PS4 Controller"
        case .ps5 where vendor == 0x054c: return product == 0x0df2 ? "DualSense Edge Wireless Controller" : "DualSense Wireless Controller"
        default: return nil
        }
    }

    private static let makerReplacements: [(prefix: String, replacement: String)] = [
        ("(Standard system devices) ", ""), ("8BitDo Tech Ltd", "8BitDo"), ("ASTRO Gaming", "ASTRO"),
        ("Bensussen Deutsch & Associates,Inc.(BDA)", "BDA"), ("Guangzhou Chicken Run Network Technology Co., Ltd.", "GameSir"),
        ("HORI CO.,LTD.", "HORI"), ("HORI CO.,LTD", "HORI"), ("Mad Catz Inc.", "Mad Catz"), ("Nintendo Co., Ltd.", "Nintendo"),
        ("NVIDIA Corporation ", ""), ("Performance Designed Products", "PDP"), ("QANBA USA, LLC", "Qanba"),
        ("QANBA USA,LLC", "Qanba"), ("Unknown ", ""),
    ]

    /// SDL_CreateDeviceName: maker and product, trimmed, with makers' long names shortened and a repeated maker
    /// dropped ("Razer Razer Raiju" is "Razer Raiju").
    static func deviceName(vendor: UInt16, product: UInt16, manufacturer: String?, productName: String?) -> String {
        let maker = String((manufacturer ?? "").drop { $0 == " " })
        let model = String((productName ?? "").drop { $0 == " " })
        var name: String
        if !maker.isEmpty, !model.isEmpty {
            name = maker + " " + model
        } else if !model.isEmpty {
            name = model
        } else if vendor != 0 || product != 0 {
            name = String(format: "0x%.4x/0x%.4x", vendor, product)
        } else {
            name = "Controller"
        }
        while name.hasSuffix(" ") { name.removeLast() }
        while name.contains("  ") { name = name.replacingOccurrences(of: "  ", with: " ") }
        for (prefix, replacement) in makerReplacements where name.lowercased().hasPrefix(prefix.lowercased()) {
            name = replacement + name.dropFirst(prefix.count)
            break
        }
        // SDL looks for the name repeating itself from each later place, and drops the first copy up to a space or a
        // dash.
        let characters = Array(name)
        if characters.count > 2 {
            for start in 1..<(characters.count - 1) {
                var length = zip(characters, characters[start...]).prefix { $0.lowercased() == $1.lowercased() }.count
                if name.hasPrefix("HORI "), String(characters[start...]).hasPrefix("HORl ") { length = 5 }
                var removed = false
                while length > 0 {
                    if characters[length] == " " || characters[length] == "-" {
                        name = String(characters[(length + 1)...])
                        removed = true
                        break
                    }
                    length -= 1
                }
                if removed { break }
            }
        }
        return name
    }
}
