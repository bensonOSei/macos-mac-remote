import Cocoa
import UserNotifications

class NotificationManager: NSObject {
    
    override init() {
        super.init()
        requestNotificationPermissions()
    }
    
    /// Request permission to show notifications
    func requestNotificationPermissions() {
        let center = UNUserNotificationCenter.current()
        
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("✓ Notification permission granted")
            } else if let error = error {
                print("✗ Notification permission error: \(error.localizedDescription)")
            }
        }
    }
    
    /// Show a notification
    func showNotification(title: String, body: String, identifier: String = UUID().uuidString) {
        let center = UNUserNotificationCenter.current()
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        // Create trigger (immediate)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        
        // Create request
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        // Add notification
        center.add(request) { error in
            if let error = error {
                print("✗ Failed to show notification: \(error.localizedDescription)")
            }
        }
    }
    
    /// Show a notification for app quit action
    func notifyAppQuit(appName: String) {
        showNotification(
            title: "App Quit",
            body: "\(appName) has been quit"
        )
    }
    
    /// Show a notification for sleep action
    func notifySleep() {
        showNotification(
            title: "Mac Sleeping",
            body: "Your Mac is going to sleep"
        )
    }
    
    /// Show a notification for lock action
    func notifyLock() {
        showNotification(
            title: "Screen Locked",
            body: "Your Mac screen has been locked"
        )
    }
    
    /// Show a notification for remote command
    func notifyRemoteCommand(action: String, source: String = "iPhone") {
        showNotification(
            title: "Remote Command",
            body: "\(source) executed: \(action)"
        )
    }
}
