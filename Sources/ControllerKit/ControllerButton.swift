import Foundation

/// A button on a controller, named by where it sits, so it means the same on every one: Xbox's A,
/// PlayStation's Cross and Switch's B are all `bottom`. The raw values match Attic's `PhysicalButton`.
public enum ControllerButton: String, Sendable, Codable, CaseIterable, Hashable, Identifiable {
    case bottom, right, left, top
    case l1, r1, l2, r2, l3, r3
    case select, start, home
    case dpadUp, dpadDown, dpadLeft, dpadRight

    public var id: String { rawValue }

    /// The button an SDL2 gamepad source means ("a", "leftshoulder", "lefttrigger+") on a `family` controller.
    ///
    /// SDL2 reports face buttons by the letter printed on them, not by place, on pads laid out like
    /// Nintendo's (SDL_HINT_GAMECONTROLLER_USE_BUTTON_LABELS, on by default): "a" is then the right button.
    /// Pass `byLabel: false` for a program that turns the hint off.
    public init?(sdlSource: String, on family: ControllerFamily? = nil, byLabel: Bool = true) {
        let source = sdlSource.lowercased()
        guard let button = Self.allCases.first(where: { $0.positionalSDLSource == source }) else { return nil }
        self = byLabel && family?.hasNintendoLayout == true ? button.swappedFace : button
    }

    /// The SDL2 gamepad source for this button; the inverse of `init(sdlSource:on:byLabel:)`.
    public func sdlSource(on family: ControllerFamily? = nil, byLabel: Bool = true) -> String {
        (byLabel && family?.hasNintendoLayout == true ? swappedFace : self).positionalSDLSource
    }

    private var positionalSDLSource: String {
        switch self {
        case .bottom: "a"
        case .right: "b"
        case .left: "x"
        case .top: "y"
        case .l1: "leftshoulder"
        case .r1: "rightshoulder"
        case .l2: "lefttrigger+"
        case .r2: "righttrigger+"
        case .l3: "leftstick"
        case .r3: "rightstick"
        case .select: "back"
        case .start: "start"
        case .home: "guide"
        case .dpadUp: "dpup"
        case .dpadDown: "dpdown"
        case .dpadLeft: "dpleft"
        case .dpadRight: "dpright"
        }
    }

    /// A and B, X and Y trade places between Xbox's layout and Nintendo's.
    private var swappedFace: ControllerButton {
        switch self {
        case .bottom: .right
        case .right: .bottom
        case .left: .top
        case .top: .left
        default: self
        }
    }
}
