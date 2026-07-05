# Install Godot Android Gradle build template into android/build/ (Project -> Install Android Build Template).
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$zip = Join-Path $script:GodotExportTemplates "android_source.zip"
if (-not (Test-Path $zip)) {
    Write-Error "Missing $zip. Run: npm run setup-godot-templates"
    exit 1
}

$dest = Join-Path $script:EduRpgRoot "android\build"
$marker = Join-Path $dest "build.gradle"

if (Test-Path $marker) {
    Write-Host "OK: Android build template already installed at $dest"
    exit 0
}

New-Item -ItemType Directory -Path $dest -Force | Out-Null
$temp = Join-Path $env:TEMP "godot-android-template-$([guid]::NewGuid().ToString('N').Substring(0,8))"
New-Item -ItemType Directory -Path $temp -Force | Out-Null

try {
    Expand-Archive -Path $zip -DestinationPath $temp -Force
    Copy-Item (Join-Path $temp "*") $dest -Recurse -Force
} finally {
    Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
}

if (-not (Test-Path $marker)) {
    Write-Error "Template install failed: $marker missing"
    exit 1
}

Write-Host "OK: installed Android build template -> $dest"