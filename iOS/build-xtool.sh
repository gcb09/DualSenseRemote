#!/bin/bash
# Build and install DualSense Remote iOS app via xtool
# Run inside WSL: ./build-xtool.sh [--install] [--launch] [--device UDID]

set -e

PROJECT_DIR="$HOME/DualSenseRemote"
cd "$PROJECT_DIR"

INSTALL=false
LAUNCH=false
DEVICE=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --install) INSTALL=true ;;
        --launch) LAUNCH=true ;;
        --device) DEVICE="$2"; shift ;;
        --help|-h)
            echo "Usage: $0 [--install] [--launch] [--device UDID]"
            echo "  --install    Install app to connected device after build"
            echo "  --launch     Launch app on device after install"
            echo "  --device     Target specific device UDID"
            exit 0
            ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
    shift
done

# Build
echo "Building with xtool..."
xtool dev

if $INSTALL; then
    echo "Installing to device..."
    if [ -n "$DEVICE" ]; then
        xtool install --device "$DEVICE" .xtool/DualSenseRemote.app
    else
        xtool install .xtool/DualSenseRemote.app
    fi
fi

if $LAUNCH; then
    echo "Launching app..."
    if [ -n "$DEVICE" ]; then
        xtool launch --device "$DEVICE" com.yourcompany.DualSenseRemote
    else
        xtool launch com.yourcompany.DualSenseRemote
    fi
fi

echo "Done!"