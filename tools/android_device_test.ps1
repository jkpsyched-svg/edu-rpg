# Install APK to connected Android device via adb and launch the app.
param(
    [string]$ProjectRoot = (Split-Path $PSScriptRoot -Parent),
    [string]$Package = "com.jkrlz.edurpg"
)

$apk = Join-Path $ProjectRoot "build\android\edu-rpg.apk"
if (-not (Test-Path $apk)) {
    Write-Error "APK not found. Run: npm run export-android"
    exit 1
}

$adb = Get-Command adb -ErrorAction SilentlyContinue
if (-not $adb) {
    Write-Error "adb not in PATH. Install Android platform-tools."
    exit 1
}

$devices = & adb devices | Select-String "device$"
if (-not $devices) {
    Write-Error "No Android device/emulator connected. Enable USB debugging or start an emulator."
    exit 1
}

Write-Host "Installing $apk ..."
& adb install -r $apk
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Launching $Package ..."
& adb shell monkey -p $Package -c android.intent.category.LAUNCHER 1 | Out-Null
Write-Host "OK: App launched. Manual checks:"
Write-Host "  - Title screen loads, age band picker works"
Write-Host "  - Sunlit Harbor: move + gate E interact + TTS on explanation"
Write-Host "  - KO/EN locale toggle plays correct voice"