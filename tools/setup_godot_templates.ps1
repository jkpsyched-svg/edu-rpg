# Install Godot 4.6.3 export templates if missing.
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$marker = Join-Path $script:GodotExportTemplates "android_release.apk"
if (Test-Path $marker) {
    Write-Host "OK: export templates already at $($script:GodotExportTemplates)"
    exit 0
}

$version = "4.6.3-stable"
$url = "https://github.com/godotengine/godot/releases/download/$version/Godot_v${version}_export_templates.tpz"
$dest = Join-Path $script:GodotExportTemplates
New-Item -ItemType Directory -Path $dest -Force | Out-Null

Write-Host "Downloading Godot export templates $version ..."
$zip = Join-Path $env:TEMP "godot_export_templates.tpz"
Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
$unpack = Join-Path $env:TEMP "godot_templates_unpack"
if (Test-Path $unpack) { Remove-Item $unpack -Recurse -Force }
Expand-Archive -Path $zip -DestinationPath $unpack -Force
Copy-Item "$unpack\templates\*" $dest -Recurse -Force
Remove-Item $zip -Force -ErrorAction SilentlyContinue
Write-Host "OK: templates installed to $dest"