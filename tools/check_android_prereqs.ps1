# Check Android export prerequisites for edu-rpg.
param([switch]$Quiet)

. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$checks = [ordered]@{
    GodotExe           = { Test-Path $script:GodotExe }
    ExportTemplates    = { Test-Path (Join-Path $script:GodotExportTemplates "android_release.apk") }
    JavaHome           = { [bool](Resolve-JavaHome) }
    AndroidSdkRoot     = { Test-Path $script:AndroidSdkRoot }
    PlatformTools      = { Test-Path (Join-Path $script:AndroidSdkRoot "platform-tools\adb.exe") }
    BuildTools         = { [bool](Get-ChildItem (Join-Path $script:AndroidSdkRoot "build-tools") -ErrorAction SilentlyContinue | Select-Object -First 1) }
    AndroidPlatform36  = { Test-Path (Join-Path $script:AndroidSdkRoot "platforms\android-36") }
    BuildTools36       = { Test-Path (Join-Path $script:AndroidSdkRoot "build-tools\36.0.0") }
    SdkManager         = { [bool](Resolve-SdkManager) }
    DebugKeystore      = { Test-Path $script:DebugKeystore }
    GodotEditorSettings = { Test-Path $script:GodotEditorSettings }
    Etc2AstcEnabled     = {
        $pg = Join-Path $script:EduRpgRoot "project.godot"
        if (-not (Test-Path $pg)) { return $false }
        (Get-Content $pg -Raw) -match 'textures/vram_compression/import_etc2_astc=true'
    }
}

$failed = 0
foreach ($name in $checks.Keys) {
    $ok = & $checks[$name]
    if (-not $Quiet) {
        if ($ok) { Write-Host "OK  $name" } else { Write-Host "MISS $name"; $failed++ }
    } elseif (-not $ok) { $failed++ }
}

if ($failed -gt 0) {
    if (-not $Quiet) {
        Write-Host ""
        Write-Host "$failed prerequisite(s) missing. Run: npm run setup-android"
    }
    exit 1
}

if (-not $Quiet) { Write-Host "All Android prerequisites satisfied." }
exit 0