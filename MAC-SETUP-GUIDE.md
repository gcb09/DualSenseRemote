# Mac Setup Guide: One-Time iOS Build Configuration

**Time needed:** ~20 minutes  
**Required:** Friend's Mac with Xcode 15+ installed  
**Outcome:** Xcode project committed + certificates exported → GitHub Actions builds IPA forever

---

## 📋 Prerequisites (Do at Home on Windows First)

### 1. Apple Developer Program (Free Tier)
- Go to: https://developer.apple.com/programs/enroll/
- Sign in with your Apple ID → Choose **Individual** → Free ($0/year)
- Complete enrollment

### 2. Get Your iPhone UDID
**Option A: Via iTunes on Windows**
1. Install iTunes from Microsoft Store
2. Connect iPhone via USB → Trust computer
3. Click device icon → **Summary** tab
4. Click **Serial Number** repeatedly until it shows **UDID** (40-char hex)
5. Copy it

**Option B: On iPhone directly**
- Settings → General → About → scroll to **UDID** → long-press → Copy

### 3. Register UDID in Apple Developer Portal
1. Go to: https://developer.apple.com/account/resources/devices/list
2. **+** → Platform: **iOS** → Name: `My iPhone 13` → UDID: *paste yours*
3. **Continue** → **Register**

---

## 🖥️ On Your Friend's Mac (Do All in One Session)

### Step 1: Install Xcode (if not present)
```bash
# Check version
xcodebuild -version
# Should be 15.0+ (Xcode 15 = macOS 14+, Xcode 16 = macOS 15+)

# If not installed: App Store → Xcode (free, ~8 GB)
```

### Step 2: Clone the Repo
```bash
cd ~/Desktop
git clone https://github.com/YOUR_USERNAME/DualSenseRemote.git
cd DualSenseRemote
```

### Step 3: Create Xcode Project
1. **Open Xcode** → **Create New Project...** (⌘⇧N)
2. **iOS** → **App** → **Next**
3. **Product Name:** `DualSenseRemote`
4. **Team:** *Select your Apple ID team (should appear after sign-in)*
5. **Organization Identifier:** `com.yourname` (e.g., `com.goncalo`)
   - **Bundle Identifier** becomes: `com.yourname.DualSenseRemote`
   - **⚠️ THIS MUST MATCH** your `BUNDLE_ID` GitHub secret exactly
6. **Interface:** SwiftUI
7. **Language:** Swift
8. **Storage:** None
9. **Save to:** `iOS/DualSenseRemote/` (overwrite the folder)
   - Xcode creates `DualSenseRemote.xcodeproj` inside

### Step 4: Replace Generated Files with Repo Files
1. In Xcode **Project Navigator** (left sidebar), **delete**:
   - `ContentView.swift`
   - `DualSenseRemoteApp.swift`
   - `Info.plist` (the generated one)
   - *Right-click → Delete → Move to Trash*
2. **Drag from Finder** into Xcode navigator:
   - All `.swift` files from repo's `iOS/DualSenseRemote/`
   - `Info.plist` from repo's `iOS/DualSenseRemote/`
   - **Check "Copy items if needed"** → **Finish**

### Step 5: Verify Project Settings
**Select project root (blue icon) → Target "DualSenseRemote" → General:**
- **Bundle Identifier:** `com.yourname.DualSenseRemote` ✅
- **Team:** Your Apple ID team ✅
- **Deployment Target:** iOS 15.0+ ✅
- **Supported Destinations:** iPhone only ✅

**Signing & Capabilities tab:**
- ✅ **Automatically manage signing** (ON)
- **Team:** Your team selected
- **Bundle Identifier:** Matches above

