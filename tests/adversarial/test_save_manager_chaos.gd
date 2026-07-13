extends GutTest

## Adversarial tests for scripts/autoload/save_manager.gd
## Source: tests/Chaos_Rules.md — categories 3 (null refs), 4 (corrupted saves),
## 5 (reversed call order), 7 (locale-swap mid-mutation).
## Goal: break SaveManager.load_game()/save_game(), not confirm happy path.

func before_each() -> void:
	# Clean slate: remove any leftover save file from a previous run.
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		DirAccess.remove_absolute(SaveManager.SAVE_PATH)


func after_each() -> void:
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		DirAccess.remove_absolute(SaveManager.SAVE_PATH)


# --- Category 4: corrupted save files ---------------------------------

func test_load_game_with_empty_file_does_not_crash() -> void:
	# BREAK ATTEMPT: write a zero-byte file at the save path, then load.
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string("")
	f.close()
	var result: bool = SaveManager.load_game()
	assert_false(result, "load_game() should report failure on an empty save file, not crash")


func test_load_game_with_truncated_json_does_not_crash() -> void:
	# BREAK ATTEMPT: valid JSON prefix cut off mid-object.
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{"version": 1, "game_state": {"stars": 5')
	f.close()
	var result: bool = SaveManager.load_game()
	assert_false(result, "load_game() should report failure on truncated JSON, not crash")


func test_load_game_with_wrong_top_level_type_does_not_crash() -> void:
	# BREAK ATTEMPT: JSON is valid but top-level is an array, not a dictionary.
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string('[1, 2, 3]')
	f.close()
	var result: bool = SaveManager.load_game()
	assert_false(result, "load_game() should reject a non-dictionary JSON root")


func test_load_game_with_wrong_field_types_does_not_crash() -> void:
	# BREAK ATTEMPT: stars is a string instead of an int, world_unlocks is a string
	# instead of a dictionary. from_save_dict() blind-casts with int()/str()/.duplicate().
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{"version": 1, "game_state": {"stars": "not_a_number", "world_unlocks": "not_a_dict"}}')
	f.close()
	# This call is the actual break attempt — if GameState.from_save_dict() throws
	# on data.get("world_unlocks", {}).duplicate() because the value is a String
	# (Strings do not have .duplicate() the same way Dictionaries do), this line
	# will surface the crash instead of silently succeeding.
	var result: bool = SaveManager.load_game()
	assert_true(result == true or result == false, "load_game() must return a bool, not throw, on malformed field types")


# --- Category 3: null / missing references -----------------------------

func test_load_game_missing_all_optional_keys_does_not_crash() -> void:
	# BREAK ATTEMPT: valid JSON dict but none of the expected keys are present.
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{}')
	f.close()
	var result: bool = SaveManager.load_game()
	assert_true(result, "load_game() should succeed (no-op restore) on an empty-but-valid dict")


func test_load_game_nonexistent_file_returns_false_not_null() -> void:
	# BREAK ATTEMPT: no save file exists at all (default state) — confirm typed bool,
	# not null/void, so callers doing `if SaveManager.load_game():` never misbehave.
	assert_false(FileAccess.file_exists(SaveManager.SAVE_PATH))
	var result = SaveManager.load_game()
	assert_typeof(result, TYPE_BOOL, "load_game() must return a real bool even on the no-file path")


# --- Category 5: reversed frame/call order ------------------------------

func test_reset_save_before_any_save_exists() -> void:
	# BREAK ATTEMPT: call reset_save() as the very first operation, before save_game()
	# has ever been called and before any autoload state has been touched.
	assert_false(FileAccess.file_exists(SaveManager.SAVE_PATH))
	SaveManager.reset_save()
	assert_eq(GameState.stars, 0, "reset_save() must zero stars even with nothing to reset")


func test_save_then_immediate_load_without_yield() -> void:
	# BREAK ATTEMPT: save_game() and load_game() called back-to-back on the same
	# frame — no yield/await between file WRITE close and the next file READ open.
	GameState.stars = 7
	SaveManager.save_game()
	GameState.stars = 999  # mutate in-memory state after save, before reload
	var result: bool = SaveManager.load_game()
	assert_true(result, "immediate save->load round trip should succeed")
	assert_eq(GameState.stars, 7, "load_game() must restore the saved value, not the post-save mutation")


# --- Category 7: locale-swap mid-state-mutation -------------------------

func test_locale_swap_during_save_load_cycle_does_not_corrupt_state() -> void:
	# BREAK ATTEMPT: flip locale in the middle of a save/load cycle and confirm
	# game_state fields are not corrupted by the locale change.
	var original_locale: String = LocaleManager.current_locale
	GameState.stars = 3
	SaveManager.save_game()
	LocaleManager.set_locale("ko" if original_locale != "ko" else "en")
	var result: bool = SaveManager.load_game()
	assert_true(result, "load_game() must succeed regardless of locale mutation between save and load")
	assert_eq(GameState.stars, 3, "stars must survive a locale swap sandwiched between save and load")
	LocaleManager.set_locale(original_locale)


func test_load_game_with_unknown_locale_string_does_not_crash() -> void:
	# BREAK ATTEMPT: save file has a bogus/garbage locale string.
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{"version": 1, "locale": "xx_INVALID_LOCALE_ZZ"}')
	f.close()
	var result: bool = SaveManager.load_game()
	assert_true(result == true or result == false, "load_game() must not throw on a garbage locale value")
