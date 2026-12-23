import AppKit
import Foundation

/// Installs an AppKit local keyDown monitor while active and guarantees teardown on stop or deallocation.
@MainActor
final class LocalKeyMonitor {
    private let box = TokenBox()

    /// Starts listening for `.keyDown` events. Return `true` from `handler` to consume the event, `false` to pass it through.
    func start(handler: @escaping @MainActor (UInt16) -> Bool) {
        stop()
        let token = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let keyCode = event.keyCode
            if Thread.isMainThread {
                let handled = MainActor.assumeIsolated { handler(keyCode) }
                return handled ? nil : event
            }
            return event
        }
        box.set(token)
    }

    func stop() {
        box.clear()
    }
}

private final class TokenBox: @unchecked Sendable {
    private let lock = NSLock()
    private var token: Any?

    func set(_ newToken: Any?) {
        lock.lock()
        let old = token
        token = newToken
        lock.unlock()
        if let old { remove(old) }
    }

    func clear() {
        set(nil)
    }

    private func remove(_ token: Any) {
        if Thread.isMainThread {
            NSEvent.removeMonitor(token)
        } else {
            nonisolated(unsafe) let token = token
            DispatchQueue.main.async { NSEvent.removeMonitor(token) }
        }
    }

    deinit {
        clear()
    }
}
