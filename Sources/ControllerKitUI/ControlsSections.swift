import ControllerKit
import SwiftUI

// Settings › Controls is laid out the same in every app: Controllers (what's connected, the button icons), then
// Buttons (`ButtonMappingSection`), then the app's own options.

/// The connected controllers and the button icons, first on the page. `content` adds rows of the app's own (pads
/// the app reads itself). For a Form.
public struct ControllersSection<Content: View>: View {
    private let monitor: ControllerMonitor
    private let accent: Color?
    private let showsIconsPicker: Bool
    private let footer: Text?
    private let content: Content

    public init(_ monitor: ControllerMonitor, accent: Color? = nil, showsIconsPicker: Bool = true, footer: Text? = nil,
                @ViewBuilder content: () -> Content) {
        self.monitor = monitor
        self.accent = accent
        self.showsIconsPicker = showsIconsPicker
        self.footer = footer
        self.content = content()
    }

    public var body: some View {
        Section {
            ConnectedControllersList(monitor, accent: accent)
            content
            if showsIconsPicker { ControllerIconsPicker(selection: Bindable(monitor).chosenIcons) }
        } header: {
            Text("Controllers", bundle: .module)
        } footer: {
            if let footer { footer }
        }
    }
}

extension ControllersSection where Content == EmptyView {
    public init(_ monitor: ControllerMonitor, accent: Color? = nil, showsIconsPicker: Bool = true, footer: Text? = nil) {
        self.init(monitor, accent: accent, showsIconsPicker: showsIconsPicker, footer: footer) { EmptyView() }
    }
}

/// One of the game's buttons in `ButtonMappingSection`: its name ("B") and what it does ("Jump"), the key that plays
/// it when the game reads the keyboard, and the controller button that does (a `ControllerButtonPicker`).
public struct ButtonMappingRow: Identifiable {
    public let id: String
    public let title: String
    public let action: String?
    public let isPressed: Bool
    public let keyboard: AnyView?
    public let controller: AnyView

    public init<Controller: View>(id: String, title: String, action: String? = nil, isPressed: Bool = false,
                                  @ViewBuilder controller: () -> Controller) {
        self.id = id
        self.title = title
        self.action = action
        self.isPressed = isPressed
        self.keyboard = nil
        self.controller = AnyView(controller())
    }

    public init<Keyboard: View, Controller: View>(id: String, title: String, action: String? = nil, isPressed: Bool = false,
                                                  @ViewBuilder keyboard: () -> Keyboard, @ViewBuilder controller: () -> Controller) {
        self.id = id
        self.title = title
        self.action = action
        self.isPressed = isPressed
        self.keyboard = AnyView(keyboard())
        self.controller = AnyView(controller())
    }
}

/// What the swap button trades.
public enum ButtonSwap: Sendable {
    /// A and B, X and Y: a Super Nintendo layout.
    case faceButtons
    /// A and B alone: a Game Boy's.
    case ab

    var title: Text {
        switch self {
        case .faceButtons: Text("Swap A/B and X/Y", bundle: .module)
        case .ab: Text("Swap A and B", bundle: .module)
        }
    }

    var help: Text {
        switch self {
        case .faceButtons: Text("Trades the controller's buttons for A and B, and for X and Y.", bundle: .module)
        case .ab: Text("Trades the controller's buttons for A and B.", bundle: .module)
        }
    }
}

/// The game's buttons and the controller button (and key) for each: the same table in every app. Players get tabs
/// when there are several; Swap sits at the bottom left, Restore Defaults at the bottom right. For a Form.
public struct ButtonMappingSection<Player: Hashable>: View {
    private let rows: [ButtonMappingRow]
    private let players: [(id: Player, title: String)]
    @Binding private var player: Player
    private let controllerCaption: String?
    private let swap: (kind: ButtonSwap, action: () -> Void)?
    private let restore: () -> Void
    private let canRestore: Bool
    private let accent: Color?
    private let footer: Text

    /// - Parameters:
    ///   - players: a tab for each, above the table, when there are two or more.
    ///   - controllerCaption: under the Controller column's title, such as the controller whose buttons these are.
    ///   - footer: below the section; `ButtonMappingSection.defaultFooter` says how to change a button.
    public init(rows: [ButtonMappingRow], players: [(id: Player, title: String)], player: Binding<Player>,
                controllerCaption: String? = nil, swap: (kind: ButtonSwap, action: () -> Void)?,
                restore: @escaping () -> Void, canRestore: Bool, accent: Color? = nil, footer: Text = Self.defaultFooter) {
        self.rows = rows
        self.players = players
        _player = player
        self.controllerCaption = controllerCaption
        self.swap = swap
        self.restore = restore
        self.canRestore = canRestore
        self.accent = accent
        self.footer = footer
    }

    public static var defaultFooter: Text {
        Text("Click a button, then press the new one on a controller, or choose it from its menu.", bundle: .module)
    }

    private var showsKeyboard: Bool { rows.contains { $0.keyboard != nil } }

    public var body: some View {
        Section {
            if players.count > 1 {
                Picker(selection: $player) {
                    ForEach(players, id: \.id) { Text(verbatim: $0.title).tag($0.id) }
                } label: {
                    Text("Player", bundle: .module)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 6) {
                GridRow(alignment: .firstTextBaseline) {
                    Text("Button", bundle: .module)
                    if showsKeyboard { Text("Keyboard", bundle: .module) }
                    VStack(alignment: .leading) {
                        Text("Controller", bundle: .module)
                        if let controllerCaption {
                            Text(verbatim: controllerCaption)
                                .font(.caption)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .help(controllerCaption)
                        }
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                ForEach(rows) { row in
                    GridRow(alignment: .firstTextBaseline) {
                        HStack(spacing: 6) {
                            Text(verbatim: row.title)
                                .foregroundStyle(row.isPressed ? (accent.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.tint)) : AnyShapeStyle(.primary))
                            if let action = row.action { Text(verbatim: action).foregroundStyle(.secondary) }
                        }
                        .accessibilityElement(children: .combine)
                        if showsKeyboard { row.keyboard ?? AnyView(Color.clear.frame(width: 0, height: 0)) }
                        row.controller
                    }
                }
            }
            HStack {
                if let swap {
                    Button(action: swap.action) { swap.kind.title }
                        .help(swap.kind.help)
                }
                Spacer()
                Button(action: restore) { Text("Restore Defaults", bundle: .module) }
                    .disabled(!canRestore)
            }
        } header: {
            Text("Buttons", bundle: .module)
        } footer: {
            footer
        }
    }
}

/// For a game with one player.
public enum SinglePlayer: Hashable { case one }

extension ButtonMappingSection where Player == SinglePlayer {
    public init(rows: [ButtonMappingRow], controllerCaption: String? = nil, swap: (kind: ButtonSwap, action: () -> Void)?,
                restore: @escaping () -> Void, canRestore: Bool, accent: Color? = nil, footer: Text = Self.defaultFooter) {
        self.init(rows: rows, players: [], player: .constant(.one), controllerCaption: controllerCaption, swap: swap,
                  restore: restore, canRestore: canRestore, accent: accent, footer: footer)
    }
}
