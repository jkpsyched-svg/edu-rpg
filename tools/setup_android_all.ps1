# One-shot Android toolchain setup for edu-rpg (Java + SDK + keystore + Godot settings).
param([switch]$SkipJava)

$ErrorActionPreference = "Stop"
$steps = @(
    @{ Name = "Godot export templates"; Script = "setup_godot_templates.ps1" },
    @{ Name = "Java JDK 17"; Script = "setup_java.ps1"; Skip = $SkipJava },
    @{ Name = "Android SDK"; Script = "setup_android_sdk.ps1" },
    @{ Name = "Debug keystore"; Script = "generate_debug_keystore.ps1" },
    @{ Name = "Godot Android paths"; Script = "configure_godot_android.ps1" },

    @{ Name = "Android launcher icons"; Script = "generate_android_icons.ps1" },
    @{ Name = "Prerequisite check"; Script = "check_android_prereqs.ps1" }
)

$stepNum = 0
foreach ($step in $steps) {
    $stepNum++
    if ($step.Skip) {
        Write-Host "[$stepNum/$($steps.Count)] SKIP $($step.Name)"
        continue
    }
    Write-Host ""
    Write-Host "[$stepNum/$($steps.Count)] $($step.Name)"
    Write-Host ("-" * 40)
    & "$PSScriptRoot\$($step.Script)"
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Step failed: $($step.Name)"
        exit $LASTEXITCODE
    }
}

Write-Host ""
Write-Host "Android setup complete. Next:"
Write-Host "  npm run export-android"
Write-Host "  npm run test-android   # with USB device / emulator"