# Export edu-rpg Web build.
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

if (-not (Test-Path $script:GodotExe)) {
    Write-Error "Godot not found at $($script:GodotExe)"
    exit 1
}

New-Item -ItemType Directory -Path $script:EduRpgWebBuild -Force | Out-Null
$out = Join-Path $script:EduRpgWebBuild "index.html"

Write-Host "Exporting Web build..."
& $script:GodotExe --headless --path $script:EduRpgRoot --export-release "Web" $out 2>&1
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$pck = Join-Path $script:EduRpgWebBuild "index.pck"
if (Test-Path $pck) {
    $mb = [math]::Round((Get-Item $pck).Length / 1MB, 2)
    Write-Host "OK: Web export — index.pck ${mb} MB"
}