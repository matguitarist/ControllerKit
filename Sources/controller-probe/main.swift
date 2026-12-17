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
    let inputs = ControllerButton.inputs(of: controller)
    if inputs.isEmpty { print("  not a full gamepad") }
    for (button, input) in inputs {
        let symbol = input.sfSymbolsName ?? "nil"
        input.pressedChangedHandler = { _, _, pressed in
            if pressed { print("  \(button.rawValue): \(button.name(on: family)), SDL source \(button.sdlSource(on: family)), macOS symbol \(symbol)") }
        }
    }
}

NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { note in
    nonisolated(unsafe) let controller = note.object as? GCController
    MainActor.assumeIsolated { if let controller { watch(controller) } }
}
print("Waiting for controllers. Press buttons to check them.")
RunLoop.main.run()
