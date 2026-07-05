# Export edu-rpg Android APK (requires Godot export templates + Android SDK 36).
param([switch]$SkipPrereqCheck)

. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

if (-not $SkipPrereqCheck) {
    & "$PSScriptRoot\check_android_prereqs.ps1" -Quiet
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Run once: npm run setup-android"
        exit 1
    }
}

if (-not (Test-Path $script:GodotExe)) {
    Write-Error "Godot not found at $($script:GodotExe). Set EDU_RPG_GODOT."
    exit 1
}

& "$PSScriptRoot\generate_android_icons.ps1"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$outDir = $script:EduRpgDistAndroid
$apk = Join-Path $outDir "edu-rpg.apk"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$env:JAVA_HOME = Resolve-JavaHome
$env:ANDROID_SDK_ROOT = $script:AndroidSdkRoot

# Headless release export needs release keystore; use debug keystore for local dev APK.
$ks = $script:DebugKeystore
$env:GODOT_ANDROID_KEYSTORE_DEBUG_PATH = $ks
$env:GODOT_ANDROID_KEYSTORE_DEBUG_USER = "androiddebugkey"
$env:GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD = "android"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $ks
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "androiddebugkey"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "android"

Write-Host "Exporting Android APK..."
& $script:GodotExe --headless --path $script:EduRpgRoot --export-release "Android" $apk 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "Android export failed. Common fixes:"
    Write-Host "  - npm run setup-android (JDK 17 + SDK 36 + build-tools 36.0.0)"
    Write-Host "  - project.godot: textures/vram_compression/import_etc2_astc=true"
    Write-Host "  - project.godot: config/name must be ASCII identifier (no spaces/em dash)"
    exit $LASTEXITCODE
}

# Mirror for legacy scripts / CI artifact path
New-Item -ItemType Directory -Path $script:EduRpgAndroidBuild -Force | Out-Null
Copy-Item $apk (Join-Path $script:EduRpgAndroidBuild "edu-rpg.apk") -Force

$sizeMb = [math]::Round((Get-Item $apk).Length / 1MB, 2)
Write-Host "OK: $apk ($sizeMb MB)"