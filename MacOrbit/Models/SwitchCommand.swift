//
//  SwitchCommand.swift
//  MacOrbit
//

import Foundation

/// TCP commands exchanged between Macs for peripheral switching.
enum SwitchCommand: Codable, Sendable {
    case disconnectAll
    case connectAll(devices: [String])   // List of Bluetooth MAC addresses to connect
    case ping
    case pong
    case deviceList(devices: [DeviceInfo])

    struct DeviceInfo: Codable, Identifiable, Hashable, Sendable {
        let id: String          // Bluetooth MAC address
        let name: String
        let type: DeviceType
    }
}
