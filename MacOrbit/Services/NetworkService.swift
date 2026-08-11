//
//  NetworkService.swift
//  MacOrbit
//

import Foundation
import Network
import Combine
import os.log

/// Represents the connection state to a peer.
enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case connected(peerName: String)
    case failed(String)

    static func == (lhs: ConnectionState, rhs: ConnectionState) -> Bool {
        switch (lhs, rhs) {
        case (.disconnected, .disconnected): return true
        case (.connecting, .connecting): return true
        case (.connected(let a), .connected(let b)): return a == b
        case (.failed(let a), .failed(let b)): return a == b
        default: return false
        }
    }
}

/// Handles TCP connections between MacOrbit peers using Network framework.
@MainActor
final class NetworkService: ObservableObject {
    // MARK: - Published Properties

    @Published private(set) var connectionState: ConnectionState = .disconnected
    @Published private(set) var listeningPort: UInt16?

    // MARK: - Private Properties

    private let logger = Logger(subsystem: "com.macorbit.app", category: "NetworkService")
    private let queue = DispatchQueue(label: "com.macorbit.network", qos: .userInitiated)
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var listener: NWListener?
    private var activeConnections: [String: NWConnection] = [:]
    private var incomingCommandHandler: ((SwitchCommand, String) -> Void)?

    // MARK: - Initialization

    init() {
        logger.info("NetworkService initialized")
    }

    deinit {
        listener?.cancel()
    }

    // MARK: - Listening

    /// Start listening for incoming TCP connections on a dynamic port.
    func startListening() throws {
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true

        let listener = try NWListener(using: parameters, on: .any)

        listener.stateUpdateHandler = { [weak self] state in
            Task { @MainActor [weak self] in
                self?.handleListenerState(state)
            }
        }

        listener.newConnectionHandler = { [weak self] connection in
            Task { @MainActor [weak self] in
                self?.handleIncomingConnection(connection)
            }
        }

        listener.start(queue: queue)
        self.listener = listener
        logger.info("Started listening for incoming connections")
    }

    /// Stop listening for incoming connections.
    func stopListening() {
        listener?.cancel()
        listener = nil
        listeningPort = nil
        logger.info("Stopped listening")
    }

    // MARK: - Connection Management

    /// Connect to a peer at the given endpoint.
    func connect(to endpoint: NWEndpoint, peerID: String) async throws {
        guard activeConnections[peerID] == nil else {
            logger.debug("Already connected to peer: \(peerID)")
            return
        }

        connectionState = .connecting
        logger.info("Connecting to peer: \(peerID)")

        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true

        let connection = NWConnection(to: endpoint, using: parameters)
        activeConnections[peerID] = connection
        connection.start(queue: queue)

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            var resumed = false
            connection.stateUpdateHandler = { [weak self] state in
                Task { @MainActor [weak self] in
                    self?.handleConnectionState(state, peerID: peerID)
                    guard !resumed else { return }
                    switch state {
                    case .ready:
                        resumed = true
                        continuation.resume()
                    case .failed(let error):
                        resumed = true
                        continuation.resume(throwing: error)
                    case .cancelled:
                        resumed = true
                        continuation.resume(throwing: CancellationError())
                    default:
                        break
                    }
                }
            }
        }

