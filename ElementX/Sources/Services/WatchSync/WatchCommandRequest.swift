//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation

nonisolated struct WatchCommandRequest: Equatable, Sendable {
    static let defaultType = "voice_command"
    
    let type: String
    let value: String
    
    init(type: String, value: String) {
        self.type = type.trimmingCharacters(in: .whitespacesAndNewlines)
        self.value = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    init(payload: [String: Any]) {
        let type = ((payload["type"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)) ?? ""
        let value = (payload["text"] as? String) ?? (payload["action"] as? String) ?? ""
        self.init(type: type.isEmpty ? Self.defaultType : type, value: value)
    }
}

nonisolated enum WatchCommandResolution: Equatable, Sendable {
    case message(String)
    case failure(String)
}

nonisolated struct WatchCommandReply: Sendable {
    let reply: String
    let status: String
    
    var payload: [String: Any] {
        ["reply": reply, "status": status]
    }
}

nonisolated enum WatchCommandMapper {
    enum Command: String, CaseIterable {
        case ai = "!ai "
        case command = "!cmd "
    }
    
    static func resolve(_ request: WatchCommandRequest) -> WatchCommandResolution {
        guard !request.value.isEmpty else {
            return .failure("Empty command")
        }
        
        switch request.type.lowercased() {
        case "voice_command", "ai", "prompt":
            return .message(prefixed(request.value, with: Command.ai.rawValue))
        case "command", "cmd":
            return .message(prefixed(request.value, with: Command.command.rawValue))
        case "message", "send":
            return .message(request.value)
        default:
            return .failure("Unsupported command: \(request.type)")
        }
    }
    
    private static func prefixed(_ value: String, with prefix: String) -> String {
        let label = prefix.trimmingCharacters(in: .whitespaces)
        if value == label || value.hasPrefix(prefix) {
            return value
        }
        return prefix + value
    }
}
