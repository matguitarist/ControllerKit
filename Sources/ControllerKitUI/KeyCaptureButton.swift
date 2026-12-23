import ControllerKit
import SwiftUI

/// Captures a keyboard key press and maps it to its SDL key name (`SDLKeyboard`).
/// Click to enter listening mode, then press any mapped key to assign it, or press Escape to cancel.
public struct KeyCaptureButton: View {
    private let title: String
    @Binding private var selection: String?
    private let externalListening: Binding<Bool>?
    private let allowsNone: Bool
    @State private var internalListening = false
    @State private var keyMonitor = LocalKeyMonitor()

    /// Creates a key-capture button whose listening state is coordinated externally (for example, one row at a time).
    public init(_ title: String, selection: Binding<String?>, isListening: Binding<Bool>, allowsNone: Bool = true) {
        self.title = title
        _selection = selection
        self.externalListening = isListening
        self.allowsNone = allowsNone
    }

    /// Creates a self-contained key-capture button managing its own listening state.
    public init(_ title: String, selection: Binding<String?>, allowsNone: Bool = true) {
        self.title = title
        _selection = selection
        self.externalListening = nil
        self.allowsNone = allowsNone
    }

    private var isListening: Bool {
        get { externalListening?.wrappedValue ?? internalListening }
        nonmutating set {
            if let externalListening {
                externalListening.wrappedValue = newValue
            } else {
                internalListening = newValue
            }
        }
    }

    public var body: some View {
        Button {
            isListening.toggle()
        } label: {
            label
        }
        .buttonStyle(.bordered)
        .fixedSize()
        .contextMenu {
            if allowsNone, selection != nil {
                Button {
                    selection = nil
                    isListening = false
                } label: {
                    Text("Clear", bundle: .module)
                }
            }
        }
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(accessibilityValue)
        .onChange(of: isListening, initial: true) { _, listens in
            guard listens else {
                keyMonitor.stop()
                return
            }
            keyMonitor.start { keyCode in
                if keyCode == 53 {
                    isListening = false
                    return true
                }
                if let name = SDLKeyboard.keyName(forMacKeyCode: keyCode) {
                    selection = name
                    isListening = false
                }
                return true
            }
        }
        .onDisappear {
            keyMonitor.stop()
            if isListening { isListening = false }
        }
    }

    @ViewBuilder private var label: some View {
        if isListening {
            Text("Press a key…", bundle: .module)
        } else if let selection, !selection.isEmpty {
            KeyCap(selection)
        } else {
            Text("Not set", bundle: .module)
        }
    }

    private var accessibilityValue: Text {
        if isListening {
            Text("Press a key…", bundle: .module)
        } else if let selection, !selection.isEmpty {
            Text(verbatim: selection)
        } else {
            Text("Not set", bundle: .module)
        }
    }
}
