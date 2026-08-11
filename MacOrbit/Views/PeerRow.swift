//
//  PeerRow.swift
//  MacOrbit
//

import SwiftUI

struct PeerRow: View {
    let peer: PeerMac
    let onSwitchAll: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            // Mac icon
            Image(systemName: "desktopcomputer")
                .font(.system(size: 14))
                .foregroundStyle(.primary)
                .frame(width: 24, height: 24)

            // Peer info
            VStack(alignment: .leading, spacing: 2) {
                Text(peer.name)
                    .font(.system(.body, design: .default))
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text(lastSeenText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Switch All button
            Button(action: onSwitchAll) {
                Text("Switch All →")
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .tint(.accentColor)
        }
        .padding(.vertical, 4)
    }

    private var lastSeenText: String {
        let interval = Date().timeIntervalSince(peer.lastSeen)
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m ago"
        } else {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        }
    }
}
