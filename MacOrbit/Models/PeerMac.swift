//
//  PeerMac.swift
//  MacOrbit
//

import Foundation
import Network

/// Model representing another Mac discovered on the network.
struct PeerMac: Identifiable, Hashable {
    let id: String
    var name: String
    var endpoint: NWEndpoint
    var devices: [MagicDevice]
    var lastSeen: Date
    var isConnected: Bool
    var deviceCount: Int { devices.count }

    init(
        id: String = UUID().uuidString,
        name: String,
        endpoint: NWEndpoint = .hostPort(host: "localhost", port: 0),
        devices: [MagicDevice] = [],
        lastSeen: Date = .now,
        isConnected: Bool = false,
        deviceCount: Int = 0
    ) {
        self.id = id
        self.name = name
        self.endpoint = endpoint
        self.devices = devices
        self.lastSeen = lastSeen
        self.isConnected = isConnected
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: PeerMac, rhs: PeerMac) -> Bool {
        lhs.id == rhs.id
    }
}
