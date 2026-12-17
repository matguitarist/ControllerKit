import Foundation

/// Which controller is which player. A new one takes the first free place, so one that drops out and comes back
/// finds its own again; with every place taken it waits for one.
public struct PlayerSlots: Equatable, Sendable {
    private var slots: [UUID?]

    public init(count: Int) { slots = Array(repeating: nil, count: max(count, 0)) }

    public var count: Int { slots.count }

    /// Keeps the controllers still there, then seats the new ones in order.
    public mutating func update(connected: [UUID]) {
        for index in slots.indices where slots[index].map({ !connected.contains($0) }) ?? false { slots[index] = nil }
        for id in connected where !slots.contains(id) {
            guard let free = slots.firstIndex(of: nil) else { return }
            slots[free] = id
        }
    }

    /// The player (from 1) of a controller.
    public func player(of id: UUID) -> Int? { slots.firstIndex(of: id).map { $0 + 1 } }

    /// Makes a controller this player; the one who was trades places with it.
    public mutating func move(_ id: UUID, to player: Int) {
        guard slots.indices.contains(player - 1) else { return }
        let other = slots[player - 1]
        if let old = slots.firstIndex(of: id) { slots[old] = other }
        slots[player - 1] = id
    }
}
