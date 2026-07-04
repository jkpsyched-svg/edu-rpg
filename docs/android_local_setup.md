# Android local export setup

Local `npm run export-android` requires Godot Editor configuration (one-time).

## Prerequisites

1. **Godot 4.6.3** with **Export Templates** (Editor → Manage Export Templates)
2. **Java JDK 17** (`JAVA_HOME` set)
3. **Android SDK** with `platform-tools`, `build-tools`, and at least one platform (API 33+)

Install SDK via [Android Studio](https://developer.android.com/studio) or `android-actions/setup-android` on CI.

## Godot Editor paths

Editor → Editor Settings → Export → Android:

| Setting | Example |
|---------|---------|
| Android SDK Path | `C:\Users\<you>\AppData\Local\Android\Sdk` |
| Java SDK Path | `C:\Program Files\Eclipse Adoptium\jdk-17` |

## Export & device test

```powershell
cd C:\AI_WORK\edu-rpg
npm run export-android    # build/android/edu-rpg.apk
npm run test-android      # needs adb + USB debugging
```

## CI fallback

If local SDK is not configured, trigger GitHub Actions:

`.github/workflows/export-android.yml` → **workflow_dispatch** → download `edu-rpg-android` artifact.