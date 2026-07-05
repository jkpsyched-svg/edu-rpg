# Install APK to connected Android device via adb and launch the app.
param([string]$Package = "com.jkrlz.edurpg")

. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$apk = Join-Path $script:EduRpgDistAndroid "edu-rpg.apk"
if (-not (Test-Path $apk)) {
    $apk = Join-Path $script:EduRpgAndroidBuild "edu-rpg.apk"
}
if (-not (Test-Path $apk)) {
    Write-Error "APK not found. Run: npm run export-android"
    exit 1
}

$adbPath = Resolve-Adb
if (-not $adbPath) {
    Write-Error "adb not found. Run: npm run setup-android"
    exit 1
}

$devices = & $adbPath devices | Select-String "device$"
if (-not $devices) {
    Write-Error "No Android device/emulator connected. Enable USB debugging or start an emulator."
    exit 1
}

Write-Host "Installing $apk ..."
& $adbPath install -r $apk
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Launching $Package ..."
& $adbPath shell monkey -p $Package -c android.intent.category.LAUNCHER 1 | Out-Null
Write-Host "OK: App launched. Manual checks:"
Write-Host "  - Title screen loads, age band picker works"
Write-Host "  - Sunlit Harbor: move + gate E interact + TTS on explanation"
Write-Host "  - KO/EN locale toggle plays correct voice"