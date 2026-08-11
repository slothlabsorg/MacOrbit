//
//  MacOrbitApp.swift
//  MacOrbit
//

import SwiftUI

@main
struct MacOrbitApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var orbitManager = OrbitManager()

    var body: some Scene {
        MenuBarExtra("MacOrbit", systemImage: "arrow.triangle.swap") {
            MenuBarView()
                .environmentObject(orbitManager)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(orbitManager)
        }
    }
}
