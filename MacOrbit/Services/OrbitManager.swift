//
//  OrbitManager.swift
//  MacOrbit
//

import Foundation
import AppKit
import Network
import Combine
import os.log

/// Connection status for the menu bar indicator.
enum OrbitConnectionStatus {
    case connected
    case searching
    case disconnected
}

/// The main coordinator service that ties BonjourService, NetworkService, and BluetoothService together.
@MainActor
final class OrbitManager: ObservableObject {
    // MARK: - Published Properties

    @Published private(set) var discoveredPeers: [PeerMac] = []
    @Published private(set) var localDevices: [MagicDevice] = []
    @Published private(set) var connectionStatus: OrbitConnectionStatus = .disconnected
    @Published private(set) var isSwitching = false
    @Published var lastError: String?

    // MARK: - Services

    private let bonjourService: BonjourService
    private let networkService: NetworkService
    private let bluetoothService: BluetoothService

    // MARK: - Private Properties

    private let logger = Logger(subsystem: "com.macorbit.app", category: "OrbitManager")
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init() {
        bonjourService = BonjourService()
        networkService = NetworkService()
        bluetoothService = BluetoothService()

        setupBindings()
        setupCommandHandler()
        startServices()
        logger.info("OrbitManager initialized")
    }

    // MARK: - Public API (used by Views)

    /// Switch all local Magic devices to a target peer Mac.
    func switchAllDevices(to peer: PeerMac) {
        Task {
            await performSwitch(to: peer)
        }
    }

    /// Scan for Bluetooth devices (refresh).
    func scanForDevices() {
        bluetoothService.scanForMagicDevices()
    }

    /// Remove a device from tracked list (unregister).
    func removeDevice(_ device: MagicDevice) {
        // For now, just trigger a rescan - device management could be extended
        bluetoothService.scanForMagicDevices()
    }

    /// Open settings window.
    func openSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }

    // MARK: - Lifecycle

    private func startServices() {
        Task {
            do {
                try networkService.startListening()

                // Wait for listener port
                try await Task.sleep(for: .milliseconds(500))

                guard let port = networkService.listeningPort else {
                    logger.error("Failed to get listening port")
                    lastError = "Failed to start network listener"
                    return
                }

                await bonjourService.start(port: port)
                bluetoothService.startPeriodicScan()
                logger.info("All services started")
            } catch {
                logger.error("Failed to start services: \(error.localizedDescription)")
                lastError = error.localizedDescription
            }
        }
    }

    // MARK: - Switch Flow

    private func performSwitch(to peer: PeerMac) async {
        guard !isSwitching else {
            logger.warning("Switch already in progress")
            return
        }

        isSwitching = true
        defer { isSwitching = false }

        logger.info("Initiating switch to peer: \(peer.name)")

        do {
            let deviceAddresses = bluetoothService.connectedDeviceAddresses

            guard !deviceAddresses.isEmpty else {
                logger.warning("No connected devices to switch")
                lastError = "No connected devices to switch"
                return
            }

            // Connect to peer if needed
            try await networkService.connect(to: peer.endpoint, peerID: peer.id)

            // Step 1: Disconnect all local devices
            logger.info("Disconnecting \(deviceAddresses.count) local device(s)")
            try await bluetoothService.disconnectAllDevices()

            // Step 2: Tell the target Mac to connect the devices
            let connectCommand = SwitchCommand.connectAll(devices: deviceAddresses)
            try await networkService.send(command: connectCommand, to: peer.id)

            logger.info("Switch to \(peer.name) completed successfully")
        } catch {
            logger.error("Switch failed: \(error.localizedDescription)")
            lastError = "Switch failed: \(error.localizedDescription)"

            // Attempt to reconnect local devices on failure
            do {
                let addresses = bluetoothService.devices.map { $0.id }
                try await bluetoothService.connectDevices(addresses: addresses)
            } catch {
                logger.error("Failed to recover devices: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Private Methods

    private func setupBindings() {
        // Sync discovered peers from Bonjour
        bonjourService.$discoveredPeers
            .receive(on: DispatchQueue.main)
            .sink { [weak self] peers in
                self?.discoveredPeers = peers
                self?.updateConnectionStatus()
            }
            .store(in: &cancellables)

        // Sync local devices from Bluetooth
        bluetoothService.$devices
            .receive(on: DispatchQueue.main)
            .assign(to: &$localDevices)

        // Update status when network state changes
        networkService.$connectionState
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateConnectionStatus()
            }
            .store(in: &cancellables)
    }

    private func setupCommandHandler() {
        networkService.onCommand { [weak self] command, senderID in
            Task { @MainActor [weak self] in
                self?.handleIncomingCommand(command, from: senderID)
            }
        }
    }

    private func handleIncomingCommand(_ command: SwitchCommand, from senderID: String) {
        logger.info("Received command from \(senderID)")

        switch command {
        case .disconnectAll:
            Task {
                do {
                    try await bluetoothService.disconnectAllDevices()
                    logger.info("Disconnected all devices per request from \(senderID)")
                } catch {
                    logger.error("Failed to disconnect: \(error.localizedDescription)")
                }
            }

        case .connectAll(let addresses):
            Task {
                do {
                    try await bluetoothService.connectDevices(addresses: addresses)
                    logger.info("Connected \(addresses.count) device(s) per request from \(senderID)")
                } catch {
                    logger.error("Failed to connect: \(error.localizedDescription)")
                }
            }

        case .ping:
            Task {
                try? await networkService.send(command: .pong, to: senderID)
            }

        case .pong:
            logger.debug("Received pong from \(senderID)")

        case .deviceList:
            logger.debug("Received device list from \(senderID)")
        }
    }

    private func updateConnectionStatus() {
        if !discoveredPeers.isEmpty {
            connectionStatus = .connected
        } else if bonjourService.isBrowsing {
            connectionStatus = .searching
        } else {
            connectionStatus = .disconnected
        }
    }
}
