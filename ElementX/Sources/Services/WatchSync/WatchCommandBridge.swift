import Foundation
import WatchConnectivity

@MainActor
final class WatchCommandBridge: NSObject {
    static let shared = WatchCommandBridge()

    /// Composer / ViewModel initialization မှာ assign လုပ်ပေးပါ
    var onCommand: ((_ type: String, _ payload: String) async -> String)?

    private override init() {
        super.init()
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
            session.sendMessage(message, replyHandler: nil, errorHandler: nil)
        } else if session.activationState == .activated {
            try? session.updateApplicationContext(message)
        }
    }

    private func handleIncoming(_ payload: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        let type = (payload["type"] as? String) ?? "voice_command"
        let value = (payload["text"] as? String) ?? (payload["action"] as? String) ?? ""

        Task { @MainActor in
            guard let onCommand = self.onCommand else {
                completion(["reply": "iPhone composer handler not registered", "status": "Unavailable"])
                return
            }
            let result = await onCommand(type, value)
            completion(["reply": result, "status": "Done"])
        }
    }
}

extension WatchCommandBridge: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        handleIncoming(message, completion: replyHandler)
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        handleIncoming(userInfo) { reply in
            Task { @MainActor in
                if let text = reply["reply"] as? String {
                    self.pushReplyToWatch(text)
                }
            }
        }
    }
}

