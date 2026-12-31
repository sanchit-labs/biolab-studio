# Build a single-file Windows .exe with PyInstaller.
# Usage (PowerShell): scripts/build_windows_app.ps1 [-AppVersion 0.1.1]
param(
    [string]$AppVersion = "0.1.1"
)
$ErrorActionPreference = "Stop"

$ProjectDir = Split-Path -Parent $PSScriptRoot
$DistDir = Join-Path $ProjectDir "build/windows-dist"
$WorkDir = Join-Path $ProjectDir "build/windows-work"
$SpecDir = Join-Path $ProjectDir "build/specs"

New-Item -ItemType Directory -Force -Path $SpecDir | Out-Null

pyinstaller `
    --windowed `
    --onefile `
    --noconfirm `
    --clean `
    --name "BioLab Studio" `
    --distpath $DistDir `
    --workpath $WorkDir `
    --specpath $SpecDir `
    (Join-Path $ProjectDir "src/biolab_studio/main.py")

if ($LASTEXITCODE -ne 0) {
    throw "PyInstaller build failed with exit code $LASTEXITCODE"
}

Write-Host "Built: $DistDir/BioLab Studio.exe (version $AppVersion)"
