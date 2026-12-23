import GameController

extension ControllerButton {
    /// The buttons held down on `controller`, requiring analog triggers to reach `triggerThreshold`.
    public static func pressed(on controller: GCController, triggerThreshold: Float = 0.5) -> Set<ControllerButton> {
        pressed(in: inputs(of: controller), triggerThreshold: triggerThreshold)
    }

    /// Reads pressed buttons from pre-cached controller inputs without re-detecting the controller family.
    static func pressed(in inputs: [(button: ControllerButton, input: GCControllerButtonInput)],
                        triggerThreshold: Float = 0.5) -> Set<ControllerButton> {
        var result: Set<ControllerButton> = []
        for (button, input) in inputs {
            if isInputPressed(button, value: input.value, isPressed: input.isPressed, triggerThreshold: triggerThreshold) {
                result.insert(button)
            }
        }
        return result
    }

    /// Analog triggers (`l2`/`r2`) require `value >= triggerThreshold` to avoid drift phantom presses;
    /// digital buttons use GameController's `isPressed`.
    static func isInputPressed(_ button: ControllerButton, value: Float, isPressed: Bool,
                               triggerThreshold: Float = 0.5) -> Bool {
        if button == .l2 || button == .r2 {
            return value > 0 && value >= triggerThreshold
        }
        return isPressed
    }

    /// A stick's position (-1 to 1, up and right positive) as d-pad directions: two on a diagonal.
    /// The threshold is gbarecomp's dead zone, so a screen and the game agree.
    public static func directions(x: Float, y: Float, threshold: Float = 0.3) -> Set<ControllerButton> {
        var held: Set<ControllerButton> = []
        if y >= threshold { held.insert(.dpadUp) }
        if y <= -threshold { held.insert(.dpadDown) }
        if x <= -threshold { held.insert(.dpadLeft) }
        if x >= threshold { held.insert(.dpadRight) }
        return held
    }

    /// Every button `controller` has, with GameController's input for it.
    public static func inputs(of controller: GCController,
                              family: ControllerFamily? = nil) -> [(button: ControllerButton, input: GCControllerButtonInput)] {
        guard let pad = controller.extendedGamepad else { return [] }
        let resolvedFamily = family ?? ControllerFamily.detect(name: controller.vendorName, category: controller.productCategory)
        let faces = [(ControllerButton.bottom, pad.buttonA), (.right, pad.buttonB), (.left, pad.buttonX), (.top, pad.buttonY)]
            .map { (button: face(symbol: $1.sfSymbolsName, place: $0, on: resolvedFamily), input: $1) }
        let others: [(ControllerButton, GCControllerButtonInput?)] = [
            (.l1, pad.leftShoulder), (.r1, pad.rightShoulder), (.l2, pad.leftTrigger), (.r2, pad.rightTrigger),
            (.l3, pad.leftThumbstickButton), (.r3, pad.rightThumbstickButton),
            (.select, pad.buttonOptions), (.start, pad.buttonMenu), (.home, pad.buttonHome),
            (.dpadUp, pad.dpad.up), (.dpadDown, pad.dpad.down), (.dpadLeft, pad.dpad.left), (.dpadRight, pad.dpad.right),
        ]
        return faces + others.compactMap { button, input in input.map { (button: button, input: $0) } }
    }

    /// Which face button this is. GameController's header places A at the bottom, but on Nintendo's layout go by
    /// the letter it says is printed there ("a.circle"), so A is the one on the right whatever it calls it.
    static func face(symbol: String?, place: ControllerButton, on family: ControllerFamily) -> ControllerButton {
        guard family.hasNintendoLayout, let letter = symbol?.split(separator: ".").first else { return place }
        return switch letter {
        case "a": .right
        case "b": .bottom
        case "x": .top
        case "y": .left
        default: place
        }
    }
}
