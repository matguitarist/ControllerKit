import ControllerKit
import SwiftUI

/// A row for each connected controller: its name, its battery and, in an app with several players, whose it is.
/// A row lights up while its controller is used, to tell two of the same model apart. For a Form's section.
public struct ConnectedControllersList: View {
    private let monitor: ControllerMonitor
    private let accent: Color?

    public init(_ monitor: ControllerMonitor, accent: Color? = nil) {
        self.monitor = monitor
        self.accent = accent
    }

    private var activeStyle: AnyShapeStyle {
        accent.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.tint)
    }

    public var body: some View {
        if monitor.controllers.isEmpty {
            Text("No controller connected", bundle: .module).foregroundStyle(.secondary)
        }
        ForEach(monitor.controllers) { controller in
            LabeledContent {
                HStack(spacing: 12) {
                    if let battery = controller.battery { ControllerBatteryView(battery) }
                    if monitor.playerCount > 1 { playerPicker(controller) }
                }
            } label: {
                Label {
                    Text(verbatim: controller.name ?? controller.family.title)
                } icon: {
                    ControllerPicture(controller.family)
                        .foregroundStyle(isUsed(controller) ? activeStyle : AnyShapeStyle(.secondary))
                }
            }
        }
    }

    private func isUsed(_ controller: ConnectedController) -> Bool {
        !monitor.pressed(on: controller).isEmpty || !monitor.leftStick(on: controller).isEmpty
    }

    private func playerPicker(_ controller: ConnectedController) -> some View {
        Picker(selection: Binding { controller.player } set: { if let player = $0 { monitor.setPlayer(player, for: controller) } }) {
            ForEach(1...monitor.playerCount, id: \.self) { player in
                Text("Player \(player)", bundle: .module).tag(Int?.some(player))
            }
            if controller.player == nil { Text("No player", bundle: .module).tag(Int?.none) }
        } label: {
            Text("Player", bundle: .module)
        }
        .labelsHidden()
        .fixedSize()
    }
}

/// A controller's battery: its level as a symbol and a percentage, red when it's low.
public struct ControllerBatteryView: View {
    private let battery: ControllerBattery

    public init(_ battery: ControllerBattery) { self.battery = battery }

    public var body: some View {
        HStack(spacing: 4) {
            Text(battery.level, format: .percent.precision(.fractionLength(0))).monospacedDigit()
            Image(systemName: battery.symbol)
        }
        .foregroundStyle(battery.isLow ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(battery.isCharging ? Text("Battery, charging", bundle: .module) : Text("Battery", bundle: .module))
        .accessibilityValue(Text(battery.level, format: .percent.precision(.fractionLength(0))))
    }
}
