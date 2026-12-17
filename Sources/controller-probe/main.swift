import ControllerKit
import Foundation
import GameController

// swift run controller-probe: what macOS says about each connected controller, then every press, by place.
// Control-C stops it.

setvbuf(stdout, nil, _IOLBF, 0)
GCController.shouldMonitorBackgroundEvents = true

@MainActor func watch(_ controller: GCController) {
    let family = ControllerFamily.detect(name: controller.vendorName, category: controller.productCategory)
    print("Connected: name=\(controller.vendorName ?? "nil") category=\(controller.productCategory) family=\(family.title)")
    guard let pad = controller.extendedGamepad else { return print("  not a full gamepad") }
    let inputs: [(ControllerButton, GCControllerButtonInput?)] = [
        (.bottom, pad.buttonA), (.right, pad.buttonB), (.left, pad.buttonX), (.top, pad.buttonY),
        (.l1, pad.leftShoulder), (.r1, pad.rightShoulder), (.l2, pad.leftTrigger), (.r2, pad.rightTrigger),
        (.l3, pad.leftThumbstickButton), (.r3, pad.rightThumbstickButton),
        (.select, pad.buttonOptions), (.start, pad.buttonMenu), (.home, pad.buttonHome),
        (.dpadUp, pad.dpad.up), (.dpadDown, pad.dpad.down), (.dpadLeft, pad.dpad.left), (.dpadRight, pad.dpad.right),
    ]
    for (button, input) in inputs {
        input?.pressedChangedHandler = { _, _, pressed in
            if pressed { print("  \(button.rawValue): \(button.name(on: family)), SDL source \(button.sdlSource(on: family))") }
        }
    }
}

NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { note in
    nonisolated(unsafe) let controller = note.object as? GCController
    MainActor.assumeIsolated { if let controller { watch(controller) } }
}
print("Waiting for controllers. Press buttons to check them.")
RunLoop.main.run()
