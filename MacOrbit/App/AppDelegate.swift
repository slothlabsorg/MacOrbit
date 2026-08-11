import Cocoa
import IOBluetooth

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon - run as menu bar only app
        NSApp.setActivationPolicy(.accessory)

        // Request Bluetooth permissions
        requestBluetoothPermissions()

        // Start services
        startServices()
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Clean up services on termination
    }

    // MARK: - Private

    private func requestBluetoothPermissions() {
        // Trigger Bluetooth permission dialog by accessing the host controller
        let _ = IOBluetoothHostController.default()
    }

    private func startServices() {
        // Services are initialized via OrbitManager in the SwiftUI lifecycle
        // Additional setup that requires AppDelegate can go here
    }
}