        startReceiving(on: connection, peerID: peerID)
    }

    /// Disconnect from a specific peer.
    func disconnect(peerID: String) {
        guard let connection = activeConnections[peerID] else {
            logger.debug("No connection found for peer: \(peerID)")
            return
        }
        connection.cancel()
        activeConnections.removeValue(forKey: peerID)
        if activeConnections.isEmpty {
            connectionState = .disconnected
        }
        logger.info("Disconnected from peer: \(peerID)")
    }

    /// Disconnect from all peers.
    func disconnectAll() {
        for (peerID, connection) in activeConnections {
            connection.cancel()
            logger.debug("Disconnected from: \(peerID)")
        }
        activeConnections.removeAll()
        connectionState = .disconnected
        logger.info("Disconnected from all peers")
    }

    // MARK: - Sending Messages

    /// Send a SwitchCommand to a specific peer.
    func send(command: SwitchCommand, to peerID: String) async throws {
        guard let connection = activeConnections[peerID] else {
            throw NetworkServiceError.notConnected(peerID: peerID)
        }

        let data = try encoder.encode(command)
        var message = data
        message.append(contentsOf: "\n".utf8)

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: message, completion: .contentProcessed { error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            })
        }
        logger.debug("Sent command to \(peerID)")
    }

    /// Send a SwitchCommand to all connected peers.
    func broadcast(command: SwitchCommand) async throws {
        for peerID in activeConnections.keys {
            try await send(command: command, to: peerID)
        }
    }

    // MARK: - Receiving Messages

    /// Set the handler for incoming commands.
    func onCommand(_ handler: @escaping (SwitchCommand, String) -> Void) {
        incomingCommandHandler = handler
    }

    // MARK: - Private Methods

    private func handleListenerState(_ state: NWListener.State) {
        switch state {
        case .ready:
            if let port = listener?.port?.rawValue {
                listeningPort = port
                logger.info("Listener ready on port \(port)")
            }
        case .failed(let error):
            logger.error("Listener failed: \(error.localizedDescription)")
            listeningPort = nil
        case .cancelled:
            logger.debug("Listener cancelled")
            listeningPort = nil
        default:
            break
        }
    }

    private func handleIncomingConnection(_ connection: NWConnection) {
        let peerID = connection.endpoint.debugDescription
        logger.info("Incoming connection from: \(peerID)")

        connection.stateUpdateHandler = { [weak self] state in
            Task { @MainActor [weak self] in
                self?.handleConnectionState(state, peerID: peerID)
            }
        }

        activeConnections[peerID] = connection
        connection.start(queue: queue)
        startReceiving(on: connection, peerID: peerID)
    }

    private func handleConnectionState(_ state: NWConnection.State, peerID: String) {
        switch state {
        case .ready:
            connectionState = .connected(peerName: peerID)
            logger.info("Connected to peer: \(peerID)")
        case .failed(let error):
            connectionState = .failed(error.localizedDescription)
            activeConnections.removeValue(forKey: peerID)
            logger.error("Connection to \(peerID) failed: \(error.localizedDescription)")
        case .cancelled:
            activeConnections.removeValue(forKey: peerID)
            if activeConnections.isEmpty {
                connectionState = .disconnected
            }
        default:
            break
        }
    }

    private func startReceiving(on connection: NWConnection, peerID: String) {
        receiveNextMessage(on: connection, peerID: peerID, buffer: Data())
    }

    private func receiveNextMessage(on connection: NWConnection, peerID: String, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] content, _, isComplete, error in
            Task { @MainActor [weak self] in
                guard let self = self else { return }

                if let error = error {
                    self.logger.error("Receive error from \(peerID): \(error.localizedDescription)")
                    return
                }

                var currentBuffer = buffer
                if let content = content {
                    currentBuffer.append(content)

                    while let newlineIndex = currentBuffer.firstIndex(of: UInt8(ascii: "\n")) {
                        let messageData = currentBuffer[currentBuffer.startIndex..<newlineIndex]
                        currentBuffer = Data(currentBuffer[currentBuffer.index(after: newlineIndex)...])

                        do {
                            let command = try self.decoder.decode(SwitchCommand.self, from: Data(messageData))
                            self.incomingCommandHandler?(command, peerID)
                        } catch {
                            self.logger.error("Failed to decode message from \(peerID): \(error.localizedDescription)")
                        }
                    }
                }

                if !isComplete {
                    self.receiveNextMessage(on: connection, peerID: peerID, buffer: currentBuffer)
                }
            }
        }
    }
}

// MARK: - Errors

enum NetworkServiceError: LocalizedError {
    case notConnected(peerID: String)
    case listenerFailed(String)

    var errorDescription: String? {
        switch self {
        case .notConnected(let peerID):
            return "Not connected to peer: \(peerID)"
        case .listenerFailed(let reason):
            return "Listener failed: \(reason)"
        }
    }
}
