<#
.SYNOPSIS
    Builds the DualSense Remote Server for Windows (self-contained, single file).
#>

param(
    [string]$Configuration = "Release",
    [string]$Runtime = "win-x64",
    [string]$Framework = "net11.0"
)

Write-Host "Building DualSense Remote Server..." -ForegroundColor Cyan
Write-Host "Configuration: $Configuration" -ForegroundColor Gray
Write-Host "Runtime: $Runtime" -ForegroundColor Gray

$projectPath = "DualSenseServer\DualSenseServer.csproj"
$outputPath = "publish"

# Single-file bundling works only when running FROM project dir with RELATIVE output (2 levels up)
$projectDir = Join-Path (Get-Location) "DualSenseServer"
$projectPath = "DualSenseServer.csproj"
# Output goes to DualSenseRemote/publish (relative: ..\..\publish from project dir)
$outputPath = "..\..\publish"

# Clean first to avoid "Manifest state" bundling bug in .NET 11
Write-Host "`nCleaning..." -ForegroundColor Yellow
Push-Location $projectDir
dotnet clean $projectPath -c $Configuration
if ($LASTEXITCODE -ne 0) { Pop-Location; exit $LASTEXITCODE }

# Publish from project directory with relative output path
Write-Host "`nPublishing..." -ForegroundColor Yellow
dotnet publish `
    -c $Configuration `
    -r $Runtime `
    --self-contained true `
    -p:PublishSingleFile=true `
    -p:IncludeNativeLibrariesForSelfExtract=false `
    -o $outputPath
Pop-Location

if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Output is at repo root (DualSenseRemote\publish) due to relative path from project dir
$exePath = Join-Path (Get-Location) "..\publish\DualSenseRemoteServer.exe"
Write-Host "`n✅ Build successful!" -ForegroundColor Green
Write-Host "Executable: $exePath" -ForegroundColor Cyan

# Show file size
$sizeMB = [math]::Round((Get-Item $exePath).Length / 1MB, 1)
Write-Host "Size: $sizeMB MB" -ForegroundColor Cyan