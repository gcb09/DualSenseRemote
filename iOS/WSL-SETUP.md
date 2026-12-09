# WSL + xtool Setup for Windows

Complete guide to building and installing the DualSense Remote iOS app on Windows using xtool via WSL.

## Prerequisites

1. **Windows 10/11** with WSL 2 enabled
2. **Ubuntu 22.04+** or **Debian 12+** in WSL
3. **USB/IP passthrough** for iPhone connection
4. **Apple ID** (free or paid Developer Program)
5. **iPhone 13** with iOS 17+ and USB cable

---

## Step-by-Step Setup

### 1. Install WSL and Ubuntu

Open **PowerShell as Administrator**:

```powershell
# Install WSL with Ubuntu
wsl --install -d Ubuntu-22.04

# Reboot when prompted
```

After reboot, Ubuntu will launch and prompt for username/password.

### 2. Set Up USB/IP Passthrough (USBIPD)

**In PowerShell (Admin):**

```powershell
# Install USBIPD-WIN
winget install dorssel.usbipd-win

# Reboot required
```

**In Ubuntu WSL:**

```bash
# Update and install USBIP tools
sudo apt update
sudo apt install -y linux-tools-generic hwdata

# Configure usbip command
sudo update-alternatives --install /usr/local/bin/usbip usbip /usr/lib/linux-tools/*/usbip 100

# Verify
usbip version
```

### 3. Bind iPhone to WSL

**In PowerShell (Admin) - with iPhone connected via USB:**

```powershell
# List USB devices
usbipd list

# Note the BUSID for your iPhone (e.g., 1-2, 2-1, etc.)
# Example output:
# Connected:
# BUSID  VID:PID    DEVICE
# 1-2    05ac:12a8  Apple iPhone

# Bind and attach to WSL
usbipd bind --busid 1-2
usbipd attach --wsl --busid 1-2
```

**Verify in WSL:**

```bash
lsusb
# Should show: ID 05ac:12a8 Apple, Inc. iPhone
```

> **Note**: You must re-run `usbipd attach` each time you reconnect the iPhone or restart WSL.

### 4. Install Dependencies in WSL

```bash
# Install Swift 6.4 toolchain
cd /tmp
wget https://download.swift.org/swift-6.4-release/ubuntu2204/swift-6.4-RELEASE/swift-6.4-RELEASE-ubuntu22.04.tar.gz
tar xzf swift-6.4-RELEASE-ubuntu22.04.tar.gz
sudo mv swift-6.4-RELEASE-ubuntu22.04 /usr/local/swift
echo 'export PATH=/usr/local/swift/usr/bin:$PATH' >> ~/.bashrc
source ~/.bashrc

# Verify Swift installation
swift --version
# Should output: Swift version 6.4 (swift-6.4-RELEASE)

# Install usbmuxd for device communication
sudo apt install -y usbmuxd libimobiledevice-utils

# Install xtool AppImage
curl -fL "https://github.com/xtool-org/xtool/releases/latest/download/xtool-$(uname -m).AppImage" -o xtool
chmod +x xtool
sudo mv xtool /usr/local/bin/

# Verify xtool
xtool --version
```

### 5. Download Xcode.xip (One-time)

xtool needs the iOS SDK from Xcode.

1. Go to https://developer.apple.com/download/all/
2. Sign in with your Apple ID
3. Search for **"Xcode 27.1"** (or latest stable)
4. Download `Xcode_27.1.xip` (~8 GB)
5. Copy to WSL home directory:

```bash
# From Windows (adjust path):
cp /mnt/c/Users/YOUR_USERNAME/Downloads/Xcode_27.1.xip ~/Xcode.xip

# Or download directly in WSL if you have browser access
```

### 6. Clone/Setup Project in WSL

```bash
# If using git (recommended)
cd ~
git clone https://github.com/YOUR_REPO/DualSenseRemote.git
cd DualSenseRemote/iOS/DualSenseRemote

# Or copy from Windows filesystem
# cp -r /mnt/c/Users/YOUR_USERNAME/DualSenseRemote/iOS/DualSenseRemote ~/DualSenseRemote
```

### 7. First-Time xtool Setup

```bash
cd ~/DualSenseRemote/iOS/DualSenseRemote

# Run setup wizard
xtool setup
```

**Setup wizard prompts:**
- **Authentication**: Choose "Password" (for free Apple ID) or "API Key" (paid program)
- **Apple ID**: Enter your Apple ID email
- **Password**: Enter your Apple ID password (or app-specific password)
- **Team**: Select your team (personal team for free account)
- **Xcode.xip path**: Enter `~/Xcode.xip` (or full path)

This will:
- Download and extract iOS SDK from Xcode.xip
- Register with Apple Developer Services
- Create certificates and provisioning profiles

### 8. Pair iPhone

```bash
# List connected devices
xtool devices

# If iPhone not listed, ensure USB passthrough worked
# On iPhone: Tap "Trust" when prompted, enter passcode

# Pair if needed
idevicepair pair
idevicepair validate
```

### 9. Enable Developer Mode on iPhone

