# Download Android command-line tools + platform-tools + build-tools + platform API.
param(
    [string]$ApiLevel = "36",
    [string]$BuildTools = "36.0.0"
)

. "$PSScriptRoot\lib\edu_rpg_paths.ps1"

$java = Resolve-JavaHome
if (-not $java) {
    Write-Error "Java required first. Run: npm run setup-java"
    exit 1
}
$env:JAVA_HOME = $java

New-Item -ItemType Directory -Path $script:AndroidSdkRoot -Force | Out-Null
$cmdlineRoot = Join-Path $script:AndroidSdkRoot "cmdline-tools"
$latestDir = Join-Path $cmdlineRoot "latest"

if (-not (Resolve-SdkManager)) {
    Write-Host "Downloading Android command-line tools..."
    $zipUrl = "https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip"
    $zipPath = Join-Path $env:TEMP "android-cmdline-tools.zip"
    Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -UseBasicParsing
    if (Test-Path $cmdlineRoot) { Remove-Item $cmdlineRoot -Recurse -Force }
    New-Item -ItemType Directory -Path $latestDir -Force | Out-Null
    Expand-Archive -Path $zipPath -DestinationPath $env:TEMP\android-cmdline-unpack -Force
    $inner = Get-ChildItem "$env:TEMP\android-cmdline-unpack" -Recurse -Directory | Where-Object { $_.Name -eq "cmdline-tools" } | Select-Object -First 1
    if ($inner) {
        Copy-Item (Join-Path $inner.FullName "*") $latestDir -Recurse -Force
    } else {
        Copy-Item "$env:TEMP\android-cmdline-unpack\*" $latestDir -Recurse -Force
    }
    Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
}

$sdkmanager = Resolve-SdkManager
if (-not $sdkmanager) {
    Write-Error "sdkmanager not found after install."
    exit 1
}

Write-Host "Accepting Android SDK licenses..."
1..40 | ForEach-Object { "y" } | & $sdkmanager --licenses 2>&1 | Out-Null

Write-Host "Installing Android SDK packages (platform-tools, build-tools, platform)..."
$packages = @(
    "platform-tools",
    "build-tools;$BuildTools",
    "platforms;android-$ApiLevel"
)
foreach ($pkg in $packages) {
    Write-Host "  -> $pkg"
    cmd /c "echo y | `"$sdkmanager`" `"$pkg`""
    if ($LASTEXITCODE -ne 0) {
        Write-Error "sdkmanager failed for $pkg"
        exit 1
    }
}

[Environment]::SetEnvironmentVariable("ANDROID_SDK_ROOT", $script:AndroidSdkRoot, "User")
[Environment]::SetEnvironmentVariable("ANDROID_HOME", $script:AndroidSdkRoot, "User")
$env:ANDROID_SDK_ROOT = $script:AndroidSdkRoot
$env:ANDROID_HOME = $script:AndroidSdkRoot

$adbDir = Join-Path $script:AndroidSdkRoot "platform-tools"
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -notlike "*$adbDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$userPath;$adbDir", "User")
}

Write-Host "OK: ANDROID_SDK_ROOT=$($script:AndroidSdkRoot)"