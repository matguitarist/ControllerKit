import ControllerKit

/// Where a `ControllerButtonPicker` hears presses and finds the icons to show. `ControllerMonitor` is one; an app
/// that reads its controllers itself (Attic) hands its presses over through one of its own.
@MainActor
public protocol ControllerPressSource: AnyObject {
    /// Whose icons and names to show; nil for neutral ones.
    var iconFamily: ControllerFamily? { get }
    /// Whether a controller is there to press: without one the picker is a menu alone.
    var hasController: Bool { get }
    /// Calls `action` with the next presses until `stopListening(_:)`; only the last owner listens.
    func listen(_ owner: AnyHashable, _ action: @escaping (ControllerButton) -> Void)
    func stopListening(_ owner: AnyHashable)
}

extension ControllerMonitor: ControllerPressSource {
    public var hasController: Bool { current != nil }

    public func listen(_ owner: AnyHashable, _ action: @escaping (ControllerButton) -> Void) {
        listen(owner) { button, _ in action(button) }
    }
}
