import CoreHaptics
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

    /// How far an analog trigger (`l2`/`r2`) must be pulled (0 to 1) before counting as pressed, preventing drift
    /// phantom presses.
    public var triggerThreshold: Float = 0.5 {
        didSet {
            guard watchesPresses, !isSample else { return }
            for entry in pads { read(entry.id) }
        }
    }

    @ObservationIgnored private var defaults: UserDefaults?
    private static let iconsKey = "controllerIcons"

    @ObservationIgnored private var pads: [PadEntry] = []
    @ObservationIgnored private var slots = PlayerSlots(count: 0)
    @ObservationIgnored private var watchesPresses = false
    @ObservationIgnored private var listener: (owner: AnyHashable, action: (ControllerButton, ConnectedController) -> Void)?
    @ObservationIgnored private var batteryTimer: Timer?
    @ObservationIgnored private let resources = MonitorResources()
    @ObservationIgnored private let observers = ObserverBag()
    @ObservationIgnored private var activeHapticEngines: [UUID: (token: UUID, engine: CHHapticEngine)] = [:]
    @ObservationIgnored private let isSample: Bool

    private struct PadEntry {
        let id: UUID
        let pad: GCController
        let inputs: [(button: ControllerButton, input: GCControllerButtonInput)]
    }

    private struct Held: Equatable {
        var buttons: Set<ControllerButton> = []
        var stick: Set<ControllerButton> = []
    }

    public init() {
        isSample = false
        refresh()
        currentID = pads.first { $0.pad === GCController.current }?.id ?? pads.first?.id
        observers.start { [weak self] becameCurrent in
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

    deinit {
        resources.cleanupOnDeinit()
        observers.invalidate()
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
        if batteryTimer == nil {
            let timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
                Self.onMain { self?.refreshBatteries() }
            }
            batteryTimer = timer
            resources.setTimer(timer)
        }
    }

    public func stopWatchingPresses() {
        listener = nil
        guard !isSample, watchesPresses else { return }
        watchesPresses = false
        batteryTimer = nil
        resources.stopAll()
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

    // MARK: Players & Haptics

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

    /// Plays a brief rumble pulse on the controller with `id` to identify it; gracefully no-ops when unsupported.
    public func identify(_ id: UUID) {
        guard !isSample,
              let pad = pads.first(where: { $0.id == id })?.pad,
              let haptics = pad.haptics
        else { return }
        let locality: GCHapticsLocality = haptics.supportedLocalities.contains(.default)
            ? .default
            : (haptics.supportedLocalities.first ?? .default)
        guard let engine = haptics.createEngine(withLocality: locality) else { return }
        let events = [
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
                ],
                relativeTime: 0,
                duration: 0.18
            ),
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6),
                ],
                relativeTime: 0.26,
                duration: 0.18
            ),
        ]
        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            try engine.start()
            let player = try engine.makePlayer(with: pattern)
            let token = UUID()
            activeHapticEngines[id] = (token, engine)
            engine.notifyWhenPlayersFinished { [weak self] _ in
                Task { @MainActor in
                    if self?.activeHapticEngines[id]?.token == token {
                        self?.activeHapticEngines.removeValue(forKey: id)
                    }
                }
                return .stopEngine
            }
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            activeHapticEngines.removeValue(forKey: id)
        }
    }

    /// Plays a brief rumble pulse on `controller` to identify it; gracefully no-ops when unsupported.
    public func identify(_ controller: ConnectedController) {
        identify(controller.id)
    }

    private func seatPlayers() {
        slots.update(connected: controllers.map(\.id))
        for index in controllers.indices {
            let player = slots.player(of: controllers[index].id)
            if controllers[index].player != player { controllers[index].player = player }
        }
        guard slots.count > 0 else { return }
        for entry in pads {
            let light = slots.player(of: entry.id).flatMap { GCControllerPlayerIndex(rawValue: $0 - 1) } ?? .indexUnset
            if entry.pad.playerIndex != light { entry.pad.playerIndex = light }
        }
    }

    // MARK: Reading

    private func refresh() {
        // A Siri Remote or a keyboard profile isn't a pad.
        let connectedPads = GCController.controllers().filter { $0.extendedGamepad != nil }
        let matchedHardware = ControllerHardware.match(names: connectedPads.map(\.vendorName), in: ControllerHardware.connected())
        let ids = connectedPads.map { pad in pads.first { $0.pad === pad }?.id ?? UUID() }
        slots.update(connected: ids)

        var nextPads: [PadEntry] = []
        var nextControllers: [ConnectedController] = []
        for (index, pad) in connectedPads.enumerated() {
            let id = ids[index]
            let hardware = matchedHardware[index]
            let family = ControllerFamily.detect(name: pad.vendorName, category: pad.productCategory, hardware: hardware)
            let inputs = ControllerButton.inputs(of: pad, family: family)
            nextPads.append(PadEntry(id: id, pad: pad, inputs: inputs))
            nextControllers.append(ConnectedController(
                name: pad.vendorName,
                category: pad.productCategory,
                battery: pad.battery.flatMap { ControllerBattery(level: $0.batteryLevel, state: $0.batteryState) },
                player: slots.player(of: id),
                hardware: hardware,
                id: id
            ))
        }
        pads = nextPads
        resources.setPads(nextPads.map(\.pad))
        if nextControllers != controllers { controllers = nextControllers }

        let idSet = Set(ids)
        if held.keys.contains(where: { !idSet.contains($0) }) {
            held = held.filter { idSet.contains($0.key) }
        }
        if activeHapticEngines.keys.contains(where: { !idSet.contains($0) }) {
            activeHapticEngines = activeHapticEngines.filter { idSet.contains($0.key) }
        }
        if let currentID, !idSet.contains(currentID) { self.currentID = nil }
        seatPlayers()

        guard watchesPresses else { return }
        for entry in pads {
            let id = entry.id
            entry.pad.handlerQueue = .main
            entry.pad.extendedGamepad?.valueChangedHandler = { [weak self] _, _ in
                Self.onMain { self?.read(id) }
            }
            read(id)
        }
    }

    private func refreshBatteries() {
        for entry in pads {
            guard let index = controllers.firstIndex(where: { $0.id == entry.id }) else { continue }
            let battery = entry.pad.battery.flatMap { ControllerBattery(level: $0.batteryLevel, state: $0.batteryState) }
            if controllers[index].battery != battery {
                controllers[index].battery = battery
            }
        }
    }

    private func read(_ id: UUID) {
        guard let entry = pads.first(where: { $0.id == id }),
              let stick = entry.pad.extendedGamepad?.leftThumbstick
        else { return }
        update(id, Held(
            buttons: ControllerButton.pressed(in: entry.inputs, triggerThreshold: triggerThreshold),
            stick: ControllerButton.directions(x: stick.xAxis.value, y: stick.yAxis.value)
        ))
    }

    private nonisolated static func onMain(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated { work() }
        } else {
            Task { @MainActor in work() }
        }
    }
}

