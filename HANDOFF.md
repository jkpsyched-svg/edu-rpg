# Edu-RPG Handoff — 2026-07-05

> **Paste this file (or the summary below) into the next session to resume cold.**

---

## 0. Tests first (pre-build gate — added 2026-07-12, OPORD-044)

**Run this before every build/commit:**

```powershell
pwsh C:\AI_WORK\edu-rpg\tools\run_tests.ps1
```

- Runs the pre-existing `tests\Smoke.tscn` boot-check suite AND the GUT adversarial suite (`tests\adversarial\*.gd`) in one command, headless.
- **Smoke test failing = hard gate failure** (exit code 1) — do not proceed.
- **Adversarial suite failures are informational, not an auto-fail** — check `tests\failures\failure_ledger.json` for the current known-findings list before treating a failing adversarial test as new. New, unlisted failures should be triaged before merging.
- GUT (v9.6.1, Godot-4.6.x-compatible) lives at `addons\gut\` — free tool, no paid SaaS, no JK6 DCR needed for updates.
- Adversarial test-writing rulebook (attack categories + fixed goal statement "break it, don't optimize it") = `tests\Chaos_Rules.md`. Cite a category number in any new adversarial test's header comment.
- Fix-gate rule: only P1 findings (crash or save-data loss) get an immediate guard-clause patch in game code. Everything else stays in the ledger for a JK6 gate — do not "improve" game logic beyond that during a QA pass.

---

## 1. Project

| Item | Value |
|------|--------|
| **Root** | `C:\AI_WORK\edu-rpg` |
| **Engine** | Godot 4.6.3 |
| **Godot exe** | `C:\AI_WORK\_ARCHIVE_2026-07\KidOS\skillpilot-kids-playlab\godot\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe` (path corrected 2026-07-12 — moved under `_ARCHIVE_2026-07\` by the 2026-07-09 root reorg; verify with `run_tests.ps1` if it moves again) |
| **Branch** | `master` (local git, not remote-required) |
| **Latest commit** | `032f415` — character builds (3D silhouettes + stats) |

---

## 2. Done (this arc)

- **Controls:** WASD · left-click talk/fight · Space jump · Ctrl crouch · Q weapon · Shift attack · **E** interact · **F1–F5** skill slots · **Shift+F1–F5** swap skill · **right-click** use skill
- **7 classes:** Knight, Wizard, Elf, Dwarf, Summoner, Dragon, Beast — each with 5 unique skills on F1–F5
- **Character builds:** `character_builder.gd` procedural 3D silhouettes + `character_manager.gd` SPD/PWR/DEF/reach stats
- **Combat VFX:** `combat_vfx.gd` — fireball, arrows, summons, breath, etc.
- **Dialog fix:** `dialog_npc.gd` clickable NPCs · layer-8 raycast · E key · dialog panel in `game_ui.gd`
- **6 maps:** Sunlit Harbor, Sky Garden, Memory Museum, **Crystal Cavern**, **Whisper Woods**, **Ember Fortress**
- **Android:** toolchain scripts in `tools/` · APK ~27.5 MB at `dist/android/edu-rpg.apk`
- **Smoke test:** `res://tests/Smoke.tscn` — passes

---

## 3. Key files

| Area | Path |
|------|------|
| Classes + stats | `scripts/autoload/character_manager.gd` |
| 3D character mesh build | `scripts/player/character_builder.gd` |
| Player / input / combat | `scripts/player/player3d.gd` |
| Skills (35 skills, class-bound) | `scripts/autoload/skill_manager.gd` |
| VFX | `scripts/combat/combat_vfx.gd` |
| Dialog NPC | `scripts/npc/dialog_npc.gd` |
| UI (HUD, gates, dialog, skill bar) | `scripts/ui/game_ui.gd` |
| Title (class + region pick) | `scripts/bootstrap/title.gd` |
| Regions (6) | `scripts/regions/*.gd` + `scenes/regions/*.tscn` |
| Region router | `scripts/autoload/region_router.gd` |
| Save (game + skills + character) | `scripts/autoload/save_manager.gd` |

---

## 4. Run commands

