# Android local export — step-by-step

Automated scripts install each piece in order. Run once, then export.

## One command (recommended)

```powershell
cd C:\AI_WORK\edu-rpg
npm run setup-android
npm run export-android
npm run test-android    # USB device or emulator + adb
```

## Manual steps (same order)

| Step | Script | What it does |
|------|--------|----------------|
| 1 | `npm run setup-godot-templates` | Godot 4.6.3 export templates → `%APPDATA%\Godot\export_templates\` |
| 2 | `npm run setup-java` | Portable JDK 17 → `.toolchain/jdk-17` |
| 3 | `npm run setup-android-sdk` | cmdline-tools + platform-tools + **API 36** + build-tools **36.0.0** |
| 4 | (auto) | `.toolchain/debug.keystore` |
| 5 | (auto) | Merge Android paths + debug/release keystore into `%APPDATA%\Godot\editor_settings-4.6.tres` |
| 6 | `npm run generate-android-icons` | Launcher icons from web export icon |
| 7 | `npm run check-android` | Verify prerequisites (incl. ETC2/ASTC project flag) |
| 8 | `npm run export-android` | `dist/android/edu-rpg.apk` (+ mirror `build/android/`) |
| 9 | `npm run test-android` | `adb install -r` + launch |

## Godot 4.6.3 Android requirements

| Requirement | Where |
|-------------|--------|
| Target SDK **36** | Godot `android_release.apk` template |
| `textures/vram_compression/import_etc2_astc=true` | `project.godot` (required on Windows) |
| `config/name` = ASCII identifier only | `project.godot` (no spaces/em dash) |
| Launcher icons 192 + 432 adaptive | `assets/export/android_icons/` |

## Environment variables (optional overrides)

| Variable | Default |
|----------|---------|
| `JAVA_HOME` | `.toolchain/jdk-17` after setup-java |
| `ANDROID_SDK_ROOT` | `%LOCALAPPDATA%\Android\Sdk` |
| `EDU_RPG_GODOT` | KidOS bundled Godot 4.6.3 console exe |
| `EDU_RPG_ROOT` | Repo root |

## CI fallback

GitHub Actions: `.github/workflows/export-android.yml` → **workflow_dispatch** → artifact `edu-rpg-android`.

## Full validation pipeline

```powershell
npm run check-all   # content + TTS + smoke + web HTTP
npm run export-android
```

## Optional: ETC2/ASTC texture reimport

After enabling `import_etc2_astc` in `project.godot`:

```powershell
npm run reimport-textures
```

## Local APK signing note

`export-android` sets `GODOT_ANDROID_KEYSTORE_RELEASE_*` to the debug keystore for local dev APKs. Use a separate release keystore (Bitwarden) before Play Store upload.