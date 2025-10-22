import Cocoa

class MenuBarController {
    let statusItem: NSStatusItem
    let actionExecutor: ActionExecutor // Made public for CommandExecutor
    let notificationManager: NotificationManager // Made public for CommandExecutor
    var networkManager: NetworkManager? // For network control
    
    init(statusItem: NSStatusItem) {
        self.statusItem = statusItem
        self.actionExecutor = ActionExecutor()
        self.notificationManager = NotificationManager()
        
        setupMenu()
    }
    
    func setupMenu() {
        let menu = NSMenu()
        
        // Header
        menu.addItem(NSMenuItem(title: "Mac Remote Control", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        
        // Actions section
        let sleepItem = NSMenuItem(title: "Put Mac to Sleep", action: #selector(handleSleep), keyEquivalent: "s")
        sleepItem.target = self
        menu.addItem(sleepItem)
        
        let lockItem = NSMenuItem(title: "Lock Screen", action: #selector(handleLock), keyEquivalent: "l")
        lockItem.target = self
        menu.addItem(lockItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Running apps submenu
        let appsItem = NSMenuItem(title: "Quit App", action: nil, keyEquivalent: "")
        appsItem.submenu = createAppsMenu()
        menu.addItem(appsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Network status
        let serverStatusItem = NSMenuItem(title: "Server Status...", action: #selector(showServerStatus), keyEquivalent: "")
        serverStatusItem.target = self
        menu.addItem(serverStatusItem)
        
        // Paired devices management
        let pairedDevicesItem = NSMenuItem(title: "Manage Paired Devices...", action: #selector(managePairedDevices), keyEquivalent: "")
        pairedDevicesItem.target = self
        menu.addItem(pairedDevicesItem)
        
        // Settings and quit
        let permissionsItem = NSMenuItem(title: "Check Permissions...", action: #selector(checkPermissions), keyEquivalent: "")
        permissionsItem.target = self
        menu.addItem(permissionsItem)
        
        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let quitItem = NSMenuItem(title: "Quit Mac Remote Control", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        
        statusItem.menu = menu
    }
    
    func createAppsMenu() -> NSMenu {
        let menu = NSMenu()
        
        // Get all running apps
        let runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular } // Only show regular apps
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
        
        for app in runningApps {
            if let appName = app.localizedName {
                let item = NSMenuItem(title: appName, action: #selector(handleQuitApp(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = app.bundleIdentifier
                menu.addItem(item)
            }
        }
        
        if menu.items.isEmpty {
            menu.addItem(NSMenuItem(title: "No running apps", action: nil, keyEquivalent: ""))
        }
        
        return menu
    }
    
    @objc func handleSleep() {
        notificationManager.showNotification(title: "Putting Mac to Sleep", body: "Your Mac will sleep now")
        actionExecutor.sleepMac()
    }
    
    @objc func handleLock() {
        notificationManager.showNotification(title: "Locking Screen", body: "Your Mac screen is being locked")
        actionExecutor.lockScreen()
    }
    
    @objc func handleQuitApp(_ sender: NSMenuItem) {
        guard let bundleId = sender.representedObject as? String else { return }
        let appName = sender.title
        
        notificationManager.showNotification(title: "Quitting App", body: "Quitting \(appName)...")
        actionExecutor.quitApp(bundleIdentifier: bundleId)
        
        // Refresh menu after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.setupMenu()
        }
    }
    
    @objc func managePairedDevices() {
        let devices = DeviceManager.shared.getPairedDevices()
        
        let alert = NSAlert()
        alert.messageText = "Paired Devices"
        
        if devices.isEmpty {
            alert.informativeText = "No devices are currently paired.\n\nWhen a new device tries to connect, you'll be asked to approve it."
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
        } else {
            var deviceList = "These devices can control this Mac:\n\n"
            for device in devices {
                let dateFormatter = DateFormatter()
                dateFormatter.dateStyle = .short
                dateFormatter.timeStyle = .short
                let pairedDate = dateFormatter.string(from: device.pairedAt)
                deviceList += "• \(device.deviceName)\n  Paired: \(pairedDate)\n\n"
            }
            
            alert.informativeText = deviceList
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
            alert.addButton(withTitle: "Unpair All")
            
            let response = alert.runModal()
            
            if response == .alertSecondButtonReturn {
                // User wants to unpair all
                let confirmAlert = NSAlert()
                confirmAlert.messageText = "Unpair All Devices?"
                confirmAlert.informativeText = "All paired devices will need to be approved again to connect."
                confirmAlert.alertStyle = .warning
                confirmAlert.addButton(withTitle: "Unpair All")
                confirmAlert.addButton(withTitle: "Cancel")
                
                let confirmResponse = confirmAlert.runModal()
                if confirmResponse == .alertFirstButtonReturn {
                    DeviceManager.shared.unpairAllDevices()
                    
                    let successAlert = NSAlert()
                    successAlert.messageText = "Devices Unpaired"
                    successAlert.informativeText = "All devices have been unpaired successfully."
                    successAlert.alertStyle = .informational
                    successAlert.addButton(withTitle: "OK")
                    successAlert.runModal()
                }
            }
            
            return
        }
        
        alert.runModal()
    }
    
    @objc func showServerStatus() {
        guard let networkManager = networkManager else {
            let alert = NSAlert()
            alert.messageText = "Network Not Available"
            alert.informativeText = "Network manager is not initialized."
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
            return
        }
        
        let status = networkManager.getServerStatus()
        let isRunning = status["isRunning"] as? Bool ?? false
        let port = status["port"] as? UInt16 ?? 0
        let serviceName = status["serviceName"] as? String ?? "Unknown"
        let connections = status["activeConnections"] as? Int ?? 0
        
        let alert = NSAlert()
        alert.messageText = "Server Status"
        
        if isRunning {
            alert.informativeText = """
            ✅ Server Running
            
            Port: \(port)
            Service: \(serviceName)
            Active Connections: \(connections)
            
            Your iPhone can discover this Mac on the local network.
            
            Test Command (from Terminal):
            echo '{"action":"ping","auth":"remote123"}' | nc localhost \(port)
            """
            alert.alertStyle = .informational
        } else {
            alert.informativeText = """
            ❌ Server Not Running
            
            The remote control server is not active.
            """
            alert.alertStyle = .warning
        }
        
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    
    @objc func checkPermissions() {
        let hasAutomation = PermissionsManager.shared.hasAutomationPermission()
        
        let alert = NSAlert()
        alert.messageText = "Permissions Status"
        
        if hasAutomation {
            alert.informativeText = """
            ✅ Automation: Granted
            
            All permissions are configured correctly!
            """
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
        } else {
            alert.informativeText = """
            ❌ Automation: Not Granted
            
            This permission is required for:
            • Putting Mac to sleep
            • Locking screen
            
            Click "Grant Permission" to open System Settings.
            """
            alert.alertStyle = .warning
            alert.addButton(withTitle: "Grant Permission")
            alert.addButton(withTitle: "Later")
            
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                PermissionsManager.shared.openAutomationSettings()
            }
            return
        }
        
        alert.runModal()
    }
    
    @objc func openSettings() {
        // Placeholder for settings window
        let alert = NSAlert()
        alert.messageText = "Settings"
        alert.informativeText = "Settings panel coming soon!"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
