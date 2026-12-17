import Foundation

/// A choice kept for each controller model, such as its button mapping, with a shared one for the rest. Codable,
/// for the app to save where it likes.
public struct PerController<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    /// For a controller without its own, and when none is connected.
    public var shared: Value
    private var own: [String: Value] = [:]
    /// The model used last, for an app that has to choose before a controller is turned on.
    private var lastUsed: String?

    public init(shared: Value) { self.shared = shared }

    public subscript(controller: ConnectedController?) -> Value {
        get { controller.flatMap { own[$0.modelKey] } ?? shared }
        set {
            if let controller { own[controller.modelKey] = newValue } else { shared = newValue }
        }
    }

    public func hasOwn(_ controller: ConnectedController) -> Bool { own[controller.modelKey] != nil }

    /// Remembers the controller in use, if there's one.
    public mutating func use(_ controller: ConnectedController?) {
        if let controller { lastUsed = controller.modelKey }
    }

    /// The value for the controller `use` was last called with.
    public var lastUsedValue: Value { lastUsed.flatMap { own[$0] } ?? shared }

    /// The choices saved in a JSON file, or nil without one that can be read.
    public static func load(from file: URL) -> PerController? {
        (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(PerController.self, from: $0) }
    }

    public func save(to file: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: file, options: .atomic)
    }
}

extension Dictionary where Value: Equatable {
    /// Gives `key` a value; the key that had it gets this one's old value, so no two share one. `unassigned` is
    /// the value several may have ("none").
    public mutating func trade(_ value: Value, to key: Key, unassigned: Value) {
        let old = self[key] ?? unassigned
        if value != unassigned {
            for other in keys where other != key && self[other] == value { self[other] = old }
        }
        self[key] = value
    }
}
