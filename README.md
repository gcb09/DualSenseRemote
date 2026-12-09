# DualSense Remote

Use your iPhone 13 as a DualSense controller for Windows via WiFi.

## Current Status: Phase 3 Complete ✅ (iOS App Ready — xtool Build)

### What's Done

**Phase 1 - Protocol (Shared)**
- `Shared/Protocol.md` — Binary UDP packet format (48 bytes input, 16 bytes heartbeat), button bitmasks, CRC32, timing specs
- `PC/DualSenseServer/Models/ControllerInput.cs` — Parsed input struct + button constants
- `iOS/DualSenseRemote/Network/PacketEncoder.swift` — Packet encoding/decoding + button constants + CRC32

**Phase 2 - PC Server (Complete)**
- `PC/DualSenseServer/Network/UDPListener.cs` — Receives UDP packets, validates CRC32, parses to `ControllerInput`, raises events
- `PC/DualSenseServer/ViGEm/DualSenseEmulator.cs` — Creates virtual DualSense via ViGEmBus, maps protocol → ViGEm report
- `PC/DualSenseServer/UI/TrayApplication.cs` — System tray app: shows status, manages services, auto-start, firewall
- `PC/DualSenseServer/Services/FirewallService.cs` — Auto-creates inbound UDP 26760 rule (Private + Public profiles)
- `PC/DualSenseServer/Services/AutoStartService.cs` — Registry Run key for Windows auto-start
- `PC/DualSenseServer/Program.cs` — DI container, service registration, hosted service entry point
- `PC/DualSenseServer/DualSenseServer.csproj` — .NET 11 project with ViGEmClient, self-contained single-file publish
- `PC/build.ps1` — Build script for Release single-file executable

**Phase 3 - iOS App (Complete — xtool/SwiftPM Build)**
- `iOS/DualSenseRemote/Controller/VirtualControllerView.swift` — Main layout with all zones (sticks, D-pad, face buttons, shoulders, triggers, system buttons)
- `iOS/DualSenseRemote/Controller/StickZone.swift` — Analog stick touch handling with visual feedback + haptics
- `iOS/DualSenseRemote/Controller/TriggerZone.swift` — Analog trigger (L2/R2) drag handling with visual feedback + haptics
- `iOS/DualSenseRemote/Controller/ButtonZone.swift` — Face buttons (△○×□), shoulder buttons (L1/R1), D-pad, system buttons (Options/Create/PS)
- `iOS/DualSenseRemote/Network/UDPClient.swift` — Network.framework UDP client + Bonjour discovery (`_dualsense._udp`)
- `iOS/DualSenseRemote/Haptics/HapticEngine.swift` — Core Haptics wrapper (light/medium/heavy impacts, trigger resistance, stick feedback, connection patterns)
- `iOS/DualSenseRemote/Models/ControllerStateManager.swift` — Aggregates all input state, sends packets at 120 Hz
- `iOS/DualSenseRemote/ContentView.swift` — Root view with connection screen + server selection
- `iOS/DualSenseRemote/Settings/SettingsView.swift` — Settings (send rate, haptics toggle, debug overlay)
- `iOS/DualSenseRemote/DualSenseRemoteApp.swift` — App entry point
- `iOS/DualSenseRemote/Info.plist` — Required permissions (Bonjour, local network, background network)
- `iOS/DualSenseRemote/Package.swift` — SwiftPM manifest for xtool
- `iOS/DualSenseRemote/xtool.yml` — xtool configuration for iOS signing/provisioning
- `iOS/DualSenseRemote/DualSenseRemote.entitlements` — App entitlements
- `iOS/build-xtool.ps1` — Windows build script (PowerShell)
- `iOS/build-xtool.sh` — Linux/WSL build script (bash)

### Project Structure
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
    ├── build-xtool.ps1
    ├── build-xtool.sh
    ├── WSL-SETUP.md
    └── DualSenseRemote/
        ├── Package.swift
        ├── xtool.yml
        ├── DualSenseRemote.entitlements
        └── Sources/DualSenseRemote/
            ├── DualSenseRemoteApp.swift
            ├── ContentView.swift
            ├── Info.plist
            ├── Controller/
            │   ├── VirtualControllerView.swift
            │   ├── StickZone.swift
            │   ├── TriggerZone.swift
            │   └── ButtonZone.swift
            ├── Network/
            │   ├── PacketEncoder.swift
            │   └── UDPClient.swift
            ├── Haptics/
            │   └── HapticEngine.swift
            ├── Models/
            │   └── ControllerStateManager.swift
            └── Settings/
                └── SettingsView.swift
