import Cocoa

class ActionExecutor {
    
    // MARK: - App Management
    
    /// Quit an application by its bundle identifier
    func quitApp(bundleIdentifier: String) {
        let runningApps = NSWorkspace.shared.runningApplications
        
        if let app = runningApps.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            app.terminate()
            print("✓ Quit app: \(app.localizedName ?? bundleIdentifier)")
        } else {
            print("✗ App not found: \(bundleIdentifier)")
        }
    }
    
    /// Quit multiple apps at once
    func quitApps(bundleIdentifiers: [String]) {
        for bundleId in bundleIdentifiers {
            quitApp(bundleIdentifier: bundleId)
        }
    }
    
    /// Force quit an application (use with caution)
    func forceQuitApp(bundleIdentifier: String) {
        let runningApps = NSWorkspace.shared.runningApplications
        
        if let app = runningApps.first(where: { $0.bundleIdentifier == bundleIdentifier }) {
            app.forceTerminate()
            print("✓ Force quit app: \(app.localizedName ?? bundleIdentifier)")
        } else {
            print("✗ App not found: \(bundleIdentifier)")
        }
    }
    
    // MARK: - System Actions
    
    /// Put the Mac to sleep
    func sleepMac() {
        let script = """
        tell application "System Events"
            sleep
        end tell
        """
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            scriptObject.executeAndReturnError(&error)
            
            // Check if permission was denied
            if let error = error,
               let errorNumber = error["NSAppleScriptErrorNumber"] as? Int,
               errorNumber == -1743 {
                print("✗ Permission denied for sleep")
                // Show our helpful alert
                DispatchQueue.main.async {
                    PermissionsManager.shared.showPermissionDeniedAlert()
                }
                return
            }
        }
        
        print("✓ Mac is going to sleep")
    }
    
    /// Lock the screen
    func lockScreen() {
        let script = """
        tell application "System Events"
            keystroke "q" using {command down, control down}
        end tell
        """
        
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            scriptObject.executeAndReturnError(&error)
            
            // Check if permission was denied
            if let error = error,
               let errorNumber = error["NSAppleScriptErrorNumber"] as? Int,
               errorNumber == -1743 {
                print("✗ Permission denied for lock screen")
                // Show our helpful alert
                DispatchQueue.main.async {
                    PermissionsManager.shared.showPermissionDeniedAlert()
                }
                return
            }
        }
        
        print("✓ Screen locked")
    }
    
    /// Restart the Mac (optional - for future use)
    func restartMac() {
        let script = """
        tell application "System Events"
            restart
        end tell
        """
        
        executeAppleScript(script)
        print("✓ Mac is restarting")
    }
    
    /// Shut down the Mac (optional - for future use)
    func shutdownMac() {
        let script = """
        tell application "System Events"
            shut down
        end tell
        """
        
        executeAppleScript(script)
        print("✓ Mac is shutting down")
    }
    
    // MARK: - Helper Methods
    
    /// Execute an AppleScript command
    private func executeAppleScript(_ script: String) {
        var error: NSDictionary?
        
        if let scriptObject = NSAppleScript(source: script) {
            scriptObject.executeAndReturnError(&error)
            
            if let error = error {
                print("✗ AppleScript error: \(error)")
            }
        }
    }
    
    /// Get list of all running applications
    func getRunningApps() -> [(name: String, bundleId: String)] {
        let runningApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> (String, String)? in
                guard let name = app.localizedName,
                      let bundleId = app.bundleIdentifier else {
                    return nil
                }
                return (name, bundleId)
            }
            .sorted { $0.0 < $1.0 }
        
        return runningApps
    }
}
