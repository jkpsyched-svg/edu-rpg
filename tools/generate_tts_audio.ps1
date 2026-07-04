# Generate bilingual TTS audio for lesson gate explanations.
# Uses Windows SAPI (built-in). Output: audio/tts/{ko-KR,en-US}/{gate_id}.ogg
# Requires ffmpeg in PATH for OGG conversion; falls back to WAV.

param(
    [string]$ProjectRoot = (Split-Path $PSScriptRoot -Parent)
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Speech

function Get-GateRows {
    param([string]$CsvPath)
    $rows = Import-Csv -Path $CsvPath
    foreach ($row in $rows) {
        if ($row.id) { $row }
    }
}

function Speak-ToFile {
    param([string]$Text, [string]$OutWav, [string]$Culture = "en-US")
    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    $synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
    try {
        $synth.SelectVoiceByHints([System.Speech.Synthesis.VoiceGender]::Neutral, [System.Speech.Synthesis.VoiceAge]::Child, 0, [System.Globalization.CultureInfo]::GetCultureInfo($Culture))
    } catch {
        # fallback default voice
    }
    $dir = Split-Path $OutWav -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $synth.SetOutputToWaveFile($OutWav)
    $synth.Speak($Text)
    $synth.Dispose()
}

function Convert-WavToOgg {
    param([string]$Wav, [string]$Ogg)
    if (Get-Command ffmpeg -ErrorAction SilentlyContinue) {
        & ffmpeg -y -i $Wav -c:a libvorbis $Ogg 2>$null
        Remove-Item $Wav -Force -ErrorAction SilentlyContinue
    } else {
        Move-Item -Force $Wav ($Ogg -replace '\.ogg$', '.wav')
    }
}

$csvDirs = @(
    (Join-Path $ProjectRoot "content\curriculum\foundations")
    (Join-Path $ProjectRoot "content\curriculum\explorers")
    (Join-Path $ProjectRoot "content\curriculum\adventurers")
)
$gates = @()
foreach ($dir in $csvDirs) {
    if (-not (Test-Path $dir)) { continue }
    Get-ChildItem $dir -Filter "*.csv" | ForEach-Object {
        $gates += Get-GateRows $_.FullName
    }
}

$count = 0
foreach ($g in $gates) {
    $id = $g.id
    $koText = if ($g.explanation_ko) { $g.explanation_ko } else { $g.hint_ko }
    $enText = if ($g.explanation_en) { $g.explanation_en } else { $g.hint_en }
    $koWav = Join-Path $ProjectRoot "audio\tts\ko-KR\$id.wav"
    $enWav = Join-Path $ProjectRoot "audio\tts\en-US\$id.wav"
    $koOgg = Join-Path $ProjectRoot "audio\tts\ko-KR\$id.ogg"
    $enOgg = Join-Path $ProjectRoot "audio\tts\en-US\$id.ogg"
    Speak-ToFile $koText $koWav "ko-KR"
    Speak-ToFile $enText $enWav "en-US"
    Convert-WavToOgg $koWav $koOgg
    Convert-WavToOgg $enWav $enOgg
    $count++
}
Write-Host "Generated TTS for $count gates"