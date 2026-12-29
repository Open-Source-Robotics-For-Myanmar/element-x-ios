//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import Synchronization
@preconcurrency import WatchConnectivity

@MainActor
final class WatchCommandBridge: NSObject {
    static let shared = WatchCommandBridge()
    
    private(set) var onCommand: ((_ type: String, _ payload: String) async -> String)?
    private var onCommandToken: UUID?
    
    override private init() {
        super.init()
    }
    
    @discardableResult
    func registerHandler(_ handler: @escaping (_ type: String, _ payload: String) async -> String) -> UUID {
        let token = UUID()
        onCommand = handler
        onCommandToken = token
        return token
    }
    
    func unregisterHandler(token: UUID) {
        guard onCommandToken == token else { return }
        onCommand = nil
        onCommandToken = nil
    }
    
    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        if session.delegate !== self {
            session.delegate = self
        }
        session.activate()
    }
    
    func pushReplyToWatch(_ reply: String) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        let message: [String: Any] = ["reply": reply, "status": "Updated"]
        
        if session.activationState == .activated, session.isReachable {
            session.sendMessage(message, replyHandler: nil) { error in
                MXLog.error("Failed to send watch reply: \(error.localizedDescription)")
            }
        } else if session.activationState == .activated {
            do {
                try session.updateApplicationContext(message)
            } catch {
                MXLog.error("Failed to update watch application context: \(error.localizedDescription)")
            }
        }
    }
    
    private func handleIncoming(type: String, value: String) async -> WatchCommandReply {
        if type.lowercased() == "sync_request" {
            return Self.syncReply(handlerRegistered: onCommand != nil)
        }
        guard let onCommand else {
            return WatchCommandReply(reply: "iPhone composer handler not registered", status: "Unavailable")
        }
        let result = await onCommand(type, value)
        return WatchCommandReply(reply: result, status: "Done")
    }
    
    nonisolated static func syncReply(handlerRegistered: Bool) -> WatchCommandReply {
        handlerRegistered
            ? WatchCommandReply(reply: "Ready", status: "Synced")
            : WatchCommandReply(reply: "No room open", status: "Unavailable")
    }
    
    private nonisolated static func handle(_ request: WatchCommandRequest) -> WatchCommandReply {
        let result = Mutex<WatchCommandReply?>(nil)
        let semaphore = DispatchSemaphore(value: 0)
        Task { @MainActor in
            let reply = await shared.handleIncoming(type: request.type, value: request.value)
            result.withLock { $0 = reply }
            semaphore.signal()
        }
        semaphore.wait()
        return result.withLock { $0 } ?? WatchCommandReply(reply: "No response", status: "Unavailable")
    }
}

extension WatchCommandBridge: WCSessionDelegate {
    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        if let error {
            MXLog.error("Watch session activation failed: \(error.localizedDescription)")
        }
    }
    
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) { }
    
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    
    nonisolated func session(_ session: WCSession,
                             didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        let request = WatchCommandRequest(payload: message)
        let reply = Self.handle(request)
        replyHandler(reply.payload)
    }
    
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        let request = WatchCommandRequest(payload: userInfo)
        Task { @MainActor in
            let reply = await self.handleIncoming(type: request.type, value: request.value)
            self.pushReplyToWatch(reply.reply)
        }
    }
}
