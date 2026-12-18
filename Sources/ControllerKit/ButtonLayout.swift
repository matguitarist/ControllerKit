import Foundation

/// Which face button confirms and which goes back: the one real difference between the controllers people grow up
/// with. Raw values match what Attic saved before this moved here.
public enum ButtonLayout: String, Sendable, Codable, CaseIterable, Hashable {
    /// Xbox and PlayStation: the bottom button (A, Cross) confirms, the right one (B, Circle) goes back.
    case classic
    /// Nintendo: the right button (A) confirms, the bottom one (B) goes back.
    case nintendo

    public var confirm: ControllerButton { self == .classic ? .bottom : .right }
    public var back: ControllerButton { self == .classic ? .right : .bottom }

    /// The one a controller's own console uses: Nintendo's for a Switch or an 8BitDo pad, the classic one otherwise.
    public static func native(for family: ControllerFamily?) -> ButtonLayout {
        family?.hasNintendoLayout == true ? .nintendo : .classic
    }
}
