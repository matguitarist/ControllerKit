import Foundation
import IOKit.hid

/// A controller as the USB or Bluetooth device it is: what macOS's HID registry says about it. Reading it needs no
/// permission. It's what a program built on SDL goes by, where GameController only gives a name.
public struct ControllerHardware: Sendable, Hashable, Codable {
    public enum Transport: String, Sendable, Codable {
        case usb, bluetooth, other
    }

    public var vendorID: UInt16
    public var productID: UInt16
    public var version: UInt16
    public var transport: Transport
    /// What it calls itself ("DUALSHOCK 4 Wireless Controller"), the name GameController gives too.
    public var productName: String?
    public var manufacturer: String?

    public init(vendorID: UInt16, productID: UInt16, version: UInt16 = 0, transport: Transport = .usb,
                productName: String? = nil, manufacturer: String? = nil) {
        self.vendorID = vendorID
        self.productID = productID
        self.version = version
        self.transport = transport
        self.productName = productName
        self.manufacturer = manufacturer
    }

    /// The name SDL 3 gives it ("PS4 Controller", "Xbox Series X Controller"), which Dolphin and other SDL programs
    /// save in their bindings.
    public var sdlName: String {
        SDLNames.name(vendor: vendorID, product: productID, manufacturer: manufacturer, productName: productName)
    }

    /// "0x045e/0x0b13", as SDL's SDL_GAMECONTROLLER_IGNORE_DEVICES and ..._EXCEPT hints list devices.
    public var sdlDeviceID: String { String(format: "0x%.4x/0x%.4x", vendorID, productID) }

    /// The environment that makes a program built on SDL see only `controllers`: SDL numbers controllers in no set
    /// order, so a program that binds "the first controller" (DuckStation's SDL-0) gets the one in use. Empty for no
    /// controllers. Two of the same model both stay, as SDL goes by vendor and product.
    public static func sdlEnvironment(only controllers: [ControllerHardware]) -> [String: String] {
        guard !controllers.isEmpty else { return [:] }
        var ids: [String] = []
        for id in controllers.map(\.sdlDeviceID) where !ids.contains(id) { ids.append(id) }
        return ["SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT": ids.joined(separator: ",")]
    }

    /// The game controllers plugged in or paired, in the registry's order.
    public static func connected() -> [ControllerHardware] {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let usages = [kHIDUsage_GD_GamePad, kHIDUsage_GD_Joystick, kHIDUsage_GD_MultiAxisController].map {
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: $0] as CFDictionary
        }
        IOHIDManagerSetDeviceMatchingMultiple(manager, usages as CFArray)
        guard IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else { return [] }
        defer { IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone)) }
        guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> else { return [] }
        var seen = Set<String>()
        return devices
            .sorted { locationID($0) < locationID($1) }
            .compactMap { device -> ControllerHardware? in
                func number(_ key: String) -> Int? { IOHIDDeviceGetProperty(device, key as CFString) as? Int }
                func text(_ key: String) -> String? { IOHIDDeviceGetProperty(device, key as CFString) as? String }
                guard let vendor = number(kIOHIDVendorIDKey), let product = number(kIOHIDProductIDKey) else { return nil }
                // A controller can list several HID interfaces: one is enough.
                guard seen.insert("\(locationID(device))/\(vendor)/\(product)").inserted else { return nil }
                return ControllerHardware(
                    vendorID: UInt16(truncatingIfNeeded: vendor), productID: UInt16(truncatingIfNeeded: product),
                    version: UInt16(truncatingIfNeeded: number(kIOHIDVersionNumberKey) ?? 0),
                    transport: transport(for: text(kIOHIDTransportKey)),
                    productName: text(kIOHIDProductKey), manufacturer: text(kIOHIDManufacturerKey)
                )
            }
    }

    static func transport(for value: String?) -> Transport {
        switch value?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "usb": .usb
        case "bluetooth", "bluetooth low energy": .bluetooth
        default: .other
        }
    }

    private static func locationID(_ device: IOHIDDevice) -> Int {
        IOHIDDeviceGetProperty(device, kIOHIDLocationIDKey as CFString) as? Int ?? 0
    }

    /// Gives each controller the hardware with its name, in order, so two of the same model each get one.
    /// Exact matches win first, then trimmed case-insensitive matches.
    public static func match(names: [String?], in hardware: [ControllerHardware]) -> [ControllerHardware?] {
        var left = hardware
        var result: [ControllerHardware?] = Array(repeating: nil, count: names.count)
        for (index, name) in names.enumerated() {
            guard let name, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let matchIndex = left.firstIndex(where: { $0.productName == name })
            else { continue }
            result[index] = left.remove(at: matchIndex)
        }
        for (index, name) in names.enumerated() where result[index] == nil {
            let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !trimmed.isEmpty else { continue }
            if let matchIndex = left.firstIndex(where: {
                guard let product = $0.productName?.trimmingCharacters(in: .whitespacesAndNewlines), !product.isEmpty else {
                    return false
                }
                return product.caseInsensitiveCompare(trimmed) == .orderedSame
            }) {
                result[index] = left.remove(at: matchIndex)
            }
        }
        return result
    }
}
