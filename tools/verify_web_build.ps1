# HTTP smoke check for local Web export (no browser required).
param(
    [int]$Port = 8765,
    [string]$ProjectRoot = (Split-Path $PSScriptRoot -Parent)
)

$webRoot = Join-Path $ProjectRoot "build\web"
$required = @("index.html", "index.js", "index.wasm", "index.pck")
foreach ($f in $required) {
    $p = Join-Path $webRoot $f
    if (-not (Test-Path $p)) {
        Write-Error "Missing $p — export Web first."
        exit 1
    }
}

$job = Start-Job -ScriptBlock {
    param($root, $port)
    Set-Location $root
    python -m http.server $port 2>$null
} -ArgumentList $webRoot, $Port

Start-Sleep -Seconds 2
try {
    $base = "http://127.0.0.1:$Port"
    $failed = 0
    foreach ($path in @("/", "/index.html", "/index.js", "/index.wasm", "/index.pck")) {
        try {
            $r = Invoke-WebRequest -Uri ($base + $path) -UseBasicParsing -TimeoutSec 15
            if ($r.StatusCode -ne 200) {
                Write-Host "FAIL: $path status $($r.StatusCode)"
                $failed++
            } else {
                $kb = [math]::Round($r.RawContentLength / 1KB, 1)
                Write-Host "OK: $path ($kb KB)"
            }
        } catch {
            Write-Host "FAIL: $path — $_"
            $failed++
        }
    }
    if ($failed) { exit 1 }
    Write-Host "Web build HTTP smoke passed. Open $base in a browser to play."
} finally {
    Stop-Job $job -ErrorAction SilentlyContinue
    Remove-Job $job -Force -ErrorAction SilentlyContinue
}