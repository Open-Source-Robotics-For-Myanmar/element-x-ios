//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import Network

/// Receives the OAuth redirect on a local loopback HTTP listener so login works
/// without the Associated Domains capability required by HTTPS universal-link callbacks.
final nonisolated class OAuthLoopbackReceiver: @unchecked Sendable {
    static let port: UInt16 = 8090
    
    private let queue = DispatchQueue(label: "io.element.elementx.oauth-loopback")
    private let lock = NSLock()
    private var listener: NWListener?
    private let redirectURL: URL
    private let handler: @Sendable (URL) -> Void
    
    init(redirectURL: URL, handler: @escaping @Sendable (URL) -> Void) {
        self.redirectURL = redirectURL
        self.handler = handler
    }
    
    func start() throws {
        guard let port = NWEndpoint.Port(rawValue: Self.port) else {
            throw OAuthLoopbackError.invalidPort
        }
        
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        parameters.requiredLocalEndpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: port)
        
        let listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [weak self] connection in
            self?.handle(connection)
        }
        listener.stateUpdateHandler = { state in
            if case .failed(let error) = state {
                MXLog.error("OAuth loopback listener failed: \(error)")
            }
        }
        
        lock.lock()
        self.listener = listener
        lock.unlock()
        listener.start(queue: queue)
    }
    
    func stop() {
        lock.lock()
        let listener = listener
        self.listener = nil
        lock.unlock()
        listener?.cancel()
    }
    
    private func handle(_ connection: NWConnection) {
        connection.start(queue: queue)
        receive(connection: connection, buffer: Data())
    }
    
    private func receive(connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, isComplete, _ in
            guard let self else {
                connection.cancel()
                return
            }
            
            var buffer = buffer
            if let data {
                buffer.append(data)
            }
            
            if let headerRange = buffer.range(of: Data("\r\n\r\n".utf8)) {
                let header = String(decoding: buffer[..<headerRange.lowerBound], as: UTF8.self)
                if let target = Self.requestTarget(from: header),
                   let url = URL(string: target, relativeTo: redirectURL)?.absoluteURL {
                    respond(connection: connection)
                    stop()
                    handler(url)
                    return
                }
            }
            
            if isComplete {
                connection.cancel()
                return
            }
            receive(connection: connection, buffer: buffer)
        }
    }
    
    private func respond(connection: NWConnection) {
        let html = "<html><body><h3>Login complete</h3><p>You can return to Element X.</p></body></html>"
        let response = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: \(html.utf8.count)\r\nConnection: close\r\n\r\n\(html)"
        connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
    
    private static func requestTarget(from header: String) -> String? {
        guard let firstLine = header.split(separator: "\r\n", maxSplits: 1).first else {
            return nil
        }
        let parts = firstLine.split(separator: " ")
        guard parts.count >= 2 else {
            return nil
        }
        return String(parts[1])
    }
}

private enum OAuthLoopbackError: Error {
    case invalidPort
}
