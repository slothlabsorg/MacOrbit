//
//  BluetoothService.swift
//  MacOrbit
//

import Foundation
import IOBluetooth
import Combine
import os.log

/// Handles Bluetooth device management for Apple Magic devices using IOBluetooth framework.
@MainActor
final class BluetoothService: ObservableObject {
    // MARK: - Published Properties

    @Published private(set) var devices: [MagicDevice] = []
    @Published private(set) var isScanning = false

    // MARK: - Constants

    private static let magicDevicePrefixes = [
        "Magic Keyboard",
        "Magic Mouse",
        "Magic Trackpad"
    ]

    // MARK: - Private Properties

    private let logger = Logger(subsystem: "com.macorbit.app", category: "BluetoothService")
    private var scanTimer: Timer?

    // MARK: - Initialization

    init() {
        logger.info("BluetoothService initialized")
        scanForMagicDevices()
    }

    // MARK: - Scanning

    /// Scan for connected and paired Magic devices.
    func scanForMagicDevices() {
        isScanning = true
        logger.info("Scanning for Magic devices...")

        var foundDevices: [MagicDevice] = []

        guard let pairedDevices = IOBluetoothDevice.pairedDevices() else {
            logger.debug("No paired devices found")
            devices = []
            isScanning = false
            return
        }

        for case let device as IOBluetoothDevice in pairedDevices {
            guard let name = device.name else { continue }

            let isMagicDevice = Self.magicDevicePrefixes.contains { prefix in
                name.hasPrefix(prefix)
            }
            guard isMagicDevice else { continue }

            let deviceType = classifyDevice(name: name)
            let magicDevice = MagicDevice(
                id: device.addressString ?? "unknown",
                name: name,
                type: deviceType,
                isConnected: device.isConnected()
            )
            foundDevices.append(magicDevice)
        }

        devices = foundDevices
        isScanning = false
        logger.info("Found \(foundDevices.count) Magic device(s)")
    }

    /// Start periodic scanning for device changes.
    func startPeriodicScan(interval: TimeInterval = 5.0) {
        stopPeriodicScan()
        scanForMagicDevices()

        scanTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.scanForMagicDevices()
            }
        }
        logger.info("Started periodic scan with interval: \(interval)s")
    }

    /// Stop periodic scanning.
    func stopPeriodicScan() {
        scanTimer?.invalidate()
        scanTimer = nil
        logger.debug("Stopped periodic scan")
    }

    // MARK: - Device Connection Management

    /// Force-connect a Bluetooth device by its MAC address.
    @discardableResult
    func connectDevice(address: String) async throws -> Bool {
        logger.info("Attempting to connect device: \(address)")

        guard let device = IOBluetoothDevice(addressString: address) else {
            logger.error("Failed to create device reference for address: \(address)")
            throw BluetoothServiceError.deviceNotFound(address: address)
        }

        let result = device.openConnection()

        if result == kIOReturnSuccess {
            logger.info("Successfully connected device: \(address)")
            scanForMagicDevices()
            return true
        } else {
            logger.error("Failed to connect device \(address), IOReturn: \(result)")
            throw BluetoothServiceError.connectionFailed(address: address, code: result)
        }
    }

    /// Disconnect a Bluetooth device by its MAC address.
    @discardableResult
    func disconnectDevice(address: String) async throws -> Bool {
        logger.info("Attempting to disconnect device: \(address)")

        guard let device = IOBluetoothDevice(addressString: address) else {
            logger.error("Failed to create device reference for address: \(address)")
            throw BluetoothServiceError.deviceNotFound(address: address)
        }

        let result = device.closeConnection()

        if result == kIOReturnSuccess {
            logger.info("Successfully disconnected device: \(address)")
            scanForMagicDevices()
            return true
        } else {
            logger.error("Failed to disconnect device \(address), IOReturn: \(result)")
            throw BluetoothServiceError.disconnectionFailed(address: address, code: result)
        }
    }

    /// Disconnect all currently connected Magic devices.
    func disconnectAllDevices() async throws {
        logger.info("Disconnecting all Magic devices...")
        let connectedDevices = devices.filter { $0.isConnected }
        for device in connectedDevices {
            try await disconnectDevice(address: device.id)
        }
        logger.info("All devices disconnected")
    }

    /// Connect all devices from a list of MAC addresses.
    func connectDevices(addresses: [String]) async throws {
        logger.info("Connecting \(addresses.count) device(s)...")
        for address in addresses {
            do {
                try await connectDevice(address: address)
            } catch {
                logger.error("Failed to connect device \(address): \(error.localizedDescription)")
            }
        }
        scanForMagicDevices()
    }

    /// Get the list of currently connected Magic device addresses.
    var connectedDeviceAddresses: [String] {
        devices.filter { $0.isConnected }.map { $0.id }
    }

    // MARK: - Private Methods

    private func classifyDevice(name: String) -> DeviceType {
        if name.hasPrefix("Magic Keyboard") { return .keyboard }
        if name.hasPrefix("Magic Mouse") { return .mouse }
        if name.hasPrefix("Magic Trackpad") { return .trackpad }
        return .unknown
    }
}

// MARK: - Errors

enum BluetoothServiceError: LocalizedError {
    case deviceNotFound(address: String)
    case connectionFailed(address: String, code: IOReturn)
    case disconnectionFailed(address: String, code: IOReturn)

    var errorDescription: String? {
        switch self {
        case .deviceNotFound(let address):
            return "Bluetooth device not found at address: \(address)"
        case .connectionFailed(let address, let code):
            return "Failed to connect to device \(address) (code: \(code))"
        case .disconnectionFailed(let address, let code):
            return "Failed to disconnect device \(address) (code: \(code))"
        }
    }
}
