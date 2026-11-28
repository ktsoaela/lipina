# scripts/build_apk.ps1
# Build the Flutter Android release APK and copy it to release/android/.
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_apk.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_apk.ps1 -ApiUrl "https://music.example.com"

param(
    [string]$ApiUrl = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path "$PSScriptRoot\.."
$MobileDir = Join-Path $RepoRoot "mobile"

$Flutter = Get-Command flutter -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source
if (-not $Flutter) {
    $Candidate = Join-Path $env:USERPROFILE "flutter\bin\flutter.bat"
    if (Test-Path $Candidate) {
        $Flutter = $Candidate
    } else {
        Write-Error "Flutter not found on PATH or at $Candidate. Install Flutter or add it to PATH."
    }
}

Write-Host "Using Flutter: $Flutter"
Push-Location $MobileDir
try {
    & $Flutter pub get
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $BuildArgs = @("build", "apk", "--release")
    if ($ApiUrl) {
        $BuildArgs += "--dart-define=LIPINA_API=$ApiUrl"
    }

    & $Flutter @BuildArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    Pop-Location
}

$BuiltApk = Join-Path $MobileDir "build\app\outputs\flutter-apk\app-release.apk"
if (-not (Test-Path $BuiltApk)) {
    Write-Error "Expected APK not found at $BuiltApk"
}

$Pubspec = Get-Content (Join-Path $MobileDir "pubspec.yaml") -Raw
if ($Pubspec -match '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)') {
    $Version = $Matches[1]
} else {
    $Version = "1.0.0"
}

$OutDir = Join-Path $RepoRoot "release\android"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutApk = Join-Path $OutDir "Lipina-$Version.apk"
Copy-Item -Force $BuiltApk $OutApk

$SizeMb = [math]::Round((Get-Item $OutApk).Length / 1MB, 2)
Write-Host ""
Write-Host "Done. Android APK: $OutApk ($SizeMb MB)"
