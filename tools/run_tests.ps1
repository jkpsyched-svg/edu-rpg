# run_tests.ps1 - one-command headless test gate for edu-rpg
# OPORD-044 (EduRPG Adversarial QA Harness v1) Task 2
#
# Runs: (1) the pre-existing Smoke test, (2) the full GUT adversarial suite.
# Exit code: 0 = smoke passed (hard gate). Adversarial suite results are
# printed separately - failures there are expected/logged findings tracked
# in tests\failures\failure_ledger.json, not an auto-fail build gate.
#
# Usage (from repo root or anywhere - path is self-locating):
#   pwsh C:\AI_WORK\edu-rpg\tools\run_tests.ps1
#   pwsh C:\AI_WORK\edu-rpg\tools\run_tests.ps1 -SkipAdversarial   # smoke-only fast gate

param(
    [switch]$SkipAdversarial
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$Godot = "C:\AI_WORK\_ARCHIVE_2026-07\KidOS\skillpilot-kids-playlab\godot\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe"

if (-not (Test-Path $Godot)) {
    Write-Error "Godot console binary not found at: $Godot (update `$Godot in this script if the binary has moved - see HANDOFF.md)"
    exit 2
}

Write-Host "=== edu-rpg test gate ===" -ForegroundColor Cyan
Write-Host "Repo root: $RepoRoot"
Write-Host "Godot: $Godot"
Write-Host ""

$overallExit = 0

# --- 1. Smoke test (pre-existing - never modified by this gate) ---
Write-Host "--- Smoke test ---" -ForegroundColor Yellow
& $Godot --headless --path $RepoRoot res://tests/Smoke.tscn
$smokeExit = $LASTEXITCODE
if ($smokeExit -ne 0) {
    Write-Host "SMOKE FAILED (exit $smokeExit)" -ForegroundColor Red
    $overallExit = 1
} else {
    Write-Host "SMOKE PASSED" -ForegroundColor Green
}
Write-Host ""

if ($SkipAdversarial) {
    exit $overallExit
}

# --- 2. Adversarial suite (GUT headless) ---
Write-Host "--- Adversarial suite (GUT) ---" -ForegroundColor Yellow
Push-Location $RepoRoot
& $Godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/adversarial -ginclude_subdirs -gexit
$gutExit = $LASTEXITCODE
Pop-Location

if ($gutExit -ne 0) {
    Write-Host "ADVERSARIAL SUITE reported failures (exit $gutExit) - check if these are already known findings." -ForegroundColor Yellow
    Write-Host "See tests\failures\failure_ledger.json for the current known-findings list." -ForegroundColor Yellow
    Write-Host "A NEW failure not already in the ledger should be triaged before merging." -ForegroundColor Yellow
} else {
    Write-Host "ADVERSARIAL SUITE: all tests passed" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== Gate summary ===" -ForegroundColor Cyan
Write-Host "Smoke exit code:       $smokeExit"
Write-Host "Adversarial exit code: $gutExit"

# Smoke failing is always a hard gate failure. Adversarial suite failures are
# surfaced but do not by themselves flip $overallExit - known findings are
# tracked in the ledger per the OPORD-044 fix-gate rule (P1 = immediate patch,
# everything else = ledger + JK6 gate, not an auto-fail build gate).
exit $overallExit
