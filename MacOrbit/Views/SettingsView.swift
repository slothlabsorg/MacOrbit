//
//  SettingsView.swift
//  MacOrbit
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralTab()
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            DevicesTab()
                .tabItem {
                    Label("Devices", systemImage: "keyboard.fill")
                }

            AboutTab()
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 300)
    }
}

// MARK: - General Tab

struct GeneralTab: View {
    @AppStorage("macDisplayName") private var macDisplayName: String = Host.current().localizedName ?? "My Mac"
    @AppStorage("autoLaunchOnLogin") private var autoLaunchOnLogin: Bool = false

    var body: some View {
        Form {
            Section {
                TextField("Mac Display Name", text: $macDisplayName)
                    .textFieldStyle(.roundedBorder)
            } header: {
                Text("Identity")
            }

            Section {
                Toggle("Launch MacOrbit on login", isOn: $autoLaunchOnLogin)
            } header: {
                Text("Startup")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Devices Tab

struct DevicesTab: View {
    @EnvironmentObject var orbitManager: OrbitManager
    @State private var selectedDeviceID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            List(selection: $selectedDeviceID) {
                ForEach(orbitManager.localDevices) { device in
                    HStack(spacing: 10) {
                        Image(systemName: iconName(for: device.type))
                            .font(.system(size: 12))
                            .frame(width: 20)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(device.name)
                                .font(.body)
                            Text(device.type.displayName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Circle()
                            .fill(device.isConnected ? Color.green : Color.gray.opacity(0.4))
                            .frame(width: 6, height: 6)
                    }
                    .padding(.vertical, 2)
                    .tag(device.id)
                }
            }

            Divider()

            HStack(spacing: 8) {
                Button(action: { orbitManager.scanForDevices() }) {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("Scan for devices")

                Spacer()
            }
            .padding(8)
        }
        .padding()
    }

    private func iconName(for type: DeviceType) -> String {
        switch type {
        case .keyboard: return "keyboard.fill"
        case .trackpad: return "rectangle.and.hand.point.up.left.fill"
        case .mouse: return "computermouse.fill"
        case .unknown: return "questionmark.circle"
        }
    }
}

// MARK: - About Tab

struct AboutTab: View {
    private let appVersion: String = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    private let buildNumber: String = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "arrow.triangle.swap")
                .font(.system(size: 40))
                .foregroundStyle(Color.accentColor)

            Text("MacOrbit")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Version \(appVersion) (\(buildNumber))")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("Seamlessly switch Magic devices between Macs.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Link(destination: URL(string: "https://github.com/MacOrbit/MacOrbit")!) {
                HStack(spacing: 4) {
                    Image(systemName: "link")
                    Text("View on GitHub")
                }
                .font(.caption)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
}
