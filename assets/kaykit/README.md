# KayKit Assets

KayKit CC0 assets are linked from KidOS playlab for local development.

## Setup (Windows junction)

```powershell
cmd /c mklink /J "C:\AI_WORK\edu-rpg\assets\kaykit\KayKit-Character-Pack-Adventures-1.0-main" "C:\AI_WORK\KidOS\skillpilot-kids-playlab\godot\assets\kaykit\KayKit-Character-Pack-Adventures-1.0-main"
cmd /c mklink /J "C:\AI_WORK\edu-rpg\assets\kaykit\KayKit-Dungeon-Remastered-1.0-main" "C:\AI_WORK\KidOS\skillpilot-kids-playlab\godot\assets\kaykit\KayKit-Dungeon-Remastered-1.0-main"
```

Player uses `Knight.glb`. Harbor/Sky Garden use dungeon props (barrels, banners).

## Shipped assets (export bundle)

Web/Android exports use only `assets/kaykit/shipped/` (7 GLBs). Junction packs above are dev-only and excluded via `export_presets.cfg` `exclude_filter`.