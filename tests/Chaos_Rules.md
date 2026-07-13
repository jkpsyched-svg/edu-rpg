# Chaos Rules — Adversarial Test Rulebook v1

**Owner:** S3 Ops (production/QA lane) · **Authority:** OPORD-044 + FRAGO-1 (`C:\AI_WORK\JKRLZ_OS\OPORDS\`)
**Status:** LIVE — permanent source document. Append new categories here as new waves ship; do not fork a parallel rulebook.

---

## Fixed Goal Statement

> **Do not optimize this code. Breaking it is the only goal.**

Every test written against the categories below must be judged by one question only: *did I make the code fail in a way that reveals a real bug?* A test that merely re-confirms happy-path behavior is not an adversarial test — it belongs in a regular unit-test suite, not here.

## How this file is used

- Every adversarial test file (`tests/adversarial/test_*.gd`) must cite the category number(s) below in its header comment.
- New attack waves append new categories at the bottom (do not renumber existing ones — cited category numbers must stay stable for traceability).
- This file is the **generation source** for adversarial test prompts. GUT headless execution remains the verification mechanism — this document does not replace running tests, it only tells you what to aim at.

---

## Attack Categories

### Base wave (OPORD-044 body)

1. **Negative HP / negative numeric stats** — feed negative integers into fields that assume `>= 0` (HP, stars, damage, mastery deltas).
2. **Divide-by-zero** — force a denominator to 0 in any ratio/percentage/average calculation.
3. **Null / missing references** — call methods on autoloads or nodes that may not exist yet, or pass `null` where a `Node`/`Dictionary`/`Resource` is expected.
4. **Corrupted save files** — feed `SaveManager.load_game()` malformed JSON, truncated JSON, wrong types (e.g. `"stars": "abc"`), or a completely empty file.
5. **Reversed frame/call order** — call teardown before setup, or dependent functions out of the order the game normally calls them in (e.g. `from_save_dict()` before any `_ready()` autoload has initialized).
6. **Integer overflow** — push stat/counter values toward `INT64_MAX` / far beyond any realistic gameplay range and confirm no silent wrap or crash.
7. **Locale-swap mid-state-mutation** — call `LocaleManager.set_locale()` (or read locale-dependent strings) in the middle of a stateful operation (e.g. mid-save, mid-quest-step) and confirm no corrupted state.

### FRAGO-1 wave (Godot-specific, 2026-07-10)

8. **Race conditions — 0.01s-timing simultaneous input.** State-machine desync under near-simultaneous input events. Targets: `skill_manager.gd` (simultaneous skill-slot switch + skill use), movement/interaction concurrency, input during scene transitions.
9. **Post-`queue_free()` node reference access.** Call a method or read a property on a node reference *after* it has been freed / removed from the scene tree. Targets: `companion_manager.gd`, `quest_manager.gd` NPC/object references.
10. **Array-index exploits.** Out-of-range index access, negative index access, `pop_front()`/`pop_back()` on an empty array, on inventory/quest arrays. Targets: `character_manager.gd` (skills array, class list), `curriculum_manager.gd` (gates array, CSV row/choice arrays).

---

## Target Scripts (this wave)

| Script | Categories exercised | Min cases (OPORD floor) |
|---|---|---|
| `scripts/autoload/save_manager.gd` | 3, 4, 5, 7 | ≥5 |
| `scripts/autoload/game_state.gd` | 1, 2, 6, 7 | ≥5 |
| `scripts/autoload/quest_manager.gd` | 3, 5, 9, 10 | ≥5 |
| `scripts/autoload/skill_manager.gd` | 1, 3, 8, 10 | (FRAGO-1 supplemental) |
| `scripts/autoload/companion_manager.gd` | 9 | (FRAGO-1 supplemental) |
| `scripts/autoload/character_manager.gd` | 10 | (FRAGO-1 supplemental) |
| `scripts/autoload/curriculum_manager.gd` | 2, 10 | (FRAGO-1 supplemental) |

---

## Rules of Engagement (unchanged from OPORD)

- **Verification mechanism = GUT headless tests only.** One-shot static analysis or manual code review does NOT substitute — regression re-runnability on every build is the point of L2 verification.
- **Fix gate:** only P1-severity findings (crash or save-data loss) get an immediate minimal guard-clause patch. Everything else goes into `tests/failures/failure_ledger.json` flagged for a later JK6 gate. Do not refactor or "improve" game logic beyond a P1 guard clause.
- **Do not delete or modify `tests/Smoke.tscn` / `tests/smoke.gd`.** Adversarial tests live alongside it in `tests/adversarial/`.
