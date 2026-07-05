# Merge Godot 4.6 editor settings for Android export paths (preserves existing settings).
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$java = Resolve-JavaHome
if (-not $java) { Write-Error "JAVA_HOME not found"; exit 1 }
if (-not (Test-Path $script:AndroidSdkRoot)) { Write-Error "Android SDK not found"; exit 1 }

New-Item -ItemType Directory -Path (Split-Path $script:GodotEditorSettings -Parent) -Force | Out-Null
if (-not (Test-Path $script:DebugKeystore)) {
    & "$PSScriptRoot\generate_debug_keystore.ps1"
}

function Escape-GodotPath([string]$Path) {
    return $Path.Replace("\", "/")
}

$javaPath = Escape-GodotPath $java
$sdkPath = Escape-GodotPath $script:AndroidSdkRoot
$keystorePath = Escape-GodotPath $script:DebugKeystore

$lines = @(
    "export/android/android_sdk_path = `"$sdkPath`"",
    "export/android/java_sdk_path = `"$javaPath`"",
    "export/android/debug_keystore = `"$keystorePath`"",
    "export/android/debug_keystore_user = `"androiddebugkey`"",
    "export/android/debug_keystore_pass = `"android`"",
    "export/android/release_keystore = `"$keystorePath`"",
    "export/android/release_keystore_user = `"androiddebugkey`"",
    "export/android/release_keystore_pass = `"android`""
)

if (-not (Test-Path $script:GodotEditorSettings)) {
    @"
[gd_resource type="EditorSettings" format=3]

[resource]
$($lines -join "`n")
"@ | Set-Content -Path $script:GodotEditorSettings -Encoding UTF8
} else {
    $content = Get-Content $script:GodotEditorSettings -Raw
    foreach ($line in $lines) {
        $key = ($line -split " = ", 2)[0]
        if ($content -match "(?m)^$([regex]::Escape($key)) =") {
            $content = $content -replace "(?m)^$([regex]::Escape($key)) =.*$", $line
        } else {
            $content = $content -replace "(\[resource\]\r?\n)", "`$1$line`n"
        }
    }
    Set-Content -Path $script:GodotEditorSettings -Value $content.TrimEnd() -Encoding UTF8 -NoNewline
    Add-Content -Path $script:GodotEditorSettings -Value "`n" -Encoding UTF8
}

Write-Host "OK: merged Android paths in $($script:GodotEditorSettings)"
Write-Host "  android_sdk_path = $sdkPath"
Write-Host "  java_sdk_path    = $javaPath"
Write-Host "  debug_keystore   = $keystorePath"