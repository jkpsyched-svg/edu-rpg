# Edu RPG — Sunlit Harbor

Bilingual (English/Korean) 3D educational adventure for children ages 5–11. Built with **Godot 4 + GDScript**.

Learning unlocks the world — bridges open, markets teach change, library owls teach vocabulary — with supportive hint → scaffold → explanation feedback.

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
npm run validate-content
```

## Project Structure

- `content/curriculum/` — CSV lesson packs (author here first)
- `scripts/autoload/` — GameState, Save, Locale, Curriculum, Quest, Audio
- `scripts/gates/gate_controller.gd` — 3-layer feedback FSM
- `scenes/regions/SunlitHarbor.tscn` — MVP vertical slice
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