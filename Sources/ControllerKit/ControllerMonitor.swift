import Foundation
import GameController
import Observation

/// The connected controllers, kept current as they connect, disconnect and take turns. An app needs one: two
/// that watch presses would take them from each other.
@MainActor @Observable
public final class ControllerMonitor {
    public private(set) var controllers: [ConnectedController] = []
    private var currentID: UUID?
    private var held: [UUID: Held] = [:]

    /// The icons to show whatever the controller says it is, for one that passes for another; nil follows it.
    public var chosenIcons: ControllerFamily? {
        didSet { defaults?.set(chosenIcons?.rawValue, forKey: Self.iconsKey) }
    }
    @ObservationIgnored private var defaults: UserDefaults?
    private static let iconsKey = "controllerIcons"

    @ObservationIgnored private var pads: [(id: UUID, pad: GCController)] = []
    @ObservationIgnored private var slots = PlayerSlots(count: 0)
    @ObservationIgnored private var watchesPresses = false
    @ObservationIgnored private var listener: (owner: AnyHashable, action: (ControllerButton, ConnectedController) -> Void)?
    @ObservationIgnored private var batteryTimer: Timer?
    @ObservationIgnored private var observers: ObserverBag?
    @ObservationIgnored private let isSample: Bool

    private struct Held: Equatable {
        var buttons: Set<ControllerButton> = []
        var stick: Set<ControllerButton> = []
    }

    public init() {
        isSample = false
        refresh()
        currentID = pads.first { $0.pad === GCController.current }?.id ?? pads.first?.id
        observers = ObserverBag { [weak self] becameCurrent in
            self?.refresh()
            if becameCurrent, let id = self?.pads.first(where: { $0.pad === GCController.current })?.id { self?.currentID = id }
        }
    }

    /// Made-up controllers, for previews, snapshots and tests. The first one is in use.
    public init(sample: [ConnectedController], pressed: Set<ControllerButton> = [], leftStick: Set<ControllerButton> = []) {
        isSample = true
        controllers = sample
        currentID = sample.first?.id
        if let currentID { held[currentID] = Held(buttons: pressed, stick: leftStick) }
    }

    /// An app's monitor. The chosen icons are kept in `defaults`; pass nil in a test run. A snapshot run (AppTestKit's
    /// APP_SNAPSHOT) can ask for made-up controllers, the first in use, with buttons held down on it:
    /// APP_SNAPSHOT_CONTROLLER="Pro Controller;Stadia Controller" APP_SNAPSHOT_PRESSED=right,l1.
    public static func forApp(defaults: UserDefaults?, environment: [String: String] = ProcessInfo.processInfo.environment) -> ControllerMonitor {
        let monitor: ControllerMonitor
        if environment["APP_SNAPSHOT"] != nil, let names = environment["APP_SNAPSHOT_CONTROLLER"] {
            let pressed = (environment["APP_SNAPSHOT_PRESSED"] ?? "").split(separator: ",").compactMap { ControllerButton(rawValue: String($0)) }
            let levels = [0.76, 0.12]
            monitor = ControllerMonitor(sample: names.split(separator: ";").enumerated().map { index, name in
                ConnectedController(name: String(name), battery: ControllerBattery(level: levels[index % levels.count]))
            }, pressed: Set(pressed))
        } else {
            monitor = ControllerMonitor()
        }
        monitor.chosenIcons = defaults?.string(forKey: iconsKey).flatMap(ControllerFamily.init)
        monitor.defaults = defaults
        return monitor
    }

    // MARK: The one in use

    /// The one used last, or the first one; nil without any.
    public var current: ConnectedController? { controllers.first { $0.id == currentID } ?? controllers.first }

    /// Whose icons and names to show: the chosen ones, or the current controller's. Nil without either.
    public var iconFamily: ControllerFamily? { chosenIcons ?? current?.family }

    /// Whose layout SDL goes by, for `ControllerButton(sdlSource:on:)`: what the controller says it is, as SDL sees
    /// it, whatever icons are chosen.
    public var layoutFamily: ControllerFamily? { current?.family ?? chosenIcons }

    // MARK: Presses

    /// The buttons held down on the current controller; empty unless `startWatchingPresses()` was called.
    public var pressed: Set<ControllerButton> { current.map(pressed(on:)) ?? [] }

    /// Where the current controller's left stick is pushed, as d-pad directions, kept like `pressed`.
    public var leftStick: Set<ControllerButton> { current.map(leftStick(on:)) ?? [] }

    public func pressed(on controller: ConnectedController) -> Set<ControllerButton> { held[controller.id]?.buttons ?? [] }

    public func leftStick(on controller: ConnectedController) -> Set<ControllerButton> { held[controller.id]?.stick ?? [] }

