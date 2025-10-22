import Foundation
import Cocoa
import UserNotifications

/// Represents a paired device
struct PairedDevice: Codable {
    let deviceId: String
    let deviceName: String
    let pairedAt: Date
}

class DeviceManager {
    
    static let shared = DeviceManager()
    
    private let pairedDevicesKey = "pairedDevices"
    private var pairedDevices: [PairedDevice] = []
    
    private init() {
        loadPairedDevices()
        print("✓ DeviceManager initialized")
    }
    
    // MARK: - Device Verification
    
    /// Check if a device is already paired
    func isDevicePaired(deviceId: String) -> Bool {
        return pairedDevices.contains { $0.deviceId == deviceId }
    }
    
    /// Request user approval for a new device
    func requestPairingApproval(deviceId: String, deviceName: String, completion: @escaping (Bool) -> Void) {
        print("🔔 Requesting pairing approval for: \(deviceName)")
        
        // Ensure we're on main thread
        if !Thread.isMainThread {
            DispatchQueue.main.async {
                self.requestPairingApproval(deviceId: deviceId, deviceName: deviceName, completion: completion)
            }
            return
        }
        
        let alert = NSAlert()
        alert.messageText = "New Device Wants to Connect"
        alert.informativeText = """
        "\(deviceName)" is trying to control this Mac.
        
        Device ID: \(deviceId.prefix(8))...
        
        Do you want to allow this device?
        
        You can manage paired devices in the menu.
        """
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Allow")
        alert.addButton(withTitle: "Deny")
        
        // Play sound to get attention
        NSSound.beep()
        
        // Bring alert to front
        NSApp.activate(ignoringOtherApps: true)
        
        print("📋 Showing approval alert...")
        
        let response = alert.runModal()
        
        print("📋 Alert response: \(response.rawValue)")
        
        if response == .alertFirstButtonReturn {
            // User clicked "Allow"
            print("✅ User approved device")
            self.pairDevice(deviceId: deviceId, deviceName: deviceName)
            completion(true)
        } else {
            // User clicked "Deny"
            print("❌ User denied device")
            completion(false)
        }
    }
    
    // MARK: - Device Management
    
    /// Pair a new device
    private func pairDevice(deviceId: String, deviceName: String) {
        let device = PairedDevice(deviceId: deviceId, deviceName: deviceName, pairedAt: Date())
        pairedDevices.append(device)
        savePairedDevices()
        
        print("✓ Paired device: \(deviceName) (\(deviceId))")
        
        // Show success notification using UserNotifications
        let content = UNMutableNotificationContent()
        content.title = "Device Paired"
        content.body = "\(deviceName) can now control this Mac"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("✗ Failed to show notification: \(error)")
            }
        }
    }
    
    /// Unpair a device
    func unpairDevice(deviceId: String) {
        if let device = pairedDevices.first(where: { $0.deviceId == deviceId }) {
            pairedDevices.removeAll { $0.deviceId == deviceId }
            savePairedDevices()
            print("✓ Unpaired device: \(device.deviceName)")
        }
    }
    
    /// Get all paired devices
    func getPairedDevices() -> [PairedDevice] {
        return pairedDevices
    }
    
    /// Unpair all devices
    func unpairAllDevices() {
        pairedDevices.removeAll()
        savePairedDevices()
        print("✓ Unpaired all devices")
    }
    
    // MARK: - Persistence
    
    private func loadPairedDevices() {
        if let data = UserDefaults.standard.data(forKey: pairedDevicesKey),
           let devices = try? JSONDecoder().decode([PairedDevice].self, from: data) {
            pairedDevices = devices
            print("✓ Loaded \(devices.count) paired device(s)")
        }
    }
    
    private func savePairedDevices() {
        if let data = try? JSONEncoder().encode(pairedDevices) {
            UserDefaults.standard.set(data, forKey: pairedDevicesKey)
            print("✓ Saved \(pairedDevices.count) paired device(s)")
        }
    }
}
