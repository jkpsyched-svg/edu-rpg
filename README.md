# Edu RPG — Sunlit Harbor

Bilingual (English/Korean) 3D educational adventure for children ages 5–11. Built with **Godot 4 + GDScript**.

Learning unlocks the world — bridges open, gardens bloom, fog clears — with supportive hint → scaffold → explanation feedback.

**Regions:** Sunlit Harbor · Sky Garden · Memory Museum · 37 bilingual lesson gates (Foundations / Explorers / Adventurers) · KO/EN TTS (all bands) · companion helper abilities · slim Web export (~3 MB pck)

## Quick Start (Local)

1. Install [Godot 4.6+](https://godotengine.org/download)
2. Open `project.godot` in the Godot editor
3. Press F5 to run (Title → pick age band → Sunlit Harbor)
4. **Move:** WASD / arrow keys · **Interact with gates:** E (when near)

Or use the bundled KidOS Godot binary:

```powershell
& "C:\AI_WORK\KidOS\skillpilot-kids-playlab\godot\Godot_v4.6.3-stable_win64.exe" --path "C:\AI_WORK\edu-rpg"
```

## Headless Smoke Test

```powershell
godot --headless --path C:\AI_WORK\edu-rpg --scene res://tests/Smoke.tscn
```

## Content Validation

```powershell
cd C:\AI_WORK\edu-rpg
npm run stamp-voice      # fill voice_ko / voice_en paths in CSV packs
npm run validate-content
npm run validate-tts     # 37 gates × KO/EN file existence check
npm run generate-tts     # 37 gates × KO/EN (Windows SAPI + ffmpeg)
```

## Phase 6 — Web verify · Android · device test

```powershell
# HTTP smoke (index.html / wasm / pck reachable)
npm run verify-web

# Play in browser (manual)
npm run serve-web        # http://127.0.0.1:8765/

# Android APK (needs Godot export templates + Android SDK in Editor)
npm run export-android

# Install to USB device / emulator (needs adb)
npm run test-android
```

CI: [export-web.yml](.github/workflows/export-web.yml) · [export-android.yml](.github/workflows/export-android.yml)

Local Android SDK setup: [docs/android_local_setup.md](docs/android_local_setup.md)

## KayKit Assets

Dev: junction setup (see [assets/kaykit/README.md](assets/kaykit/README.md)). **Export:** only `assets/kaykit/shipped/` (7 GLBs) — junction packs excluded from Web/Android builds.

## Accessibility (Phase 5)

Gate choice and Continue buttons use **48px** minimum touch height (`game_ui.gd`).

## Project Structure

- `content/curriculum/` — CSV lesson packs (author here first)
- `scripts/autoload/` — GameState, Save, Locale, Curriculum, Quest, Audio, CompanionManager
- `scripts/gates/gate_controller.gd` — 3-layer feedback FSM
- `scenes/regions/` — SunlitHarbor, SkyGarden, MemoryMuseum
- `docs/` — vision, curriculum, art bible, quest rules
- `prompts/` — AI workflow templates

## Hybrid Cloud Workflow

- **Codespaces:** CSV authoring, validation, CI
- **Native Godot:** scene and 3D level editing (Web Editor not used for production)

## Ship Targets

Web first (`export_presets.cfg`), Android second.

### Web export (local)

Install Godot **export templates** for 4.6.3 (Editor → Manage Export Templates), then:

```powershell
godot --headless --path C:\AI_WORK\edu-rpg --export-release "Web" C:\AI_WORK\edu-rpg\build\web\index.html
```

CI (`export-web.yml`) installs Godot on Ubuntu and exports automatically on push to `main`.