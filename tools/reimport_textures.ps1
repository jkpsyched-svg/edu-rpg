# Reimport textures after enabling ETC2/ASTC (project.godot import_etc2_astc=true).
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

if (-not (Test-Path $script:GodotExe)) {
    Write-Error "Godot not found at $($script:GodotExe)"
    exit 1
}

Write-Host "Reimporting all textures (ETC2/ASTC)..."
& $script:GodotExe --headless --path $script:EduRpgRoot --import 2>&1
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host "OK: texture reimport complete."