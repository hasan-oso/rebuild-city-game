param (
    [ValidateSet("test", "live", "off")]
    [string]$Mode = "test",

    [ValidateSet("YES", "NO")]
    [string]$AllowLive = "NO",

    [ValidateSet("apk", "appbundle")]
    [string]$Target = "apk",

    [string]$OutPath = "",

    [switch]$SkipBuild = $false
)

$ErrorActionPreference = "Stop"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Omranha / Rebuild City Official Release Build Script" -ForegroundColor Cyan
Write-Host "  Target: $Target | Mode: $Mode | AllowLive: $AllowLive" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# Guard against accidental live ads
if ($Mode -eq "live" -and $AllowLive -ne "YES") {
    Write-Error "CRITICAL REJECTION: Mode 'live' requires explicit -AllowLive YES. Aborting build."
    exit 1
}

$repoRoot = (Resolve-Path "$PSScriptRoot/..").Path
Set-Location $repoRoot

$builtArtifact = ""

if (-not $SkipBuild) {
    $dartDefines = @()
    if ($Mode -eq "live" -and $AllowLive -eq "YES") {
        Write-Host "WARNING: LIVE AD UNITS REQUESTED WITH EXPLICIT CONFIRMATION." -ForegroundColor Yellow
        $dartDefines += "--dart-define=ADS_MODE=live"
        $dartDefines += "--dart-define=ALLOW_LIVE=YES"
    } else {
        Write-Host "Building in STRICT TEST/OFF MODE (Live ad units locked out)." -ForegroundColor Green
        $dartDefines += "--dart-define=ADS_MODE=test"
        $dartDefines += "--dart-define=ALLOW_LIVE=NO"
    }

    $buildArgs = @("build", $Target, "--release") + $dartDefines
    Write-Host "Executing: flutter $($buildArgs -join ' ')" -ForegroundColor Cyan
    & flutter @buildArgs
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Flutter build failed with code $LASTEXITCODE."
        exit $LASTEXITCODE
    }
}

if ($Target -eq "apk") {
    $builtArtifact = Join-Path $repoRoot "build/app/outputs/flutter-apk/app-release.apk"
} else {
    $builtArtifact = Join-Path $repoRoot "build/app/outputs/bundle/release/app-release.aab"
}

if (-not (Test-Path $builtArtifact)) {
    Write-Error "Expected build artifact not found at: $builtArtifact"
    exit 1
}

Write-Host "`nArtifact generated at: $builtArtifact" -ForegroundColor Green
Write-Host "Running Ad Unit Security Verification..." -ForegroundColor Cyan

$verifyScript = Join-Path $repoRoot "tool/verify_apk_ads.py"
$verifyOutput = & python $verifyScript $builtArtifact --mode $Mode
$verifyExit = $LASTEXITCODE

Write-Host $verifyOutput

if ($verifyExit -ne 0) {
    Write-Error "SECURITY VERIFICATION FAILED! The artifact violated ad safety rules."
    exit 1
}

if ($OutPath -ne "") {
    $targetDir = Split-Path -Parent $OutPath
    if ($targetDir -and -not (Test-Path $targetDir)) {
        New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    }
    Copy-Item -Path $builtArtifact -Destination $OutPath -Force
    Write-Host "`nCopied verified artifact to: $OutPath" -ForegroundColor Green

    # Verify copied file as well
    & python $verifyScript $OutPath --mode $Mode
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Verification of destination artifact failed!"
        exit 1
    }
}

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host "  BUILD AND VERIFICATION COMPLETED SUCCESSFULLY" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan
