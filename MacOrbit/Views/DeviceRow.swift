//
//  DeviceRow.swift
//  MacOrbit
//

import SwiftUI

struct DeviceRow: View {
    let device: MagicDevice

    var body: some View {
        HStack(spacing: 10) {
            // Device icon
            Image(systemName: iconName)
                .font(.system(size: 14))
                .foregroundStyle(.primary)
                .frame(width: 24, height: 24)

            // Device name and type badge
            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                    .font(.system(.body, design: .default))
                    .lineLimit(1)

                Text(device.type.displayName)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(
                        Capsule()
                            .fill(Color.secondary.opacity(0.15))
                    )
            }

            Spacer()

            // Connection status indicator
            Circle()
                .fill(device.isConnected ? Color.green : Color.gray.opacity(0.4))
                .frame(width: 6, height: 6)
        }
        .padding(.vertical, 4)
    }

    private var iconName: String {
        switch device.type {
        case .keyboard:
            return "keyboard.fill"
        case .trackpad:
            return "rectangle.and.hand.point.up.left.fill"
        case .mouse:
            return "computermouse.fill"
        case .unknown:
            return "questionmark.circle"
        }
    }
}
