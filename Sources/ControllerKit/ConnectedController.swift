import Foundation
import GameController

/// One connected controller, as macOS describes it.
public struct ConnectedController: Sendable, Hashable, Identifiable {
    /// This connection; another one after it reconnects.
    public let id: UUID
    /// What it calls itself ("DualSense Wireless Controller"); nil when it doesn't say.
    public var name: String?
    public var category: String?
    /// Nil when it doesn't say, as on a cable or with many unbranded pads.
    public var battery: ControllerBattery?
    /// Its player, from 1; nil until `ControllerMonitor.assignPlayers(_:)`, or with more controllers than players.
    public var player: Int?
    /// Its vendor and product, from the HID registry; nil when no device there has its name.
    public var hardware: ControllerHardware?

    public init(name: String?, category: String? = nil, battery: ControllerBattery? = nil, player: Int? = nil,
                hardware: ControllerHardware? = nil, id: UUID = UUID()) {
        self.id = id
        self.name = name
        self.category = category
        self.battery = battery
        self.player = player
        self.hardware = hardware
    }

    /// The name programs built on SDL give it, and save in their bindings. Without its hardware, SDL reads it through
    /// GameController and goes by its name.
    public var sdlName: String {
        hardware?.sdlName ?? SDLNames.deviceName(vendor: 0, product: 0, manufacturer: nil, productName: name ?? category)
    }

    public var family: ControllerFamily { .detect(name: name, category: category, hardware: hardware) }

    /// The same for every controller of this model, to keep a choice for it (see `PerController`).
    public var modelKey: String { name ?? category ?? family.rawValue }
}

/// How full a controller's battery is.
public struct ControllerBattery: Sendable, Hashable {
    /// From 0 to 1.
    public var level: Double
    public var isCharging: Bool

    public init(level: Double, isCharging: Bool = false) {
        self.level = min(max(level, 0), 1)
        self.isCharging = isCharging
    }

    /// Nil for a battery in an unknown state at 0, which is how GameController says it doesn't know.
    init?(level: Float, state: GCDeviceBattery.State) {
        if state == .unknown, level <= 0 { return nil }
        self.init(level: Double(level), isCharging: state == .charging || state == .full)
    }

    public var isLow: Bool { level <= 0.2 && !isCharging }

    /// The SF Symbol nearest to the level.
    public var symbol: String {
        if isCharging { return "battery.100percent.bolt" }
        return switch level {
        case ..<0.13: "battery.0percent"
        case ..<0.38: "battery.25percent"
        case ..<0.63: "battery.50percent"
        case ..<0.88: "battery.75percent"
        default: "battery.100percent"
        }
    }
}
