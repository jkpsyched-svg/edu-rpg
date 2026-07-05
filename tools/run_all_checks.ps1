# Full edu-rpg validation pipeline (content + TTS + smoke + web HTTP).
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$steps = @(
    @{ Name = "validate-content"; Command = { Set-Location $script:EduRpgRoot; npm run validate-content } },
    @{ Name = "validate-tts"; Command = { Set-Location $script:EduRpgRoot; npm run validate-tts } },
    @{ Name = "smoke"; Command = {
        & $script:GodotExe --headless --path $script:EduRpgRoot --scene res://tests/Smoke.tscn 2>&1 | Out-Host
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }},
    @{ Name = "verify-web"; Command = { Set-Location $script:EduRpgRoot; npm run verify-web } }
)

$i = 0
foreach ($step in $steps) {
    $i++
    Write-Host ""
    Write-Host "[$i/$($steps.Count)] $($step.Name)"
    Write-Host ("-" * 40)
    & $step.Command
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed: $($step.Name)"
        exit $LASTEXITCODE
    }
}

Write-Host ""
Write-Host "All checks passed."