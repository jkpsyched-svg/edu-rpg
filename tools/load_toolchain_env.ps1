# Load optional config/toolchain.env overrides (KEY=VALUE lines).
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$envFile = Join-Path $script:EduRpgRoot "config\toolchain.env"
if (-not (Test-Path $envFile)) { return }

Get-Content $envFile | ForEach-Object {
    $line = $_.Trim()
    if (-not $line -or $line.StartsWith("#")) { return }
    $eq = $line.IndexOf("=")
    if ($eq -lt 1) { return }
    $key = $line.Substring(0, $eq).Trim()
    $val = $line.Substring($eq + 1).Trim()
    if ($val.StartsWith('"') -and $val.EndsWith('"')) { $val = $val.Substring(1, $val.Length - 2) }
    Set-Item -Path "Env:$key" -Value $val
}