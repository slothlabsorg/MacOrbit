# MacOrbit

Switch your Magic Keyboard, Trackpad, and Mouse between Macs with a single click. No more System Settings. No more unpairing.

## Features

- **One-Click Switch** — Switch all your Magic devices to another Mac instantly from the menu bar
- **Auto-Discovery** — Macs running MacOrbit find each other automatically via Bonjour (mDNS)
- **All Magic Devices** — Supports Magic Keyboard (including Touch ID), Magic Trackpad, and Magic Mouse
- **Completely Local** — All communication stays on your local network. No cloud, no accounts, no analytics
- **Menu Bar App** — Lives in the menu bar, no dock icon clutter
- **macOS Native** — Built with SwiftUI and IOBluetooth for a lightweight, native experience

## How It Works

Apple's Magic accessories (Keyboard, Trackpad, Mouse) can only pair with one Mac at a time. Switching normally requires connecting via USB to re-pair — painful if you work with multiple Macs.

MacOrbit solves this by:

1. **Discovery** — Macs running MacOrbit find each other on the local network using Bonjour/mDNS
2. **TCP Communication** — Macs exchange switch commands over a local TCP connection
3. **Bluetooth Force-Connect** — When you click "Switch All", MacOrbit disconnects devices locally and tells the target Mac to force-pair them using IOBluetooth
4. **Recovery** — If a switch fails, MacOrbit reconnects devices to the original Mac

## Build

```bash
# Using Swift Package Manager
swift build
swift run MacOrbit

# Or open in Xcode
open Package.swift
```

## Requirements

- macOS 14.0 (Sonoma) or later
- Two or more Macs on the same local network
- MacOrbit installed on all participating Macs

## License

MIT — see [LICENSE](LICENSE) for details.