```powershell
cd C:\AI_WORK\edu-rpg

# Tests first (Smoke + adversarial suite, one command — see section 0 above)
pwsh C:\AI_WORK\edu-rpg\tools\run_tests.ps1

# Smoke test only
& "C:\AI_WORK\_ARCHIVE_2026-07\KidOS\skillpilot-kids-playlab\godot\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe" --headless --path C:\AI_WORK\edu-rpg res://tests/Smoke.tscn

# Web play (must run from edu-rpg folder)
npm run export-web
npm run serve-web
# → http://127.0.0.1:8765/

# Android
npm run export-android
```

---

## 5. Controls cheat sheet (for JK6 / beginner)

| Input | Action |
|-------|--------|
| Title screen | Pick **class** then **age band** or **region** |
| WASD | Move |
| Left click | Talk (NPC/gate) / attack enemy |
| **E** | Talk when close (NPC or gate) |
| Space | Jump |
| Ctrl | Crouch |
| Q | Toggle melee / ranged |
| Shift | Basic attack (+ VFX) |
| F1–F5 | Select active skill slot |
| Shift+F1–F5 | Change skill assigned to slot |
| Right click | Use active skill (+ VFX) |

**Web note:** Right-click may open browser menu — click inside game canvas first.

---

## 6. Class build stats (quick ref)

| Class | Role | SPD | PWR | DEF | Style |
|-------|------|-----|-----|-----|-------|
| Knight | Tank | 95% | 115% | 125% | melee |
| Wizard | Caster | 90% | 125% | 85% | magic |
| Elf | Ranger | 115% | 100% | 90% | ranged |
| Dwarf | Bruiser | 85% | 120% | 120% | melee |
| Summoner | Summoner | 92% | 110% | 95% | summon |
| Dragon | Dragon | 88% | 130% | 115% | breath |
| Beast | Berserker | 120% | 118% | 88% | melee |

Only **Knight** uses KayKit `Knight.glb`; others use procedural builds in `character_builder.gd`.

---

## 7. Known gaps / next session picks

1. **Character visuals** — User wants more polish; import more KayKit GLBs (Mage, Ranger, etc.) when available
2. **Dialog** — User reported talk broken earlier; layer-8 + DialogNPC fix shipped — **verify on web** after export
3. **Untracked `.uid` files** — Godot-generated; safe to commit or gitignore
4. **Curriculum gates on new maps** — Cavern/Woods/Fortress use **practice gate IDs** from harbor pack (not region-specific CSV)
5. **No class-specific animations** — only Knight GLB has AnimationPlayer; others use static procedural meshes
6. **Defense stat** — defined in `character_manager` but not yet applied to player damage taken (enemies always hit same)

---

## 8. Git log (recent)

```
032f415 Improve character builds: unique 3D silhouettes, stats, and class picker
258ac53 Add 7 character classes, combat VFX, dialog NPCs, and 3 new maps
db77f7c Add F1-F5 skill bar with right-click combat skills
b5dbc17 Web-friendly controls: mouse click, jump, crouch, weapons, combat
```

---

## 9. Verified at handoff (2026-07-05)

- **Smoke test:** `SMOKE OK: edu-rpg boot checks passed` (headless, Godot 4.6.3)
- **Git:** `master` @ `032f415` · `HANDOFF.md` + `.uid` files untracked until committed
- **User:** programming beginner — explain simply in English

---

## 10. Resume phrase (cold-start)

Paste into next session:

```
Resuming edu-rpg from handoff 2026-07-05. Last commit 032f415.
Read C:\AI_WORK\edu-rpg\HANDOFF.md.
Priority: (1) verify web dialog on http://127.0.0.1:8765/ after export-web
(2) polish class builds / KayKit GLB import (3) wire DEF stat to damage taken.
User is a beginner — simple English.
```

---

## 11. Next-session checklist (in order)

1. [ ] `npm run export-web` + `npm run serve-web` → click NPC, press E, left-click — confirm dialog on web
2. [ ] Pick one polish lane: KayKit models for Wizard/Elf/etc. **or** apply `DEF` in player damage
3. [ ] Commit untracked `.uid` files or add to `.gitignore`
4. [ ] Optional: region-specific curriculum CSV for Cavern / Woods / Fortress gates

---

## 12. Storage map

| Platform | Location |
|----------|----------|
| **Code (WIP)** | `C:\AI_WORK\edu-rpg\` |
| **Web build** | `C:\AI_WORK\edu-rpg\build\web\` |
| **Android APK** | `C:\AI_WORK\edu-rpg\dist\android\edu-rpg.apk` |
| **Handoff (this file)** | `C:\AI_WORK\edu-rpg\HANDOFF.md` |