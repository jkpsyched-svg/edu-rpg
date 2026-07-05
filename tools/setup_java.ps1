# Install Java JDK 17 for Godot Android export (portable, no admin).
param([switch]$UseWinget)

. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$existing = Resolve-JavaHome
if ($existing) {
    Write-Host "OK: Java already installed at $existing"
    $env:JAVA_HOME = $existing
    exit 0
}

$toolchain = Join-Path $script:EduRpgRoot ".toolchain"
$jdkDir = Join-Path $toolchain "jdk-17"
New-Item -ItemType Directory -Path $toolchain -Force | Out-Null

if (-not $UseWinget) {
    if (-not (Test-Path (Join-Path $jdkDir "bin\java.exe"))) {
        Write-Host "Downloading portable Microsoft OpenJDK 17 (no admin)..."
        $zipUrl = "https://aka.ms/download-jdk/microsoft-jdk-17.0.15-windows-x64.zip"
        $zipPath = Join-Path $env:TEMP "microsoft-jdk-17-portable.zip"
        Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -UseBasicParsing
        Get-ChildItem $toolchain -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "jdk-17*" } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        $unpack = Join-Path $env:TEMP "edu-rpg-jdk-unpack"
        if (Test-Path $unpack) { Remove-Item $unpack -Recurse -Force }
        Expand-Archive -Path $zipPath -DestinationPath $unpack -Force
        $expanded = Get-ChildItem $unpack -Directory | Where-Object { $_.Name -like "jdk-17*" } | Select-Object -First 1
        if ($expanded) {
            New-Item -ItemType Directory -Path $jdkDir -Force | Out-Null
            Copy-Item "$($expanded.FullName)\*" $jdkDir -Recurse -Force
        }
        Remove-Item $unpack -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path (Join-Path $jdkDir "bin\java.exe")) {
        $env:JAVA_HOME = $jdkDir
        [Environment]::SetEnvironmentVariable("JAVA_HOME", $jdkDir, "User")
        $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
        $javaBin = Join-Path $jdkDir "bin"
        if ($userPath -notlike "*$javaBin*") {
            [Environment]::SetEnvironmentVariable("Path", "$userPath;$javaBin", "User")
        }
        Write-Host "OK: portable JAVA_HOME=$jdkDir"
        exit 0
    }
}

if ($UseWinget) {
    Write-Host "Installing Microsoft OpenJDK 17 via winget (requires admin UAC)..."
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        & winget install --id Microsoft.OpenJDK.17 --accept-package-agreements --accept-source-agreements --disable-interactivity
    }
}

$java = Resolve-JavaHome
if (-not $java) {
    Write-Error "JDK install failed. Approve UAC for winget or re-run without -UseWinget."
    exit 1
}

$env:JAVA_HOME = $java
[Environment]::SetEnvironmentVariable("JAVA_HOME", $java, "User")
Write-Host "OK: JAVA_HOME=$java"