**Info tab (Custom iOS Target Properties):**
Verify these exist (from repo's Info.plist):
| Key | Value |
|-----|-------|
| `NSBonjourServices` | Array: `_dualsense._udp` |
| `UIBackgroundModes` | Array: `network` |
| `UISupportedInterfaceOrientations` | Array: `UIInterfaceOrientationLandscapeLeft`, `UIInterfaceOrientationLandscapeRight` |
| `NSLocalNetworkUsageDescription` | "DualSense Remote needs network access..." |
| `NSNetworkVolumesUsageDescription` | "Required for local network discovery..." |

### Step 6: Build Once to Verify (⌘B)
- Should build **successfully** for "Any iOS Device (arm64)"
- If errors: fix missing imports, check Swift version

---

### Step 7: Create Certificate Signing Request (CSR)
**This is the ONLY step needing Keychain Access GUI**

1. Open **Keychain Access** (⌘Space → "Keychain Access")
2. Menu: **Keychain Access** → **Certificate Assistant** → **Request a Certificate from a Certificate Authority...**
3. Fill in:
   - **User Email Address:** Your Apple ID email
   - **Common Name:** Your Name (e.g., "Gonçalo Silva")
   - **CA Email Address:** (leave blank)
   - ✅ **Saved to disk** (not "Emailed to CA")
4. **Continue** → Save as `CertificateSigningRequest.certSigningRequest` on Desktop

---

### Step 8: Create iOS Development Certificate (in Browser)
1. On Mac (or your Windows): https://developer.apple.com/account/resources/certificates/list
2. **+** → **iOS Development** → **Continue**
3. **Choose File** → Select `CertificateSigningRequest.certSigningRequest` from Desktop
4. **Continue** → **Download** → `ios_development.cer`
5. Double-click `ios_development.cer` → installs into Keychain Access

---

### Step 9: Create Provisioning Profile (in Browser)
1. https://developer.apple.com/account/resources/profiles/list
2. **+** → **iOS App Development** → **Continue**
3. **App ID:** Select your Bundle ID (`com.yourname.DualSenseRemote`)
4. **Continue** → Select your **iOS Development certificate** (from Step 8)
5. **Continue** → Select **your iPhone UDID** (registered in Step 3)
6. **Continue** → Name: `DualSenseRemote Development` → **Generate**
6. **Download** → `DualSenseRemote_Development.mobileprovision`
7. Double-click to install (opens in Xcode)

---

### Step 10: Export .p12 Certificate (Keychain Access GUI)
1. **Keychain Access** → **My Certificates** (left sidebar)
2. Find: `iPhone Developer: Your Name (TEAMID)` → **Right-click → Export...**
3. Save as: `certificate.p12` on Desktop
4. **Password:** Set a strong password (e.g., `DualSense2024!`) → **Remember this!**
5. Keychain password prompt → Enter your Mac login password

---

### Step 11: Base64-Encode Secrets (Terminal)
```bash
cd ~/Desktop

# Certificate
base64 -i certificate.p12 | pbcopy
# → Paste into GitHub Secret: APPLE_CERT_P12

# Provisioning Profile
base64 -i DualSenseRemote_Development.mobileprovision | pbcopy
# → Paste into GitHub Secret: APPLE_PROV_PROFILE

# Team ID (from Developer Portal → Membership)
# Copy your Team ID (e.g., ABC123DEFG)
# → Paste into GitHub Secret: APPLE_TEAM_ID

# Bundle ID (exact string from Step 5)
# e.g., com.goncalo.DualSenseRemote
# → Paste into GitHub Secret: BUNDLE_ID

# Certificate password (from Step 10)
# → Paste into GitHub Secret: APPLE_CERT_PASSWORD
```

---

### Step 12: Add GitHub Secrets (on Windows or Mac browser)
1. GitHub → Your repo → **Settings** → **Secrets and variables** → **Actions**
2. **New repository secret** (5 times):

| Secret Name | Value |
|-------------|-------|
| `APPLE_CERT_P12` | Base64 from Step 11 (certificate.p12) |
| `APPLE_CERT_PASSWORD` | Your .p12 password (e.g., `DualSense2024!`) |
| `APPLE_PROV_PROFILE` | Base64 from Step 11 (profile.mobileprovision) |
| `APPLE_TEAM_ID` | Team ID (e.g., `ABC123DEFG`) |
| `BUNDLE_ID` | Bundle ID (e.g., `com.goncalo.DualSenseRemote`) |

---

### Step 13: Commit & Push Xcode Project
```bash
cd ~/Desktop/DualSenseRemote
git add iOS/DualSenseRemote/DualSenseRemote.xcodeproj/
git commit -m "Add Xcode project for CI builds"
git push origin main
```

---

## ✅ Verification: Trigger First Build

1. **GitHub → Actions** → "Build iOS IPA" → **Run workflow** → **Run workflow**
2. Wait ~5-10 minutes
3. **Artifacts** → Download `DualSenseRemote.ipa`
4. **Success!** 🎉

---

## 📱 Install on iPhone (Windows)

### Option A: AltStore (Recommended)
1. Install **AltServer** on Windows: https://altstore.io/
2. Connect iPhone via USB → Trust
3. AltServer tray → **Install AltStore** → Select iPhone
4. iPhone: Settings → General → VPN & Device Management → Trust your Apple ID
5. Download IPA from GitHub Actions → Open in AltStore → **My Apps** → **+** → Select IPA

### Option B: Sideloadly
1. Download: https://sideloadly.io/
2. Connect iPhone → Enter Apple ID
3. Drag IPA → **Start** → Wait
4. Trust certificate on iPhone

---

## 🔄 Future Updates

| Change | Action |
|--------|--------|
| Code changes | Push to `main` → Auto-build |
| New iPhone | Add UDID to portal → Regenerate profile → Re-export .p12 → Update secrets |
| Profile expires (7 days) | Weekly scheduled build auto-refreshes |

---

## 🆘 Troubleshooting

| Error | Fix |
|-------|-----|
| `No profiles for team` | `APPLE_TEAM_ID` wrong; check Membership page |
| `Bundle ID mismatch` | `BUNDLE_ID` secret ≠ Xcode project; must match exactly |
| `Provisioning profile doesn't include device` | Re-create profile with UDID in Developer Portal |
| `Certificate not found` | `APPLE_CERT_P12` / `APPLE_CERT_PASSWORD` wrong; re-export .p12 |
| `xcodebuild: command not found` | Re-run workflow (runner flake) |
| `IPA not produced` | Check "Export IPA" logs; usually signing issue |

---

## 📞 Need Help?

- **GitHub Actions logs:** Actions → failed run → expand steps
- **Xcode build errors:** Check "Build" step logs
- **Signing issues:** Verify all 5 secrets match exactly

---

**That's it!** One 20-minute Mac session → lifetime of automatic IPA builds. 🚀