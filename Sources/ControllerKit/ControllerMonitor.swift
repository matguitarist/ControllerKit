import Foundation
import GameController
import Observation

/// One connected controller, as macOS describes it.
public struct ConnectedController: Sendable, Hashable {
    /// What it calls itself ("DualSense Wireless Controller"); nil when it doesn't say.
    public var name: String?
    public var category: String?

    public init(name: String?, category: String? = nil) {
        self.name = name
        self.category = category
    }

    public var family: ControllerFamily { .detect(name: name, category: category) }
}

/// The connected controllers, kept current as they connect, disconnect and take turns.
@MainActor @Observable
public final class ControllerMonitor {
    public private(set) var controllers: [ConnectedController] = []
    /// The one used last, or the first one; nil without any.
    public private(set) var current: ConnectedController?
    /// The buttons held down now, on any controller; empty unless `startWatchingPresses()` was called.
    public private(set) var pressed: Set<ControllerButton> = []

    /// Where the left stick is pushed, as d-pad directions, kept like `pressed`.
    public private(set) var leftStick: Set<ControllerButton> = []

    @ObservationIgnored private var watchesPresses = false

    @ObservationIgnored private var observers: ObserverBag?

    public init() {
        refresh()
        observers = ObserverBag([.GCControllerDidConnect, .GCControllerDidDisconnect, .GCControllerDidBecomeCurrent,
                                 .GCControllerDidStopBeingCurrent]) { [weak self] in self?.refresh() }
    }

    /// Made-up controllers, for previews, snapshots and tests.
    public init(sample: [ConnectedController], pressed: Set<ControllerButton> = [], leftStick: Set<ControllerButton> = []) {
        controllers = sample
        current = sample.first
        self.pressed = pressed
        self.leftStick = leftStick
        isSample = true
    }

    @ObservationIgnored private var isSample = false

    /// Keeps `pressed` current, while the app is in front. Call it when the screen appears and
    /// `stopWatchingPresses()` when it goes. It takes each pad's `valueChangedHandler`, so it isn't for an app
    /// that sets its own.
    public func startWatchingPresses() {
        guard !isSample else { return }
        watchesPresses = true
        refresh()
    }

    public func stopWatchingPresses() {
        guard !isSample, watchesPresses else { return }
        watchesPresses = false
        for pad in GCController.controllers() { pad.extendedGamepad?.valueChangedHandler = nil }
        pressed = []
        leftStick = []
    }

    private func refresh() {
        // A Siri Remote or a keyboard profile isn't a pad.
        let pads = GCController.controllers().filter { $0.extendedGamepad != nil }
        controllers = pads.map(Self.describe)
        current = (pads.first { $0 === GCController.current } ?? pads.first).map(Self.describe)
        guard watchesPresses else { return }
        for pad in pads {
            pad.extendedGamepad?.valueChangedHandler = { [weak self] _, _ in
                // Called on the pad's handlerQueue, the main one unless the app changes it.
                MainActor.assumeIsolated { self?.readPresses() }
            }
        }
        readPresses()
    }

    private func readPresses() {
        var buttons: Set<ControllerButton> = [], stick: Set<ControllerButton> = []
        for controller in GCController.controllers() {
            buttons.formUnion(ControllerButton.pressed(on: controller))
            if let axes = controller.extendedGamepad?.leftThumbstick {
                stick.formUnion(ControllerButton.directions(x: axes.xAxis.value, y: axes.yAxis.value))
            }
        }
        // Sticks call this all the time: only a change redraws.
        if buttons != pressed { pressed = buttons }
        if stick != leftStick { leftStick = stick }
    }

    private static func describe(_ pad: GCController) -> ConnectedController {
        ConnectedController(name: pad.vendorName, category: pad.productCategory)
    }
}

/// Stops observing when the monitor goes away.
private final class ObserverBag: @unchecked Sendable {
    private let tokens: [NSObjectProtocol]

    init(_ names: [Notification.Name], _ action: @escaping @MainActor @Sendable () -> Void) {
        tokens = names.map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { action() }
            }
        }
    }

    deinit { tokens.forEach(NotificationCenter.default.removeObserver) }
}