/// Holds non-Sendable timer and pad references so `ControllerMonitor.deinit` can clean up safely under Swift 6.
private final class MonitorResources: @unchecked Sendable {
    private let lock = NSLock()
    private var timer: Timer?
    private var pads: [GCController] = []

    func setTimer(_ newTimer: Timer?) {
        lock.lock()
        let old = timer
        timer = newTimer
        lock.unlock()
        if let old, old !== newTimer { invalidateOnMain(old) }
    }

    func setPads(_ newPads: [GCController]) {
        lock.lock()
        let removed = pads.filter { existing in !newPads.contains(where: { $0 === existing }) }
        pads = newPads
        lock.unlock()
        if !removed.isEmpty { clearHandlersOnMain(removed) }
    }

    func stopAll() {
        lock.lock()
        let currentTimer = timer
        timer = nil
        let currentPads = pads
        lock.unlock()
        if let currentTimer { invalidateOnMain(currentTimer) }
        if !currentPads.isEmpty { clearHandlersOnMain(currentPads) }
    }

    func cleanupOnDeinit() {
        lock.lock()
        let currentTimer = timer
        timer = nil
        let currentPads = pads
        pads = []
        lock.unlock()
        if let currentTimer { invalidateOnMain(currentTimer) }
        if !currentPads.isEmpty { clearHandlersOnMain(currentPads) }
    }

    private func invalidateOnMain(_ timer: Timer) {
        if Thread.isMainThread {
            timer.invalidate()
        } else {
            nonisolated(unsafe) let timer = timer
            DispatchQueue.main.async { timer.invalidate() }
        }
    }

    private func clearHandlersOnMain(_ pads: [GCController]) {
        if Thread.isMainThread {
            for pad in pads { pad.extendedGamepad?.valueChangedHandler = nil }
        } else {
            nonisolated(unsafe) let pads = pads
            DispatchQueue.main.async {
                for pad in pads { pad.extendedGamepad?.valueChangedHandler = nil }
            }
        }
    }

    deinit { cleanupOnDeinit() }
}

/// Stops observing when the monitor goes away. The action gets whether a controller became the current one.
private final class ObserverBag: @unchecked Sendable {
    private let lock = NSLock()
    private var tokens: [NSObjectProtocol] = []

    func start(_ action: @escaping @MainActor @Sendable (Bool) -> Void) {
        invalidate()
        let created = [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect, .GCControllerDidBecomeCurrent].map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                if Thread.isMainThread {
                    MainActor.assumeIsolated { action(name == .GCControllerDidBecomeCurrent) }
                } else {
                    Task { @MainActor in action(name == .GCControllerDidBecomeCurrent) }
                }
            }
        }
        lock.lock()
        tokens = created
        lock.unlock()
    }

    func invalidate() {
        lock.lock()
        let current = tokens
        tokens = []
        lock.unlock()
        current.forEach(NotificationCenter.default.removeObserver)
    }

    deinit { invalidate() }
}
