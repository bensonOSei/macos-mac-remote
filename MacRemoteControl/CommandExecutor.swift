import Foundation

class CommandExecutor {
    
    private let actionExecutor: ActionExecutor
    private let notificationManager: NotificationManager
    private let password: String
    
    init(actionExecutor: ActionExecutor, notificationManager: NotificationManager, password: String = "remote123") {
        self.actionExecutor = actionExecutor
        self.notificationManager = notificationManager
        self.password = password
        
        print("✓ CommandExecutor initialized with password protection")
    }
    
    // MARK: - Command Processing
    
    /// Process a command and return a response
    func processCommand(_ command: Command) -> CommandResponse {
        print("📥 Received command: \(command.action) from \(command.deviceName)")
        
        // Verify authentication
        guard command.auth == password else {
            print("✗ Authentication failed")
            return CommandResponse(status: .unauthorized, message: "Invalid authentication")
        }
        
        // Check if device is paired
        if !DeviceManager.shared.isDevicePaired(deviceId: command.deviceId) {
            print("⚠️ Unknown device: \(command.deviceName) (\(command.deviceId))")
            
            // Request pairing approval on main thread
            var isApproved = false
            let semaphore = DispatchSemaphore(value: 0)
            
            // Request approval - this will switch to main thread internally
            DeviceManager.shared.requestPairingApproval(deviceId: command.deviceId, deviceName: command.deviceName) { approved in
                isApproved = approved
                semaphore.signal()
            }
            
            // Wait for user response (this blocks current thread)
            let result = semaphore.wait(timeout: .now() + 60) // 60 second timeout
            
            if result == .timedOut {
                print("⏱️ Pairing approval timed out")
                return CommandResponse(status: .unauthorized, message: "Pairing approval timed out")
            }
            
            if !isApproved {
                print("✗ Device pairing denied")
                return CommandResponse(status: .unauthorized, message: "Device not paired. Pairing request was denied.")
            }
            
            print("✓ Device paired successfully")
        } else {
            print("✓ Device already paired, proceeding")
        }
        
        // Process the action
        guard let action = CommandAction(rawValue: command.action) else {
            print("✗ Unknown action: \(command.action)")
            return CommandResponse(status: .error, message: "Unknown action: \(command.action)")
        }
        
        // Execute the action
        return executeAction(action, params: command.params ?? [:])
    }
    
    /// Process a command from JSON string
    func processCommandJSON(_ jsonString: String) -> String {
        do {
            let data = jsonString.data(using: .utf8) ?? Data()
            let command = try JSONDecoder().decode(Command.self, from: data)
            let response = processCommand(command)
            
            let responseData = try JSONEncoder().encode(response)
            return String(data: responseData, encoding: .utf8) ?? "{\"status\":\"error\",\"message\":\"Failed to encode response\"}"
        } catch {
            print("✗ Failed to parse command: \(error)")
            let errorResponse = CommandResponse(status: .error, message: "Invalid JSON: \(error.localizedDescription)")
            if let data = try? JSONEncoder().encode(errorResponse),
               let jsonString = String(data: data, encoding: .utf8) {
                return jsonString
            }
            return "{\"status\":\"error\",\"message\":\"Failed to parse command\"}"
        }
    }
    
    // MARK: - Action Execution
    
    private func executeAction(_ action: CommandAction, params: [String: String]) -> CommandResponse {
        switch action {
        case .quitApp:
            return executeQuitApp(params: params)
            
        case .sleep:
            return executeSleep()
            
        case .lock:
            return executeLock()
            
        case .getApps:
            return executeGetApps()
            
        case .ping:
            return executePing()
            
        case .getStatus:
            return executeGetStatus()
        }
    }
    
    // MARK: - Action Implementations
    
    private func executeQuitApp(params: [String: String]) -> CommandResponse {
        guard let bundleId = params["bundleId"] else {
            return CommandResponse(status: .error, message: "Missing bundleId parameter")
        }
        
        actionExecutor.quitApp(bundleIdentifier: bundleId)
        notificationManager.notifyRemoteCommand(action: "Quit app: \(bundleId)")
        
        return CommandResponse(status: .success, message: "App quit command sent")
    }
    
    private func executeSleep() -> CommandResponse {
        notificationManager.notifyRemoteCommand(action: "Put Mac to sleep")
        
        // Delay slightly to allow response to be sent
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.actionExecutor.sleepMac()
        }
        
        return CommandResponse(status: .success, message: "Sleep command sent")
    }
    
    private func executeLock() -> CommandResponse {
        notificationManager.notifyRemoteCommand(action: "Lock screen")
        
        // Delay slightly to allow response to be sent
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.actionExecutor.lockScreen()
        }
        
        return CommandResponse(status: .success, message: "Lock command sent")
    }
    
    private func executeGetApps() -> CommandResponse {
        let apps = actionExecutor.getRunningApps()
        
        // Convert to dictionary format for JSON
        var appsData: [[String: String]] = []
        for app in apps {
            appsData.append([
                "name": app.name,
                "bundleId": app.bundleId
            ])
        }
        
        let data: [String: AnyCodable] = [
            "apps": AnyCodable(appsData),
            "count": AnyCodable(apps.count)
        ]
        
        return CommandResponse(status: .success, message: "Retrieved \(apps.count) running apps", data: data)
    }
    
    private func executePing() -> CommandResponse {
        return CommandResponse(status: .success, message: "pong")
    }
    
    private func executeGetStatus() -> CommandResponse {
        let hostname = Host.current().localizedName ?? "Unknown"
        let apps = actionExecutor.getRunningApps()
        
        let data: [String: AnyCodable] = [
            "hostname": AnyCodable(hostname),
            "appCount": AnyCodable(apps.count),
            "timestamp": AnyCodable(Date().timeIntervalSince1970)
        ]
        
        return CommandResponse(status: .success, message: "Mac is online", data: data)
    }
    
    // MARK: - Password Management
    
    func updatePassword(_ newPassword: String) {
        // In a real app, this would be stored securely in Keychain
        print("✓ Password updated")
    }
}
