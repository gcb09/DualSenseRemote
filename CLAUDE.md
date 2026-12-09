# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**DualSense Remote** - Uses an iPhone 13 as a DualSense controller for Windows via WiFi.

**Architecture:**
- **iOS App** (Swift/SwiftUI) — Touchscreen controller UI, Core Haptics, Network.framework UDP + Bonjour
- **PC Server** (.NET 11, C#) — ViGEmBus virtual DualSense, system tray UI, firewall/auto-start services
- **Shared Protocol** — Binary UDP packets (48 bytes input @ 60–120 Hz, 16 bytes heartbeat @ 1 Hz), CRC32, Bonjour discovery (`_dualsense._udp` on port 26760)

## Commands

### PC Server (Windows)

```powershell
# Build (from PC directory)
cd PC
.\build.ps1
# Output: PC/publish/DualSenseRemoteServer.exe

# Run
PC/publish/DualSenseRemoteServer.exe

# Development build (not single-file)
dotnet build PC/DualSenseServer/DualSenseServer.csproj -c Debug
dotnet run --project PC/DualSenseServer/DualSenseServer.csproj
```

**Prerequisites:**
- [ViGEmBus Driver](https://github.com/ViGEm/ViGEmBus/releases) — install + reboot (required!)
- .NET 11 SDK

### iOS App (macOS)

```bash
# Build (from iOS directory, run on Mac)
cd iOS
./build.sh
# Then open Xcode, select team, connect iPhone, Cmd+R
```

**Prerequisites:**
- Xcode 15+
- Apple Developer Account (free for personal device testing)
- iPhone 13 on same WiFi as PC

## High-Level Architecture

```
┌─────────────────┐     WiFi (UDP 26760)     ┌─────────────────┐
│   iPhone 13     │ ◄──────────────────────► │    Windows PC   │
│                 │                          │                 │
│  Touchscreen    │  Input packets (120 Hz)  │  ViGEmBus       │
│  + Core Haptics │  Heartbeat (1 Hz)        │  Virtual        │
│                 │  Bonjour discovery       │  DualSense      │
└─────────────────┘                          └─────────────────┘
```

### PC Server (`.NET 11`, `WinForms` for tray)

| Component | Responsibility |
|-----------|----------------|
| `Program.cs` | DI container, service registration, hosted service entry point |
| `UDPListener.cs` | Receives UDP packets, validates CRC32/magic, parses to `ControllerInput`, sends heartbeat ACK |
| `DualSenseEmulator.cs` | ViGEmClient wrapper: connects virtual DualSense, maps protocol → ViGEm report |
| `TrayApplication.cs` | System tray: status, client IP, auto-start toggle, firewall management |
| `FirewallService.cs` | Creates inbound UDP 26760 rule (Private + Public profiles) via COM `NetFwTypeLib` |
| `AutoStartService.cs` | Registry Run key (`HKCU\Software\Microsoft\Windows\CurrentVersion\Run`) |

**Key data flow:** `UDPListener.InputReceived` → `TrayApplication.OnInputReceived` → `DualSenseEmulator.UpdateState()`

### iOS App (SwiftUI + Network.framework)

| Component | Responsibility |
|-----------|----------------|
| `VirtualControllerView.swift` | Main layout composing all touch zones (sticks, D-pad, face buttons, shoulders, triggers, system buttons) |
| `ControllerStateManager.swift` | Aggregates input state, sends packets at 120 Hz via `Timer` |
| `UDPClient.swift` | Network.framework UDP + Bonjour browser (`_dualsense._udp`), auto-reconnect with exponential backoff |
| `PacketEncoder.swift` | `InputPacket`/`HeartbeatPacket` structs, CRC32, button bitmask constants |
| `HapticEngine.swift` | Core Haptics wrapper: light/medium/heavy impacts, trigger resistance, stick feedback, connection patterns |
| `StickZone.swift` / `TriggerZone.swift` / `ButtonZone.swift` | Touch handling with visual feedback + haptics |

**Key data flow:** Touch zones → `ControllerStateManager` (state aggregation) → 120 Hz timer → `InputPacket.encode()` → `UDPClient.send()`

### Shared Protocol (`Shared/Protocol.md`)

- **Input Packet (iOS → PC):** 48 bytes, magic `DNSD` (0x44534E44), CRC32 of bytes 0-43
- **Heartbeat Packet (PC → iOS):** 16 bytes, magic `HBTH` (0x48425448), echoes sequence, server timestamp
- **Button Bitmask:** 32-bit (face, shoulders, D-pad, stick presses, system buttons)
- **Sticks:** int16 (-32768..32767), center=0
- **Triggers:** uint8 (0..255)
- **Discovery:** Bonjour `_dualsense._udp`, TXT records: `version`, `port`, `name`

## Important Implementation Details

### PC Server

- **ViGEm mapping:** Protocol int16 sticks → ViGEm byte (0..255): `(value + 32768) >> 8`, Y inverted
- **Triggers:** Direct pass-through (both uint8 0..255)
- **Heartbeat:** Sent per input packet (not strictly 1 Hz) to client endpoint
- **Client timeout:** 5 seconds no packets = disconnect (tracked in `UDPListener.IsClientConnected`)
- **Firewall:** COM interop via `NetFwTypeLib`, requires admin for rule creation (gracefully fails if no permission)
- **Auto-start:** Registry key with `--minimized` arg (handled in `Program.cs` implicitly)

### iOS App

- **Send rate:** 120 Hz (8.33 ms interval) via `Timer` + `RunLoop.common` for touch responsiveness
- **Bonjour:** `NWBrowser` for `_dualsense._udp`, resolves TXT records for port/version
- **Reconnect:** Exponential backoff (1, 2, 4, 8, 16, 30s max)
- **Haptics:** `CHHapticEngine` on dedicated queue, auto-restart on stop/reset
- **Battery:** `UIDevice.current.batteryLevel` (requires `isBatteryMonitoringEnabled = true`)
- **Background:** Limited to ~30s via network background mode

## Testing & Verification

1. **PC Server test:** Run `PC/publish/DualSenseRemoteServer.exe`, check system tray, verify in `joy.cpl` → "DualSense Controller" → Properties
2. **iOS App test:** Open in Xcode, sign with Apple Developer account, run on iPhone 13
3. **End-to-end:** Connect iPhone to PC server (auto-discovers via Bonjour), verify all inputs work in game

## Known Limitations (v1.0)

- No adaptive trigger force feedback (requires iOS 17+ `CHHapticDynamicParameter`)
- No gyroscope/accelerometer support
- No touchpad emulation
- No light bar color control
- No speaker audio
- Background mode limited to ~30s on iOS

## File Structure

```
DualSenseRemote/
├── Shared/
│   └── Protocol.md
├── PC/
│   ├── DualSenseServer/
│   │   ├── Models/ControllerInput.cs
│   │   ├── Network/UDPListener.cs
│   │   ├── ViGEm/DualSenseEmulator.cs
│   │   ├── UI/TrayApplication.cs
│   │   ├── Services/FirewallService.cs
│   │   ├── Services/AutoStartService.cs
│   │   ├── Program.cs
│   │   ├── DualSenseServer.csproj
│   │   ├── app.manifest
│   │   └── build.ps1
│   └── build.ps1
└── iOS/
    ├── DualSenseRemote/
    │   ├── DualSenseRemoteApp.swift
    │   ├── ContentView.swift
    │   ├── Info.plist
    │   ├── Controller/
    │   │   ├── VirtualControllerView.swift
    │   │   ├── StickZone.swift
    │   │   ├── TriggerZone.swift
    │   │   └── ButtonZone.swift
    │   ├── Network/
    │   │   ├── PacketEncoder.swift
    │   │   └── UDPClient.swift
    │   ├── Haptics/
    │   │   └── HapticEngine.swift
    │   ├── Models/
    │   │   └── ControllerStateManager.swift
    │   └── Settings/
    │       └── SettingsView.swift
    └── build.sh
```

## Development Notes

- **Protocol changes:** Update both `Shared/Protocol.md`, `PC/DualSenseServer/Models/ControllerInput.cs` + `ButtonMap`, and `iOS/DualSenseRemote/Network/PacketEncoder.swift` + `ButtonMap` simultaneously
- **CRC32:** Both implementations use polynomial 0xEDB88320, init 0xFFFFFFFF, final XOR 0xFFFFFFFF, reflect in/out
- **Single-file publish:** `build.ps1` produces ~50MB self-contained exe (includes ViGEmClient native libs)
- **iOS signing:** `build.sh` uses `CODE_SIGN_IDENTITY="iPhone Developer"` — replace `DEVELOPMENT_TEAM` with your Team ID

## xtool Migration (Windows + WSL)

### Key Learnings
1. xtool is a cross-platform Xcode replacement that builds SwiftPM packages into iOS apps
2. Requires WSL 2 + Ubuntu on Windows with USB/IP passthrough for device connection
3. Uses Swift 6.4 toolchain on Linux
4. Needs Xcode.xip (~8GB) downloaded once for iOS SDK extraction
5. Free Apple ID: 7-day provisioning expiry, 3 device limit
6. Paid Apple Developer Program ($99/yr): 1-year profiles, App Store distribution

### Project Structure Changes
- Moved from flat structure to SwiftPM standard: `Sources/DualSenseRemote/`
- Added `Package.swift` manifest
- Added `xtool.yml` configuration (bundleID, infoPath, iconPath, entitlementsPath, resources)
- Added `DualSenseRemote.entitlements` for network/multicast permissions
- Added `AppIcon.appiconset` with `Contents.json` (12 required icon sizes)
- Info.plist `CFBundleIdentifier` changed to `$(PRODUCT_BUNDLE_IDENTIFIER)` placeholder

### Build Process Changes
- Old: `./build.sh` (xcodebuild on macOS)
- New: `xtool dev` in WSL (builds, signs, installs)
- Windows wrapper: `build-xtool.ps1` calls `wsl -e bash -c "xtool dev"`
- WSL script: `build-xtool.sh` with `--install`, `--launch`, `--device` flags

### Common Errors & Solutions
1. **"No devices found"** → USB/IP passthrough not working, run `usbipd attach --wsl --busid X-Y`
2. **"Failed to create provisioning profile"** → Free Apple ID limits (3 devices, 7 days), delete old or re-run setup
3. **"App won't launch"** → Trust certificate in Settings → General → VPN & Device Management
4. **"Swift build fails"** → Ensure Swift 6.4, clean `.build` folder
5. **"Bonjour not working"** → Verify `NSBonjourServices` in Info.plist, check firewall

### Weekly Maintenance (Free Apple ID)
- Provisioning expires every 7 days
- Re-run `xtool dev --install` to refresh
- Consider automation or upgrade to paid program