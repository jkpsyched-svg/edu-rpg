# Export edu-rpg Android APK (requires Godot export templates + Android SDK).
param(
    [string]$ProjectRoot = (Split-Path $PSScriptRoot -Parent),
    [string]$GodotExe = $env:EDU_RPG_GODOT
)

if (-not $GodotExe) {
    $GodotExe = "C:\AI_WORK\KidOS\skillpilot-kids-playlab\godot\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe"
}
if (-not (Test-Path $GodotExe)) {
    Write-Error "Godot not found at $GodotExe. Set EDU_RPG_GODOT or install Godot 4.6+."
    exit 1
}

$outDir = Join-Path $ProjectRoot "build\android"
$apk = Join-Path $outDir "edu-rpg.apk"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

Write-Host "Exporting Android APK..."
& $GodotExe --headless --path $ProjectRoot --export-release "Android" $apk 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "Android export failed. Prerequisites:"
    Write-Host "  1. Godot Editor -> Editor -> Manage Export Templates (4.6.3)"
    Write-Host "  2. Editor -> Editor Settings -> Export -> Android -> set SDK/Java paths"
    Write-Host "  3. Or use GitHub Actions: .github/workflows/export-android.yml"
    exit $LASTEXITCODE
}

$sizeMb = [math]::Round((Get-Item $apk).Length / 1MB, 2)
Write-Host "OK: $apk ($sizeMb MB)"