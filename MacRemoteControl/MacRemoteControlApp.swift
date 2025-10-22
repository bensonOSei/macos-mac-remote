import SwiftUI

@main
struct MacRemoteControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var menuBarController: MenuBarController!
    var networkManager: NetworkManager!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon - we only want menu bar presence
        NSApp.setActivationPolicy(.accessory)
        
        // Initialize DeviceManager early
        _ = DeviceManager.shared
        
        // Create menu bar icon
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "laptopcomputer.and.iphone", accessibilityDescription: "Mac Remote Control")
        }
        
        // Initialize menu bar controller
        menuBarController = MenuBarController(statusItem: statusItem)
        
        // Initialize and start network manager
        let commandExecutor = CommandExecutor(
            actionExecutor: menuBarController.actionExecutor,
            notificationManager: menuBarController.notificationManager,
            password: "remote123" // Default password - user can change in settings
        )
        
        networkManager = NetworkManager(commandExecutor: commandExecutor, port: 8888)
        menuBarController.networkManager = networkManager
        
        // Start the server
        networkManager.startServer()
        
        print("✓ Mac Remote Control started")
    }
}
