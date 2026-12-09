# Building DualSense Remote for iOS via GitHub Actions (No Mac Required)

This guide walks you through building the iOS app as a signed `.ipa` using GitHub Actions macOS runners, then installing it on your iPhone 13 from Windows.

---

## 🎯 What You'll Get

- A signed `DualSenseRemote.ipa` built on every push to `main`
- Automatic weekly rebuilds (to refresh the 7-day dev provisioning profile)
- Downloadable artifact from GitHub Actions (7-day retention)
- Install on iPhone via **AltStore** or **Sideloadly** on Windows

---

## ✅ Prerequisites (One-Time Setup ~30 min)

### 1. Apple Developer Program (Free Tier)
- Go to: https://developer.apple.com/programs/enroll/
- Sign in with your Apple ID (create one if needed)
- Choose **"Individual"** → Free tier ($0/year)
- Complete enrollment (no credit card required)

### 2. Get Your iPhone UDID
**On iPhone:** Settings → General → About → scroll to **UDID** (copy it)

**Or on Windows (no Mac needed):**
1. Install iTunes from Microsoft Store
2. Connect iPhone via USB → trust computer
3. In iTunes: click device icon → Summary → click **Serial Number** until it shows **UDID**
4. Copy the UDID

### 3. Create Certificate & Provisioning Profile
In [Apple Developer Portal](https://developer.apple.com/account/):

**Certificate:**
1. Certificates → + → **"iOS Development"** → Continue
2. Upload CSR (Keychain Access → Certificate Assistant → Request a Certificate from a Certificate Authority → Save to disk)
   - *If no Mac: see "Exporting .p12 Without a Mac" below*
3. Download `.cer` → double-click to install in Keychain

**Provisioning Profile:**
1. Profiles → + → **"iOS App Development"** → Continue
2. App ID: Select your Bundle ID (create if needed: `com.yourname.DualSenseRemote`)
3. Select your **iOS Development certificate**
4. Select your **iPhone UDID** (registered in Devices)
5. Name it: `DualSenseRemote Development`
6. Download `.mobileprovision`

### 4. Export .p12 Certificate (Requires Mac Access)
**You need a Mac for this 5-minute step.** Options:
- Borrow a friend's Mac
- Rent a Mac cloud hour: MacInCloud (~$1/hr), MacStadium, GitHub Codespaces (macOS)
- Or: Use `fastlane match` (advanced, manages certs in repo)

**On Mac (Keychain Access):**
1. Open Keychain Access → "My Certificates"
2. Find "iPhone Developer: Your Name (TEAMID)"
3. Right-click → Export → save as `certificate.p12`
4. Set a password (remember it!)

### 5. Add GitHub Secrets
Go to your repo → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**

| Secret Name | Value |
|-------------|-------|
| `APPLE_CERT_P12` | `base64 -i certificate.p12 \| pbcopy` (copy output) |
| `APPLE_CERT_PASSWORD` | Your .p12 password |
| `APPLE_PROV_PROFILE` | `base64 -i DualSenseRemote_Development.mobileprovision \| pbcopy` |
| `APPLE_TEAM_ID` | From [Membership page](https://developer.apple.com/account/#/membership) (e.g., `ABC123DEFG`) |
| `BUNDLE_ID` | Your bundle ID, e.g., `com.yourname.DualSenseRemote` |

---

## 🏗️ Create the Xcode Project (One-Time, Needs Mac)

Since the repo contains only Swift source files (no `.xcodeproj`), you must create the project **once** on a Mac:

1. **Open Xcode** → Create New Project → **iOS App** → Next
2. **Product Name:** `DualSenseRemote`
3. **Bundle Identifier:** Match your `BUNDLE_ID` secret (e.g., `com.yourname.DualSenseRemote`)
4. **Interface:** SwiftUI, **Language:** Swift
5. Save to `iOS/DualSenseRemote/` (overwrites the folder)
6. **Delete** the generated `ContentView.swift`, `DualSenseRemoteApp.swift`, `Info.plist`
7. **Copy** all `.swift` files + `Info.plist` from the repo into the project (drag into Xcode navigator, "Copy items if needed")
8. Verify `Info.plist` has:
   - `NSBonjourServices` → `_dualsense._udp`
   - `UIBackgroundModes` → `network`
   - `UISupportedInterfaceOrientations` → Landscape only
9. **Signing & Capabilities** tab:
   - Team: Your Apple Developer Team
   - Bundle ID: Matches `BUNDLE_ID`
   - ✅ Automatically manage signing (or manual with your profile)
10. **Commit & push** the `iOS/DualSenseRemote/DualSenseRemote.xcodeproj/` folder

---

## 🚀 Triggering a Build

**Automatic:** Push to `main` branch
```bash
git add . && git commit -m "Add Xcode project" && git push origin main
```

**Manual:** GitHub → Actions → "Build iOS IPA" → **Run workflow**

**Scheduled:** Runs every Monday 06:00 UTC (refreshes 7-day profile)

---

## 📥 Download & Install on iPhone (Windows)

### Option A: AltStore (Recommended)
1. Install **AltServer** on Windows: https://altstore.io/
2. Connect iPhone via USB → trust computer
3. AltServer tray icon → Install AltStore → select your iPhone
4. On iPhone: Settings → General → VPN & Device Management → Trust your Apple ID
5. Download `DualSenseRemote.ipa` from GitHub Actions artifacts
6. Open AltStore on iPhone → My Apps → + → select IPA

### Option B: Sideloadly
1. Download: https://sideloadly.io/
2. Connect iPhone → enter Apple ID (for signing)
3. Drag IPA → Start → wait for install
4. Trust developer certificate on iPhone

---

## 🔄 Weekly Rebuild (Automatic)

The workflow runs every Monday via cron. The 7-day development provisioning profile expires weekly, so the scheduled rebuild ensures you always have a fresh IPA.

**To get the latest IPA:** Check Actions tab → latest "Build iOS IPA" run → download artifact.

---

## ❗ Troubleshooting

| Error | Fix |
|-------|-----|
| `No profiles for team` | Check `APPLE_TEAM_ID` matches certificate |
| `Bundle ID mismatch` | `BUNDLE_ID` secret must match Xcode project & provisioning profile |
| `Provisioning profile doesn't include device` | Re-create profile with your UDID in Apple Developer Portal |
| `Certificate not found` | `APPLE_CERT_P12` / `APPLE_CERT_PASSWORD` wrong; re-export .p12 |
| `xcodebuild: command not found` | Runner issue; re-run workflow |
| `IPA not produced` | Check "Export IPA" step logs; usually signing issue |

---

## 📝 Updating the App

1. Edit Swift files in repo
2. Push to `main`
3. GitHub Actions builds new IPA
4. Download & reinstall via AltStore/Sideloadly (overwrites previous)

---

## 💰 Cost Summary

| Item | Cost |
|------|------|
| Apple Developer Program | Free |
| GitHub Actions (public repo) | Free |
| GitHub Actions (private repo) | 2000 min/mo free, then ~$0.08/min |
| AltStore / Sideloadly | Free |
| Mac rental (one-time for .p12) | ~$1 (optional) |

**Total: $0–$1** for unlimited builds.