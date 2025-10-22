import Foundation
import Network

class NetworkManager: NSObject {
    
    // MARK: - Properties
    
    private var listener: NWListener?
    private var connections: [NWConnection] = []
    private let commandExecutor: CommandExecutor
    private let serviceName: String
    private let serviceType: String = "_macremote._tcp"
    private let port: UInt16
    
    // NetService for Bonjour
    private var netService: NetService?
    
    // MARK: - Initialization
    
    init(commandExecutor: CommandExecutor, serviceName: String = "Mac Remote Control", port: UInt16 = 8888) {
        self.commandExecutor = commandExecutor
        self.serviceName = serviceName
        self.port = port
        super.init()
    }
    
    // MARK: - Server Management
    
    /// Start the network server and Bonjour broadcasting
    func startServer() {
        do {
            // Create listener on the specified port
            let parameters = NWParameters.tcp
            parameters.allowLocalEndpointReuse = true
            
            listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: port)!)
            
            listener?.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    print("✓ Server listening on port \(self?.port ?? 0)")
                    self?.startBonjourBroadcast()
                case .failed(let error):
                    print("✗ Server failed: \(error)")
                case .cancelled:
                    print("⚠️ Server cancelled")
                default:
                    break
                }
            }
            
            listener?.newConnectionHandler = { [weak self] connection in
                self?.handleNewConnection(connection)
            }
            
            listener?.start(queue: .main)
            
            print("🚀 Network server starting on port \(port)...")
            
        } catch {
            print("✗ Failed to start server: \(error)")
        }
    }
    
    /// Stop the server and Bonjour broadcasting
    func stopServer() {
        listener?.cancel()
        listener = nil
        
        stopBonjourBroadcast()
        
        // Close all connections
        connections.forEach { $0.cancel() }
        connections.removeAll()
        
        print("⏹️ Server stopped")
    }
    
    // MARK: - Bonjour Broadcasting
    
    private func startBonjourBroadcast() {
        // Stop existing service if any
        stopBonjourBroadcast()
        
        // Create and publish NetService
        netService = NetService(domain: "local.", type: serviceType, name: serviceName, port: Int32(port))
        netService?.delegate = self
        
        // Add TXT record with device info
        let txtData = NetService.data(fromTXTRecord: [
            "version": "1.0".data(using: .utf8)!,
            "device": "Mac".data(using: .utf8)!
        ])
        netService?.setTXTRecord(txtData)
        
        netService?.publish()
        
        print("📡 Broadcasting Bonjour service: \(serviceName)")
    }
    
    private func stopBonjourBroadcast() {
        netService?.stop()
        netService = nil
        print("📡 Bonjour broadcast stopped")
    }
    
    // MARK: - Connection Handling
    
    private func handleNewConnection(_ connection: NWConnection) {
        print("📱 New connection from: \(connection.endpoint)")
        
        connections.append(connection)
        
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                print("✓ Connection ready")
                self?.receiveMessage(on: connection)
            case .failed(let error):
                print("✗ Connection failed: \(error)")
                self?.removeConnection(connection)
            case .cancelled:
                print("⚠️ Connection cancelled")
                self?.removeConnection(connection)
            default:
                break
            }
        }
        
        connection.start(queue: .main)
    }
    
    private func removeConnection(_ connection: NWConnection) {
        connections.removeAll { $0 === connection }
    }
    
    // MARK: - Message Handling
    
    private func receiveMessage(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            
            if let data = data, !data.isEmpty {
                if let message = String(data: data, encoding: .utf8) {
                    print("📩 Received: \(message)")
                    self?.processMessage(message, on: connection)
                }
            }
            
            if let error = error {
                print("✗ Receive error: \(error)")
                return
            }
            
            if isComplete {
                print("⚠️ Connection completed")
                self?.removeConnection(connection)
            } else {
                // Continue receiving
                self?.receiveMessage(on: connection)
            }
        }
    }
    
    private func processMessage(_ message: String, on connection: NWConnection) {
        // Process the command
        let response = commandExecutor.processCommandJSON(message)
        
        // Send response back
        sendMessage(response, on: connection)
    }
    
    private func sendMessage(_ message: String, on connection: NWConnection) {
        guard let data = message.data(using: .utf8) else { return }
        
        connection.send(content: data, completion: .contentProcessed { error in
            if let error = error {
                print("✗ Send error: \(error)")
            } else {
                print("📤 Sent response")
            }
        })
    }
    
    // MARK: - Status
    
    func getServerStatus() -> [String: Any] {
        return [
            "isRunning": listener?.state == .ready,
            "port": port,
            "serviceName": serviceName,
            "activeConnections": connections.count
        ]
    }
}

// MARK: - NetService Delegate

extension NetworkManager: NetServiceDelegate {
    func netServiceDidPublish(_ sender: NetService) {
        print("✓ Bonjour service published: \(sender.name)")
    }
    
    func netService(_ sender: NetService, didNotPublish errorDict: [String : NSNumber]) {
        print("✗ Failed to publish Bonjour service: \(errorDict)")
    }
    
    func netServiceDidStop(_ sender: NetService) {
        print("⚠️ Bonjour service stopped")
    }
}
