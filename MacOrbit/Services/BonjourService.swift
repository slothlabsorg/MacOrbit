//
//  BonjourService.swift
//  MacOrbit
//

import Foundation
import Network
import Combine
import os.log

/// Handles mDNS/Bonjour discovery and advertising using Network framework.
/// Advertises this Mac's presence and browses for other MacOrbit instances on the local network.
@MainActor
final class BonjourService: ObservableObject {
    // MARK: - Published Properties

    @Published private(set) var discoveredPeers: [PeerMac] = []
    @Published private(set) var isAdvertising = false
    @Published private(set) var isBrowsing = false

    // MARK: - Private Properties

    private let serviceType = "_macorbit._tcp"
    private let logger = Logger(subsystem: "com.macorbit.app", category: "BonjourService")

    private var browser: NWBrowser?
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.macorbit.bonjour", qos: .userInitiated)

    /// The port this instance is listening on.
    private(set) var advertisedPort: UInt16?

    // MARK: - Initialization

    init() {
        logger.info("BonjourService initialized")
    }

    deinit {
        listener?.cancel()
        browser?.cancel()
    }

    // MARK: - Advertising

    /// Start advertising this Mac's presence on the local network.
    func startAdvertising(port: UInt16) {
        guard !isAdvertising else {
            logger.debug("Already advertising")
            return
        }

        do {
            let txtRecord = NWTXTRecord([
                "name": Host.current().localizedName ?? "Unknown Mac",
                "version": "1.0"
            ])

            let parameters = NWParameters()
            parameters.includePeerToPeer = true

            let listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: port)!)
            listener.service = NWListener.Service(
                name: Host.current().localizedName,
                type: serviceType,
                txtRecord: txtRecord
            )

            listener.stateUpdateHandler = { [weak self] state in
                Task { @MainActor [weak self] in
                    self?.handleListenerState(state)
                }
            }

            listener.newConnectionHandler = { [weak self] connection in
                self?.logger.debug("Bonjour listener received connection – handled by NetworkService")
                connection.cancel()
            }

            listener.start(queue: queue)
            self.listener = listener
            self.advertisedPort = port
            isAdvertising = true
            logger.info("Started advertising on port \(port)")
        } catch {
            logger.error("Failed to start advertising: \(error.localizedDescription)")
        }
    }

    /// Stop advertising.
    func stopAdvertising() {
        listener?.cancel()
        listener = nil
        isAdvertising = false
        advertisedPort = nil
        logger.info("Stopped advertising")
    }

    // MARK: - Browsing

    /// Start browsing for other MacOrbit instances on the network.
    func startBrowsing() {
        guard !isBrowsing else {
            logger.debug("Already browsing")
            return
        }

        let descriptor = NWBrowser.Descriptor.bonjour(type: serviceType, domain: nil)
        let parameters = NWParameters()
        parameters.includePeerToPeer = true

        let browser = NWBrowser(for: descriptor, using: parameters)

        browser.stateUpdateHandler = { [weak self] state in
            Task { @MainActor [weak self] in
                self?.handleBrowserState(state)
            }
        }

        browser.browseResultsChangedHandler = { [weak self] results, changes in
            Task { @MainActor [weak self] in
                self?.handleBrowseResults(results)
            }
        }

        browser.start(queue: queue)
        self.browser = browser
        isBrowsing = true
        logger.info("Started browsing for peers")
    }

    /// Stop browsing for peers.
    func stopBrowsing() {
        browser?.cancel()
        browser = nil
        isBrowsing = false
        discoveredPeers = []
        logger.info("Stopped browsing")
    }

    // MARK: - Convenience

    /// Start both advertising and browsing.
    func start(port: UInt16) async {
        startAdvertising(port: port)
        startBrowsing()
    }

    /// Stop both advertising and browsing.
    func stop() async {
        stopAdvertising()
        stopBrowsing()
    }

    // MARK: - Private Handlers

    private func handleListenerState(_ state: NWListener.State) {
        switch state {
        case .ready:
            logger.info("Bonjour listener ready")
        case .failed(let error):
            logger.error("Bonjour listener failed: \(error.localizedDescription)")
            isAdvertising = false
        case .cancelled:
            isAdvertising = false
        default:
            break
        }
    }

    private func handleBrowserState(_ state: NWBrowser.State) {
        switch state {
        case .ready:
            logger.info("Browser ready")
        case .failed(let error):
            logger.error("Browser failed: \(error.localizedDescription)")
            isBrowsing = false
        case .cancelled:
            isBrowsing = false
        default:
            break
        }
    }

    private func handleBrowseResults(_ results: Set<NWBrowser.Result>) {
        var peers: [PeerMac] = []

        for result in results {
            guard case let .service(name, _, _, _) = result.endpoint else { continue }

            // Skip our own service
            if name == Host.current().localizedName {
                continue
            }

            var peerName = name
            if case let .bonjour(txtRecord) = result.metadata {
                if let nameEntry = txtRecord["name"] {
                    peerName = nameEntry
                }
            }

            let peer = PeerMac(
                id: name,
                name: peerName,
                endpoint: result.endpoint,
                lastSeen: .now
            )
            peers.append(peer)
        }

        discoveredPeers = peers
        logger.info("Updated peers: \(peers.count) found")
    }
}
