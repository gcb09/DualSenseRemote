<#
.SYNOPSIS
    Build and install DualSense Remote iOS app via xtool in WSL

.DESCRIPTION
    This script runs xtool commands inside WSL to build, install, and launch
    the DualSense Remote app on a connected iPhone.

.PARAMETER Install
    Install the app to the connected device after building

.PARAMETER Launch
    Launch the app on the device after installing

.PARAMETER DeviceUDID
    Specific device UDID to target (optional, uses first device if not specified)

.EXAMPLE
    .\build-xtool.ps1                    # Build only
    .\build-xtool.ps1 -Install           # Build and install
    .\build-xtool.ps1 -Install -Launch   # Build, install, and launch
    .\build-xtool.ps1 -Install -DeviceUDID "00008020-001234567890"  # Target specific device
#>

param(
    [switch]$Install,
    [switch]$Launch,
    [string]$DeviceUDID = ""
)

# Ensure WSL is available
if (-not (Get-Command wsl -ErrorAction SilentlyContinue)) {
    Write-Error "WSL not found. Install with: wsl --install"
    exit 1
}

# Project directory in WSL (assumes repo cloned to ~/DualSenseRemote in WSL)
$wslProjectDir = "~/DualSenseRemote"

# Build command
$buildCmd = "cd $wslProjectDir && xtool dev"

if ($Install) { $buildCmd += " --install" }
if ($Launch) { $buildCmd += " --launch" }
if ($DeviceUDID) { $buildCmd += " --device $DeviceUDID" }

Write-Host "Running in WSL: $buildCmd" -ForegroundColor Cyan

# Execute in WSL
try {
    wsl -e bash -c $buildCmd
} catch {
    Write-Error "Failed to execute in WSL: $_"
    exit 1
}

Write-Host "Done!" -ForegroundColor Green