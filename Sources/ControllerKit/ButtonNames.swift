import Foundation

extension ControllerButton {
    /// What the button is called on a `family` controller ("Cross", "LB", "D-pad Up"), in the app's
    /// language. Without a family, where it sits ("Bottom Button"), which fits any controller.
    public func name(on family: ControllerFamily? = nil) -> String {
        switch self {
        case .dpadUp: return String(localized: "D-pad Up", bundle: .module)
        case .dpadDown: return String(localized: "D-pad Down", bundle: .module)
        case .dpadLeft: return String(localized: "D-pad Left", bundle: .module)
        case .dpadRight: return String(localized: "D-pad Right", bundle: .module)
        default: break
        }
        if let printed = family.flatMap({ Self.printed(self, on: $0) }) { return printed }
        return switch self {
        case .bottom: String(localized: "Bottom Button", bundle: .module)
        case .right: String(localized: "Right Button", bundle: .module)
        case .left: String(localized: "Left Button", bundle: .module)
        case .top: String(localized: "Top Button", bundle: .module)
        case .l1: String(localized: "Left Shoulder", bundle: .module)
        case .r1: String(localized: "Right Shoulder", bundle: .module)
        case .l2: String(localized: "Left Trigger", bundle: .module)
        case .r2: String(localized: "Right Trigger", bundle: .module)
        case .l3: String(localized: "Left Stick Press", bundle: .module)
        case .r3: String(localized: "Right Stick Press", bundle: .module)
        case .select: String(localized: "Select Button", bundle: .module)
        case .start: String(localized: "Start Button", bundle: .module)
        case .home: String(localized: "Home Button", bundle: .module)
        case .dpadUp, .dpadDown, .dpadLeft, .dpadRight: ""
        }
    }

    /// The letters and words on the controller itself; nil where there are none.
    private static func printed(_ button: ControllerButton, on family: ControllerFamily) -> String? {
        switch (family, button) {
        case (.playStation, .bottom), (.playStation5, .bottom): String(localized: "Cross", bundle: .module)
        case (.playStation, .right), (.playStation5, .right): String(localized: "Circle", bundle: .module)
        case (.playStation, .left), (.playStation5, .left): String(localized: "Square", bundle: .module)
        case (.playStation, .top), (.playStation5, .top): String(localized: "Triangle", bundle: .module)
        case (.nintendo, .bottom), (.eightBitDo, .bottom): "B"
        case (.nintendo, .right), (.eightBitDo, .right): "A"
        case (.nintendo, .left), (.eightBitDo, .left): "Y"
        case (.nintendo, .top), (.eightBitDo, .top): "X"
        case (_, .bottom): "A"
        case (_, .right): "B"
        case (_, .left): "X"
        case (_, .top): "Y"

        case (.xbox, .l1): "LB"
        case (.xbox, .r1): "RB"
        case (.xbox, .l2): "LT"
        case (.xbox, .r2): "RT"
        case (.nintendo, .l1), (.eightBitDo, .l1): "L"
        case (.nintendo, .r1), (.eightBitDo, .r1): "R"
        case (.nintendo, .l2): "ZL"
        case (.nintendo, .r2): "ZR"
        case (_, .l1): "L1"
        case (_, .r1): "R1"
        case (_, .l2): "L2"
        case (_, .r2): "R2"
        case (.playStation, .l3), (.playStation5, .l3), (.stadia, .l3): "L3"
        case (.playStation, .r3), (.playStation5, .r3), (.stadia, .r3): "R3"

        case (.xbox, .select): String(localized: "View", bundle: .module)
        case (.xbox, .start), (.stadia, .start): String(localized: "Menu", bundle: .module)
        case (.playStation, .select): "Share"
        case (.playStation5, .select): "Create"
        case (.playStation, .start), (.playStation5, .start), (.stadia, .select): "Options"
        case (.nintendo, .select): String(localized: "Minus", bundle: .module)
        case (.nintendo, .start): String(localized: "Plus", bundle: .module)
        case (.eightBitDo, .select): "Select"
        case (.eightBitDo, .start): "Start"
        default: nil
        }
    }

    /// An SF Symbol for the button, for a button with no icon here or text that wants one color.
    public func symbol(on family: ControllerFamily? = nil) -> String {
        switch (family, self) {
        case (_, .dpadUp): "dpad.up.filled"
        case (_, .dpadDown): "dpad.down.filled"
        case (_, .dpadLeft): "dpad.left.filled"
        case (_, .dpadRight): "dpad.right.filled"
        case (_, .l3): "l.joystick.press.down.fill"
        case (_, .r3): "r.joystick.press.down.fill"
        case (_, .home): "house.circle.fill"

        case (nil, .bottom): "circle.grid.cross.down.filled"
        case (nil, .right): "circle.grid.cross.right.filled"
        case (nil, .left): "circle.grid.cross.left.filled"
        case (nil, .top): "circle.grid.cross.up.filled"

        case (.playStation, .bottom), (.playStation5, .bottom): "xmark.circle.fill"
        case (.playStation, .right), (.playStation5, .right): "circle.circle.fill"
        case (.playStation, .left), (.playStation5, .left): "square.circle.fill"
        case (.playStation, .top), (.playStation5, .top): "triangle.circle.fill"
        case (.nintendo, .bottom), (.eightBitDo, .bottom): "b.circle.fill"
        case (.nintendo, .right), (.eightBitDo, .right): "a.circle.fill"
        case (.nintendo, .left), (.eightBitDo, .left): "y.circle.fill"
        case (.nintendo, .top), (.eightBitDo, .top): "x.circle.fill"
        case (_, .bottom): "a.circle.fill"
        case (_, .right): "b.circle.fill"
        case (_, .left): "x.circle.fill"
        case (_, .top): "y.circle.fill"

        case (.xbox, .l1): "lb.rectangle.roundedbottom.fill"
        case (.xbox, .r1): "rb.rectangle.roundedbottom.fill"
        case (.xbox, .l2): "lt.rectangle.roundedtop.fill"
        case (.xbox, .r2): "rt.rectangle.roundedtop.fill"
        case (.nintendo, .l1), (.eightBitDo, .l1): "l.rectangle.roundedbottom.fill"
        case (.nintendo, .r1), (.eightBitDo, .r1): "r.rectangle.roundedbottom.fill"
        case (.nintendo, .l2): "zl.rectangle.roundedtop.fill"
        case (.nintendo, .r2): "zr.rectangle.roundedtop.fill"
        case (_, .l1): "l1.rectangle.roundedbottom.fill"
        case (_, .r1): "r1.rectangle.roundedbottom.fill"
        case (_, .l2): "l2.rectangle.roundedtop.fill"
        case (_, .r2): "r2.rectangle.roundedtop.fill"

        case (.xbox, .select): "rectangle.on.rectangle.circle.fill"
        case (.playStation, .select), (.playStation5, .select): "square.and.arrow.up.circle.fill"
        case (.stadia, .select): "ellipsis.circle.fill"
        case (_, .select): "minus.circle.fill"
        case (.nintendo, .start), (.eightBitDo, .start): "plus.circle.fill"
        case (_, .start): "line.3.horizontal.circle.fill"
        }
    }
}