```

### Next Steps (Phase 4 - Testing & Polish)
1. **Test PC Server** — Build with `.\build.ps1`, install ViGEmBus, verify in `joy.cpl`
2. **Test iOS App** — Build with xtool (Windows/Linux), install on iPhone 13
3. **End-to-end test** — Connect iPhone to PC server, verify all inputs work in game
4. **Polish** — Custom icons, better UI, adaptive trigger simulation, gyro support

### Prerequisites (for running)

**Windows (PC Server):**
- [ViGEmBus Driver](https://github.com/ViGEm/ViGEmBus/releases) — install + reboot (required!)
- **.NET 11 SDK** (current LTS, Nov 2026) — `dotnet --version` should show 11.x
  - Download: https://dotnet.microsoft.com/download/dotnet/11.0

**iOS App (Build on Windows/Linux, run on iPhone):**
- **Windows:** WSL2 (Ubuntu 24.04 recommended) + xtool
- **Linux:** Native Ubuntu 24.04+ + xtool
- **Apple ID** (free tier works — 7-day provisioning expiry)
- **iPhone 13** on same WiFi as PC (connected via USB for initial install)
- See `iOS/WSL-SETUP.md` for detailed WSL + xtool installation guide

### Building

**PC Server (Windows):**
```powershell
cd PC
.\build.ps1
# Output: PC/publish/DualSenseRemoteServer.exe
```

**iOS App (Windows via WSL):**
```powershell
cd iOS
.\build-xtool.ps1
# Output: iOS/build/DualSenseRemote.ipa
```

**iOS App (Linux / WSL native):**
```bash
cd iOS
./build-xtool.sh
# Output: iOS/build/DualSenseRemote.ipa
```

### Building iOS App with xtool (Windows/Linux)

The iOS app uses **SwiftPM** (`Package.swift`) and **xtool** for cross-platform iOS builds. No macOS or Xcode required.

**One-time setup (Windows):**
1. Install WSL2: `wsl --install -d Ubuntu-24.04`
2. Follow `iOS/WSL-SETUP.md` to install xtool and configure Apple ID
3. Connect iPhone via USB, trust the computer

**Build & Install:**
```powershell
# Windows (PowerShell in WSL or native WSL terminal)
cd iOS
.\build-xtool.ps1

# The script will:
# 1. Build .ipa via xtool (auto-signs with your Apple ID)
# 2. Install to connected iPhone via ideviceinstaller
# 3. Launch the app on device
```

**Free Apple ID Note:** Free provisioning profiles expire after **7 days**. Re-run the build script weekly to refresh. Paid Apple Developer Program ($99/yr) extends to 1 year.

### Running

1. **Install ViGEmBus** on Windows (one-time, requires reboot)
2. **Run PC Server:** `PC/publish/DualSenseRemoteServer.exe` → appears in system tray
3. **Build & Install iOS App** (see above) → app appears on iPhone
4. **Connect:** App auto-discovers PC via Bonjour, tap to connect
5. **Test:** Open `joy.cpl` → "DualSense Controller" → Properties to verify input

### Protocol Quick Reference
| Packet | Direction | Size | Rate |
|--------|-----------|------|------|
| Input | iPhone → PC | 48 bytes | 60–120 Hz |
| Heartbeat | PC → iPhone | 16 bytes | 1 Hz |
| Discovery | Bonjour | — | On demand |

**Magic bytes:** `DNSD` (input), `HBTH` (heartbeat)  
**Port:** 26760 (UDP)  
**Service:** `_dualsense._udp`

### Architecture Overview
```
┌─────────────────┐     WiFi (UDP 26760)     ┌─────────────────┐
│   iPhone 13     │ ◄──────────────────────► │    Windows PC   │
│                 │                          │                 │
│  Touchscreen    │  Input packets (120 Hz)  │  ViGEmBus       │
│  + Core Haptics │  Heartbeat (1 Hz)        │  Virtual        │
│                 │  Bonjour discovery       │  DualSense      │
└─────────────────┘                          └─────────────────┘
```

### Known Limitations (v1.0)
- No adaptive trigger force feedback (requires iOS 17+ `CHHapticDynamicParameter`)
- No gyroscope/accelerometer support
- No touchpad emulation
- No light bar color control
- No speaker audio
- Background mode limited to ~30s on iOS (network background mode)
- **Free Apple ID provisioning expires after 7 days** (rebuild weekly)

### Future Enhancements
- Adaptive trigger simulation via `CHHapticDynamicParameter`
- Gyro/accel streaming (CoreMotion → protocol extension)
- Touchpad as virtual mouse/touchpad on PC
- Light bar RGB control
- Battery level sync to PC tray
- Multiple controller support