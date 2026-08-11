//
//  MagicDevice.swift
//  MacOrbit
//

import Foundation

/// Represents the type of Magic peripheral device.
enum DeviceType: String, Codable, CaseIterable, Sendable {
    case keyboard
    case trackpad
    case mouse
    case unknown

    var displayName: String {
        switch self {
        case .keyboard: return "Keyboard"
        case .trackpad: return "Trackpad"
        case .mouse: return "Mouse"
        case .unknown: return "Unknown"
        }
    }
}

/// Model representing a Magic peripheral (keyboard, trackpad, mouse).
struct MagicDevice: Identifiable, Codable, Hashable, Sendable {
    let id: String          // Bluetooth MAC address
    var name: String
    var type: DeviceType
    var isConnected: Bool

    init(
        id: String = UUID().uuidString,
        name: String,
        type: DeviceType,
        isConnected: Bool = false
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.isConnected = isConnected
    }
}