Required for running development apps:

1. Settings → Privacy & Security → Developer Mode
2. Toggle **ON**
3. Restart iPhone when prompted
4. After restart: Settings → Privacy & Security → Developer Mode → Enable

### 10. Configure Bundle ID

Edit `xtool.yml` and `DualSenseRemote.entitlements`:

```bash
# Edit xtool.yml - change bundleID to something unique
nano xtool.yml
# bundleID: com.yourname.DualSenseRemote

# Edit entitlements - match the bundle ID
nano DualSenseRemote.entitlements
# <string>$(AppIdentifierPrefix)com.yourname.DualSenseRemote</string>
```

> **Important**: Bundle ID must be unique globally. Use reverse-domain notation (e.g., `com.github.yourusername.DualSenseRemote`).

### 11. Create App Icons

You need to provide PNG icons in `Sources/DualSenseRemote/Resources/Assets.xcassets/AppIcon.appiconset/`:

**Required sizes:**
| File | Size |
|------|------|
| Icon-20@2x.png | 40×40 |
| Icon-20@3x.png | 60×60 |
| Icon-29@2x.png | 58×58 |
| Icon-29@3x.png | 87×87 |
| Icon-40@2x.png | 80×80 |
| Icon-40@3x.png | 120×120 |
| Icon-60@2x.png | 120×120 |
| Icon-60@3x.png | 180×180 |
| Icon-76.png | 76×76 |
| Icon-76@2x.png | 152×152 |
| Icon-83.5@2x.png | 167×167 |
| Icon-1024.png | 1024×1024 |

**Quick option**: Use an online generator like https://appicon.co/ or https://makeappicon.com/
- Upload 1024×1024 source image
- Download iOS asset catalog
- Extract PNGs to the AppIcon.appiconset folder

### 12. Build and Install

```bash
cd ~/DualSenseRemote/iOS/DualSenseRemote

# First build (slow - downloads SDK, builds SwiftPM, signs)
xtool dev

# Build and install to connected device
xtool dev --install

# Build, install, and launch
xtool dev --install --launch
```

### 13. Trust Developer Certificate on iPhone

After first install, the app won't open until you trust the certificate:

1. Settings → General → VPN & Device Management
2. Tap your Apple ID under "Developer App"
3. Tap **Trust "your@email.com"**
4. Confirm

Now the app will launch!

---

## Daily Workflow

### From Windows (PowerShell)

```powershell
# Build only
.\build-xtool.ps1

# Build and install
.\build-xtool.ps1 -Install

# Build, install, and launch
.\build-xtool.ps1 -Install -Launch
```

### From WSL (Bash)

```bash
cd ~/DualSenseRemote/iOS/DualSenseRemote

# Build only
./build-xtool.sh

# Build and install
./build-xtool.sh --install

# Build, install, and launch
./build-xtool.sh --install --launch
```

### Edit Code

- Use **VS Code on Windows** with **Swift extension**
- Files at: `C:\Users\YOUR_USERNAME\DualSenseRemote\iOS\DualSenseRemote\Sources\DualSenseRemote\`
- After editing, run build command above
- Incremental builds take ~10-30 seconds

---

## Troubleshooting

### "No devices found" / xtool devices empty
- Ensure USB passthrough: `usbipd attach --wsl --busid X-Y`
- Check `lsusb` in WSL shows Apple device
- On iPhone: Trust computer, enter passcode
- Run `idevicepair pair` in WSL

### "Failed to create provisioning profile"
- Free Apple ID: Max 3 devices, 7-day expiry
- Delete old devices: `xtool ds devices delete --all` (if needed)
- Re-run `xtool setup` if certificates expired

### "App won't launch / crashes immediately"
- Trust certificate: Settings → General → VPN & Device Management
- Enable Developer Mode on iPhone
- Check `xtool launch` output for crash logs

### "Swift build fails"
- Ensure Swift 6.4: `swift --version`
- Clean build: `rm -rf .build && xtool dev`
- Check Package.swift syntax

### "Bonjour discovery not working"
- Ensure `NSBonjourServices` in Info.plist includes `_dualsense._udp`
- PC server must be running and on same network
- Check Windows Firewall allows UDP 26760

### Weekly re-signing (Free Apple ID)
Provisioning profiles expire after 7 days. Just re-run:
```bash
xtool dev --install
```

---

## Useful xtool Commands

```bash
# List devices
xtool devices

# Install specific app bundle
xtool install .xtool/DualSenseRemote.app

# Launch app
xtool launch com.yourcompany.DualSenseRemote

# Uninstall app
xtool uninstall com.yourcompany.DualSenseRemote

# View Apple Developer Services status
xtool ds profile list

# Clean build artifacts
rm -rf .build .xtool
```

---

## References

- xtool GitHub: https://github.com/xtool-org/xtool
- xtool Tutorial: https://xtool.sh/tutorials/xtool/first-app/
- USBIPD-WIN: https://github.com/dorssel/usbipd-win
- Swift Downloads: https://swift.org/download/
- Apple Developer Downloads: https://developer.apple.com/download/all/