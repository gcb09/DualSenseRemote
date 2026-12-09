#!/bin/bash
# DualSense Remote iOS Build Script
# Run this on a Mac with Xcode installed

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/DualSenseRemote" && pwd)"
SCHEME="DualSenseRemote"
CONFIGURATION="Release"
DESTINATION="generic/platform=iOS"

echo "📱 Building DualSense Remote for iOS..."
echo "Project: $PROJECT_DIR"
echo "Scheme: $SCHEME"
echo "Configuration: $CONFIGURATION"

# Clean build
echo "🧹 Cleaning..."
xcodebuild clean -project "$PROJECT_DIR/DualSenseRemote.xcodeproj" -scheme "$SCHEME" -configuration "$CONFIGURATION"

# Build for device
echo "🔨 Building for device..."
xcodebuild build -project "$PROJECT_DIR/DualSenseRemote.xcodeproj" \
    -scheme "$SCHEME" \
    -configuration "$CONFIGURATION" \
    -destination "$DESTINATION" \
    CODE_SIGN_IDENTITY="iPhone Developer" \
    DEVELOPMENT_TEAM="YOUR_TEAM_ID" \
    -allowProvisioningUpdates

echo "✅ Build successful!"
echo ""
echo "To install on your iPhone:"
echo "1. Connect iPhone via USB"
echo "2. Open Xcode → Window → Devices and Simulators"
echo "3. Drag the .app from Products folder to your device"
echo ""
echo "Or use: xcodebuild -project ... -destination 'id=YOUR_DEVICE_UDID' install"