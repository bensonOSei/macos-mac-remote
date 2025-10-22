import Cocoa

class PermissionsManager {
    
    static let shared = PermissionsManager()
    
    private init() {}
    
    // MARK: - Permission Checking
    
    /// Check if we have automation permission for System Events
    func hasAutomationPermission() -> Bool {
        // Use a command that definitely requires automation permission
        // Getting process information requires the permission
        let testScript = """
        tell application "System Events"
            get name of every process
        end tell
        """
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: testScript) {
            let result = scriptObject.executeAndReturnError(&error)
            
            // Check if there was an error
            if let error = error {
                // Check for error code -1743 (not authorized)
                // The key is the STRING "NSAppleScriptErrorNumber"
                if let errorNumber = error["NSAppleScriptErrorNumber"] as? Int {
                    print("Error number: \(errorNumber)")
                    if errorNumber == -1743 {
                        print("✗ Automation permission NOT granted (error -1743)")
                        return false
                    }
                }
                
                // Any other error also means no permission
                print("✗ Unknown AppleScript error, assuming no permission: \(error)")
                return false
            }
            
            // No error and got a result means we have permission
            if result.stringValue != nil || result.descriptorType != 0 {
                print("✓ Automation permission granted")
                return true
            }
        }
        
        print("✗ Failed to check permission")
        return false
    }
    
    // MARK: - Permission Prompts
    
    /// Show alert prompting user to grant automation permissions
    func promptForAutomationPermission(completion: @escaping (Bool) -> Void) {
        // First, trigger the system permission prompt
        triggerPermissionPrompt()
        
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "Permission Required"
            alert.informativeText = """
            Mac Remote Control needs permission to control System Events to perform actions like:
            • Put Mac to sleep
            • Lock screen
            • Control system functions
            
            A system prompt may have appeared - please click "OK" or "Allow".
            
            You can also grant permission manually in System Settings.
            """
            alert.alertStyle = .warning
            alert.addButton(withTitle: "Open System Settings")
            alert.addButton(withTitle: "Cancel")
            
            let response = alert.runModal()
            
            if response == .alertFirstButtonReturn {
                // User clicked "Open System Settings"
                self.openAutomationSettings()
                completion(true)
            } else {
                completion(false)
            }
        }
    }
    
    /// Show a simpler notification-style alert
    func showPermissionDeniedAlert() {
        let alert = NSAlert()
        alert.messageText = "Permission Denied"
        alert.informativeText = """
        Mac Remote Control needs permission to control System Events.
        
        Please grant permission in System Settings:
        System Settings → Privacy & Security → Automation → MacRemoteControl → Enable "System Events"
        
        Then try the action again.
        """
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "OK")
        
        let response = alert.runModal()
        
        if response == .alertFirstButtonReturn {
            self.openAutomationSettings()
        }
    }
    
    // MARK: - Open System Settings
    
    /// Open System Settings to the Automation page
    func openAutomationSettings() {
        // Try to open directly to Automation settings (macOS 13+)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
            NSWorkspace.shared.open(url)
        } else {
            // Fallback: open Security & Privacy
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
                NSWorkspace.shared.open(url)
            }
        }
    }
    
    // MARK: - Permission Request Flow
    
    /// Trigger macOS to show the system permission prompt
    /// This will add the app to System Settings → Automation list
    func triggerPermissionPrompt() {
        print("Triggering permission prompt...")
        let script = """
        tell application "System Events"
            get name of every process
        end tell
        """
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            scriptObject.executeAndReturnError(&error)
            // We don't care about the result, just triggering the prompt
        }
    }
    
    /// Check permission and prompt if needed
    /// Returns true if permission is granted, false otherwise
    func ensureAutomationPermission(completion: @escaping (Bool) -> Void) {
        if hasAutomationPermission() {
            completion(true)
        } else {
            promptForAutomationPermission { userWantsToGrant in
                if userWantsToGrant {
                    // User opened settings, tell them to come back
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        let alert = NSAlert()
                        alert.messageText = "Grant Permission"
                        alert.informativeText = """
                        Please:
                        1. Find "MacRemoteControl" in the list
                        2. Check the box next to "System Events"
                        3. Try the action again
                        """
                        alert.alertStyle = .informational
                        alert.addButton(withTitle: "OK")
                        alert.runModal()
                    }
                }
                completion(false)
            }
        }
    }
    
    // MARK: - Check All Permissions
    
    /// Get status of all required permissions
    func getPermissionsStatus() -> [String: Bool] {
        return [
            "Automation": hasAutomationPermission(),
            "Notifications": true // We already handle this in NotificationManager
        ]
    }
}
