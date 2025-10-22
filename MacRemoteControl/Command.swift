import Foundation

// MARK: - Command Structure

/// Represents a command sent from iPhone to Mac
struct Command: Codable {
    let action: String
    let params: [String: String]?
    let auth: String
    let deviceId: String
    let deviceName: String
    
    enum CodingKeys: String, CodingKey {
        case action
        case params
        case auth
        case deviceId
        case deviceName
    }
}

// MARK: - Response Structure

/// Represents a response sent from Mac to iPhone
struct CommandResponse: Codable {
    let status: ResponseStatus
    let message: String
    let data: [String: AnyCodable]?
    let timestamp: TimeInterval
    
    enum ResponseStatus: String, Codable {
        case success
        case error
        case unauthorized
    }
    
    init(status: ResponseStatus, message: String, data: [String: AnyCodable]? = nil) {
        self.status = status
        self.message = message
        self.data = data
        self.timestamp = Date().timeIntervalSince1970
    }
}

// MARK: - AnyCodable Helper

/// Helper to encode/decode any type in JSON
struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dictionary = try? container.decode([String: AnyCodable].self) {
            value = dictionary.mapValues { $0.value }
        } else {
            value = NSNull()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dictionary as [String: Any]:
            try container.encode(dictionary.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }
}

// MARK: - Command Actions

/// Enum of all supported actions
enum CommandAction: String {
    case quitApp = "quit_app"
    case sleep = "sleep"
    case lock = "lock"
    case getApps = "get_apps"
    case ping = "ping"
    case getStatus = "get_status"
}
