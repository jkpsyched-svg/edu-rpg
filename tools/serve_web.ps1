# Serve edu-rpg Web export locally for smoke testing.
param(
    [int]$Port = 8765,
    [string]$ProjectRoot = (Split-Path $PSScriptRoot -Parent)
)

$webRoot = Join-Path $ProjectRoot "build\web"
if (-not (Test-Path (Join-Path $webRoot "index.html"))) {
    Write-Error "Missing build/web/index.html — run Web export first."
    exit 1
}

foreach ($f in @("index.html", "index.js", "index.wasm", "index.pck")) {
    if (-not (Test-Path (Join-Path $webRoot $f))) {
        Write-Error "Missing build/web/$f"
        exit 1
    }
}

Write-Host "Serving edu-rpg Web build at http://127.0.0.1:$Port/"
Write-Host "Press Ctrl+C to stop."
Set-Location $webRoot
python -m http.server $Port