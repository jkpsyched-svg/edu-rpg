# Shared paths for edu-rpg tooling (dot-source from other scripts).
$script:EduRpgRoot = if ($env:EDU_RPG_ROOT) { $env:EDU_RPG_ROOT } else { Split-Path (Split-Path $PSScriptRoot -Parent) -Parent }
$script:EduRpgTools = Join-Path $script:EduRpgRoot "tools"
$script:EduRpgBuild = Join-Path $script:EduRpgRoot "build"
$script:EduRpgAndroidBuild = Join-Path $script:EduRpgBuild "android"
$script:EduRpgDistAndroid = Join-Path $script:EduRpgRoot "dist\android"
$script:EduRpgWebBuild = Join-Path $script:EduRpgBuild "web"

$script:GodotVersion = "4.6.3.stable"
$script:GodotExe = if ($env:EDU_RPG_GODOT) {
    $env:EDU_RPG_GODOT
} else {
    "C:\AI_WORK\KidOS\skillpilot-kids-playlab\godot\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe"
}

$script:AndroidSdkRoot = if ($env:ANDROID_SDK_ROOT) {
    $env:ANDROID_SDK_ROOT
} elseif ($env:ANDROID_HOME) {
    $env:ANDROID_HOME
} else {
    Join-Path $env:LOCALAPPDATA "Android\Sdk"
}

$script:JavaHome = $env:JAVA_HOME
$script:DebugKeystore = Join-Path $script:EduRpgRoot ".toolchain\debug.keystore"
$script:GodotEditorSettings = Join-Path $env:APPDATA "Godot\editor_settings-4.6.tres"
$script:GodotExportTemplates = Join-Path $env:APPDATA "Godot\export_templates\$($script:GodotVersion)"

function Resolve-JavaHome {
    if ($script:JavaHome -and (Test-Path $script:JavaHome)) { return $script:JavaHome }
    $portable = Join-Path $script:EduRpgRoot ".toolchain\jdk-17"
    if (Test-Path (Join-Path $portable "bin\java.exe")) { return $portable }
    $candidates = @(
        "C:\Program Files\Eclipse Adoptium\jdk-17*",
        "C:\Program Files\Microsoft\jdk-17*",
        "C:\Program Files\Java\jdk-17*",
        "C:\Program Files\ojdkbuild\*\"
    )
    foreach ($pattern in $candidates) {
        $hit = Get-ChildItem $pattern -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Resolve-Keytool {
    $java = Resolve-JavaHome
    if (-not $java) { return $null }
    $keytool = Join-Path $java "bin\keytool.exe"
    if (Test-Path $keytool) { return $keytool }
    return $null
}

function Resolve-Adb {
    $adb = Join-Path $script:AndroidSdkRoot "platform-tools\adb.exe"
    if (Test-Path $adb) { return $adb }
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Resolve-SdkManager {
    $latest = Join-Path $script:AndroidSdkRoot "cmdline-tools\latest\bin\sdkmanager.bat"
    if (Test-Path $latest) { return $latest }
    $fallback = Get-ChildItem (Join-Path $script:AndroidSdkRoot "cmdline-tools") -Recurse -Filter "sdkmanager.bat" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($fallback) { return $fallback.FullName }
    return $null
}

$envFile = Join-Path $script:EduRpgRoot "config\toolchain.env"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        $line = $_.Trim()
        if (-not $line -or $line.StartsWith("#")) { return }
        $eq = $line.IndexOf("=")
        if ($eq -lt 1) { return }
        $key = $line.Substring(0, $eq).Trim()
        $val = $line.Substring($eq + 1).Trim()
        if ($val.StartsWith('"') -and $val.EndsWith('"')) { $val = $val.Substring(1, $val.Length - 2) }
        Set-Item -Path "Env:$key" -Value $val -ErrorAction SilentlyContinue
    }
    if ($env:EDU_RPG_ROOT) { $script:EduRpgRoot = $env:EDU_RPG_ROOT }
    if ($env:EDU_RPG_GODOT) { $script:GodotExe = $env:EDU_RPG_GODOT }
    if ($env:ANDROID_SDK_ROOT) { $script:AndroidSdkRoot = $env:ANDROID_SDK_ROOT }
    if ($env:JAVA_HOME) { $script:JavaHome = $env:JAVA_HOME }
}