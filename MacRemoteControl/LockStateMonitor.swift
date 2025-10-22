import Foundation

/// Monitors the macOS screen lock state via distributed notifications.
/// - Listens for `com.apple.screenIsLocked` and `com.apple.screenIsUnlocked`.
/// - Exposes a thread-safe `isLocked` property.
final class LockStateMonitor {
    static let shared = LockStateMonitor()

    private let center = DistributedNotificationCenter.default()
    private let lockQueue = DispatchQueue(label: "LockStateMonitor.queue", qos: .utility)
    private var _isLocked: Bool = false

    /// Current screen lock state
    var isLocked: Bool {
        get { lockQueue.sync { _isLocked } }
        set { lockQueue.sync { _isLocked = newValue } }
    }

    private init() {
        // Register for lock/unlock notifications
        center.addObserver(self,
                           selector: #selector(handleLocked),
                           name: NSNotification.Name("com.apple.screenIsLocked"),
                           object: nil)

        center.addObserver(self,
                           selector: #selector(handleUnlocked),
                           name: NSNotification.Name("com.apple.screenIsUnlocked"),
                           object: nil)
    }

    deinit {
        center.removeObserver(self)
    }

    @objc private func handleLocked(_ note: Notification) {
        isLocked = true
    }

    @objc private func handleUnlocked(_ note: Notification) {
        isLocked = false
    }
}
