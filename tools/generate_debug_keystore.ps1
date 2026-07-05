# Create Android debug keystore for Godot export.
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

New-Item -ItemType Directory -Path $script:EduRpgAndroidBuild -Force | Out-Null

if (Test-Path $script:DebugKeystore) {
    Write-Host "OK: debug keystore already exists at $($script:DebugKeystore)"
    exit 0
}

$keytool = Resolve-Keytool
if (-not $keytool) {
    Write-Error "keytool not found. Run setup-java first."
    exit 1
}

Write-Host "Generating debug keystore..."
& $keytool -genkeypair -v `
    -keystore $script:DebugKeystore `
    -alias androiddebugkey `
    -keyalg RSA -keysize 2048 -validity 10000 `
    -storepass android -keypass android `
    -dname "CN=Android Debug,O=JKRLZ,C=US"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "OK: $($script:DebugKeystore)"