//
//  MenuBarView.swift
//  MacOrbit
//

import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var orbitManager: OrbitManager

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with status indicator
            HStack {
                Text("MacOrbit")
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
                statusIndicator
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // My Devices Section
                    devicesSection

                    Divider()
                        .padding(.horizontal, 16)

                    // Available Macs Section
                    peersSection
                }
                .padding(.vertical, 8)
            }

            Divider()

            // Bottom toolbar
            HStack {
                if orbitManager.isSwitching {
                    ProgressView()
                        .controlSize(.small)
                    Text("Switching…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: { orbitManager.openSettings() }) {
                    Image(systemName: "gear")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .frame(width: 300, height: 400)
    }

    // MARK: - Status Indicator

    private var statusIndicator: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
            Text(statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var statusColor: Color {
        switch orbitManager.connectionStatus {
        case .connected:
            return .green
        case .searching:
            return .yellow
        case .disconnected:
            return .red
        }
    }

    private var statusText: String {
        switch orbitManager.connectionStatus {
        case .connected:
            return "Connected"
        case .searching:
            return "Searching…"
        case .disconnected:
            return "No Peers"
        }
    }

    // MARK: - Devices Section

    private var devicesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("My Devices")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)

            if orbitManager.localDevices.isEmpty {
                Text("No Magic devices detected")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
            } else {
                ForEach(orbitManager.localDevices) { device in
                    DeviceRow(device: device)
                        .padding(.horizontal, 16)
                }
            }
        }
    }

    // MARK: - Peers Section

    private var peersSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Available Macs")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)

            if orbitManager.discoveredPeers.isEmpty {
                Text("Searching for nearby Macs…")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
            } else {
                ForEach(orbitManager.discoveredPeers) { peer in
                    PeerRow(peer: peer) {
                        orbitManager.switchAllDevices(to: peer)
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }
}
