# Generate Android launcher icons from project icon.svg (or web export fallback).
. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

Add-Type -AssemblyName System.Drawing

function Resize-Png {
    param(
        [string]$Source,
        [string]$Dest,
        [int]$Size
    )
    $src = [System.Drawing.Image]::FromFile($Source)
    try {
        $bmp = New-Object System.Drawing.Bitmap $Size, $Size
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        try {
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
            $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $g.DrawImage($src, 0, 0, $Size, $Size)
        } finally {
            $g.Dispose()
        }
        $dir = Split-Path $Dest -Parent
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        $bmp.Save($Dest, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $src.Dispose()
    }
}

function New-SolidPng {
    param(
        [string]$Dest,
        [int]$Size,
        [string]$HexColor
    )
    $bmp = New-Object System.Drawing.Bitmap $Size, $Size
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $color = [System.Drawing.ColorTranslator]::FromHtml($HexColor)
        $brush = New-Object System.Drawing.SolidBrush $color
        try {
            $g.FillRectangle($brush, 0, 0, $Size, $Size)
        } finally {
            $brush.Dispose()
        }
        $dir = Split-Path $Dest -Parent
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
        $bmp.Save($Dest, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $g.Dispose()
        $bmp.Dispose()
    }
}

$outDir = Join-Path $script:EduRpgRoot "assets\export\android_icons"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$iconSvg = Join-Path $script:EduRpgRoot "icon.svg"
$webIcon = Join-Path $script:EduRpgWebBuild "index.icon.png"
$sourcePng = Join-Path $outDir "_source.png"

# Prefer Godot web export icon; otherwise rasterize via Godot if web build missing.
if (Test-Path $webIcon) {
    Copy-Item $webIcon $sourcePng -Force
} elseif (Test-Path $iconSvg) {
    if (-not (Test-Path $script:GodotExe)) {
        Write-Error "No web icon and Godot missing. Run: npm run export-web"
        exit 1
    }
    Write-Host "Web icon missing; run export-web first for best quality."
    Write-Error "Source PNG required. Run: npm run export-web"
    exit 1
} else {
    Write-Error "icon.svg not found."
    exit 1
}

$icon192 = Join-Path $outDir "icon_192x192.png"
$icon432 = Join-Path $outDir "adaptive_foreground_432x432.png"
$bg432 = Join-Path $outDir "adaptive_background_432x432.png"

Resize-Png -Source $sourcePng -Dest $icon192 -Size 192
Resize-Png -Source $sourcePng -Dest $icon432 -Size 432
New-SolidPng -Dest $bg432 -Size 432 -HexColor "#7ec8e3"

Remove-Item $sourcePng -Force -ErrorAction SilentlyContinue

Write-Host "OK: $icon192"
Write-Host "OK: $icon432"
Write-Host "OK: $bg432"