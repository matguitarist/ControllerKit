import ControllerKit
import SwiftUI

/// Chooses a controller button: click it, then press the new one, or open its menu. Without a controller it's the
/// menu alone. A `ControllerMonitor` must be watching presses.
public struct ControllerButtonPicker: View {
    private let title: String
    private let monitor: any ControllerPressSource
    private let choices: [ControllerButton]
    private let unknown: String?
    private let allowsNone: Bool
    @Binding private var selection: ControllerButton?
    @Binding private var isListening: Bool
    @State private var owner = UUID()
    @State private var escapeMonitor = LocalKeyMonitor()

    /// - Parameters:
    ///   - title: what the button is for, read by VoiceOver.
    ///   - selection: nil when nothing is assigned.
    ///   - isListening: whether it's waiting for a press; the app makes sure one at a time is.
    ///   - unknown: shown for nil when something this list doesn't know is assigned.
    public init(_ title: String, selection: Binding<ControllerButton?>, isListening: Binding<Bool>, monitor: ControllerMonitor,
                choices: [ControllerButton] = ControllerButton.allCases, unknown: String? = nil) {
        self.init(title, selection: selection, isListening: isListening, source: monitor, choices: choices, unknown: unknown)
    }

    /// For presses from elsewhere than a `ControllerMonitor`.
    ///   - allowsNone: whether the menu offers Not set.
    public init(_ title: String, selection: Binding<ControllerButton?>, isListening: Binding<Bool>, source: any ControllerPressSource,
                choices: [ControllerButton] = ControllerButton.allCases, unknown: String? = nil, allowsNone: Bool = true) {
        self.title = title
        _selection = selection
        _isListening = isListening
        self.monitor = source
        self.choices = choices
        self.unknown = unknown
        self.allowsNone = allowsNone
    }

    public var body: some View {
        Group {
            if !monitor.hasController {
                Menu { items } label: { label }
            } else {
                Menu { items } label: { label } primaryAction: { isListening.toggle() }
            }
        }
        .menuStyle(.button)
        .fixedSize()
        .accessibilityLabel(Text(verbatim: title))
        .onChange(of: monitor.hasController, initial: true) { _, hasController in
            if !hasController, isListening { isListening = false }
        }
        .onChange(of: isListening, initial: true) { _, listens in
            guard listens, monitor.hasController else {
                escapeMonitor.stop()
                monitor.stopListening(owner)
                if listens, !monitor.hasController { isListening = false }
                return
            }
            monitor.listen(owner) { button in
                // Not one the app can assign (Home, often): keep waiting.
                guard choices.contains(button) else { return }
                selection = button
                isListening = false
            }
            escapeMonitor.start { keyCode in
                guard keyCode == 53 else { return false }
                isListening = false
                return true
            }
        }
        .onDisappear {
            escapeMonitor.stop()
            monitor.stopListening(owner)
            if isListening { isListening = false }
        }
    }

    @ViewBuilder private var label: some View {
        if isListening {
            Text("Press a button…", bundle: .module)
        } else if let selection {
            ControllerButtonLabel(selection, on: monitor.iconFamily)
        } else if let unknown {
            Text(verbatim: unknown)
        } else {
            Text("Not set", bundle: .module)
        }
    }

    private var menuSelection: Binding<ControllerButton?> {
        Binding(
            get: { selection },
            set: { newValue in
                selection = newValue
                isListening = false
            }
        )
    }

    private var items: some View {
        Picker(selection: menuSelection) {
            ForEach(choices) { button in
                ControllerButtonLabel(button, on: monitor.iconFamily).tag(ControllerButton?.some(button))
            }
            if allowsNone { Text("Not set", bundle: .module).tag(ControllerButton?.none) }
        } label: {
            Text(verbatim: title)
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }
}

/// Automatic, or the icons of one family whatever the controller says it is.
public struct ControllerIconsPicker: View {
    @Binding private var selection: ControllerFamily?

    public init(selection: Binding<ControllerFamily?>) { _selection = selection }

    public var body: some View {
        Picker(selection: $selection) {
            Text("Automatic", bundle: .module).tag(ControllerFamily?.none)
            Divider()
            ForEach(ControllerFamily.allCases) { Text(verbatim: $0.title).tag(ControllerFamily?.some($0)) }
        } label: {
            Text("Button icons", bundle: .module)
        }
    }
}