    /// Keeps `pressed` current, while the app is in front. Call it when the screen appears and
    /// `stopWatchingPresses()` when it goes. It takes each pad's `valueChangedHandler`, so it isn't for an app
    /// that sets its own.
    public func startWatchingPresses() {
        guard !isSample else { return }
        watchesPresses = true
        refresh()
        // Batteries tell nobody when they change.
        batteryTimer = batteryTimer ?? Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    public func stopWatchingPresses() {
        listener = nil
        guard !isSample, watchesPresses else { return }
        watchesPresses = false
        batteryTimer?.invalidate()
        batteryTimer = nil
        for (_, pad) in pads { pad.extendedGamepad?.valueChangedHandler = nil }
        held = [:]
    }

    /// Calls `action` with each button as it goes down, on any controller, until `stopListening(_:)`. Only the
    /// last owner listens. Needs `startWatchingPresses()`.
    public func listen(_ owner: AnyHashable, _ action: @escaping (ControllerButton, ConnectedController) -> Void) {
        listener = (owner, action)
    }

    /// Does nothing when another owner has taken over.
    public func stopListening(_ owner: AnyHashable) {
        if listener?.owner == owner { listener = nil }
    }

    /// Presses or releases a button on a made-up controller, for tests.
    public func setSamplePresses(_ buttons: Set<ControllerButton>, on controller: ConnectedController) {
        guard isSample else { return }
        update(controller.id, Held(buttons: buttons, stick: held[controller.id]?.stick ?? []))
    }

    private func update(_ id: UUID, _ now: Held) {
        let before = held[id] ?? Held()
        // Sticks and triggers call this all the time: only a change redraws.
        guard now != before else { return }
        held[id] = now
        let new = now.buttons.subtracting(before.buttons)
        if !new.isEmpty || !now.stick.subtracting(before.stick).isEmpty { currentID = id }
        guard let controller = controllers.first(where: { $0.id == id }) else { return }
        for button in ControllerButton.allCases where new.contains(button) { listener?.action(button, controller) }
    }

    // MARK: Players

    /// Gives up to `count` controllers a player number, in the order they connect, and lights it on those that
    /// have player lights.
    public func assignPlayers(_ count: Int) {
        slots = PlayerSlots(count: count)
        seatPlayers()
    }

    /// How many players `assignPlayers(_:)` was called with.
    public var playerCount: Int { slots.count }

    /// The controller of a player, from 1.
    public func controller(forPlayer player: Int) -> ConnectedController? { controllers.first { $0.player == player } }

    /// Makes a controller this player; the one who was trades places with it.
    public func setPlayer(_ player: Int, for controller: ConnectedController) {
        slots.move(controller.id, to: player)
        seatPlayers()
    }

    private func seatPlayers() {
        slots.update(connected: controllers.map(\.id))
        for index in controllers.indices {
            let player = slots.player(of: controllers[index].id)
            if controllers[index].player != player { controllers[index].player = player }
        }
        guard slots.count > 0 else { return }
        for (id, pad) in pads {
            let light = slots.player(of: id).flatMap { GCControllerPlayerIndex(rawValue: $0 - 1) } ?? .indexUnset
            if pad.playerIndex != light { pad.playerIndex = light }
        }
    }

    // MARK: Reading

    private func refresh() {
        // A Siri Remote or a keyboard profile isn't a pad.
        pads = GCController.controllers().filter { $0.extendedGamepad != nil }
            .map { pad in (pads.first { $0.pad === pad }?.id ?? UUID(), pad) }
        let hardware = ControllerHardware.match(names: pads.map(\.pad.vendorName), in: ControllerHardware.connected())
        let now = zip(pads, hardware).map { entry, hardware in
            ConnectedController(name: entry.pad.vendorName, category: entry.pad.productCategory,
                                battery: entry.pad.battery.flatMap { ControllerBattery(level: $0.batteryLevel, state: $0.batteryState) },
                                player: slots.player(of: entry.id), hardware: hardware, id: entry.id)
        }
        if now != controllers { controllers = now }
        let ids = Set(pads.map(\.id))
        held = held.filter { ids.contains($0.key) }
        if let currentID, !ids.contains(currentID) { self.currentID = nil }
        seatPlayers()
        guard watchesPresses else { return }
        for (id, pad) in pads {
            pad.extendedGamepad?.valueChangedHandler = { [weak self] _, _ in
                // Called on the pad's handlerQueue, the main one unless the app changes it.
                MainActor.assumeIsolated { self?.read(id) }
            }
            read(id)
        }
    }

    private func read(_ id: UUID) {
        guard let pad = pads.first(where: { $0.id == id })?.pad, let stick = pad.extendedGamepad?.leftThumbstick else { return }
        update(id, Held(buttons: ControllerButton.pressed(on: pad),
                        stick: ControllerButton.directions(x: stick.xAxis.value, y: stick.yAxis.value)))
    }
}

/// Stops observing when the monitor goes away. The action gets whether a controller became the current one.
private final class ObserverBag: @unchecked Sendable {
    private let tokens: [NSObjectProtocol]

    init(_ action: @escaping @MainActor @Sendable (Bool) -> Void) {
        tokens = [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect, .GCControllerDidBecomeCurrent].map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { action(name == .GCControllerDidBecomeCurrent) }
            }
        }
    }

    deinit { tokens.forEach(NotificationCenter.default.removeObserver) }
}
