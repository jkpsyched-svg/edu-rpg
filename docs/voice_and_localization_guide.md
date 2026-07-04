# Voice and Localization Guide

## UI Localization

- Author UI strings in `localization/translations.csv` (keys + en + ko columns)
- Import in Godot as Translation CSV resources when ready
- Runtime gate/dialog text lives in `LessonGate` Resources and harbor CSV packs

## Locale Switching

- `LocaleManager.set_locale("ko"|"en")` — HUD toggle in harbor
- Gate UI shows primary locale large, secondary locale as subtitle

## Voice (Ship)

Pre-generate OGG per gate:

```
audio/tts/en-US/{gate_id}.ogg
audio/tts/ko-KR/{gate_id}.ogg
```

Set paths on `LessonGate.voice_en` / `voice_ko` in CSV.

## Voice (Prototype)

`AudioManager` falls back to `DisplayServer.tts_speak()` when audio file missing.

## Pseudolocalization

Before release, run extended strings through pseudolocale to catch truncation in gate panel (640px min width).