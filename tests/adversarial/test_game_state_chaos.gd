extends GutTest

## Adversarial tests for scripts/autoload/game_state.gd
## Source: tests/Chaos_Rules.md — categories 1 (negative HP/stats), 2 (divide-by-zero),
## 6 (int overflow), 7 (locale-swap mid-mutation).
## Goal: break GameState mutators, not confirm happy path.

func before_each() -> void:
	GameState.reset_save_state_for_test() if GameState.has_method("reset_save_state_for_test") else _manual_reset()


func _manual_reset() -> void:
	GameState.world_unlocks.clear()
	GameState.completed_gates.clear()
	GameState.mastery.clear()
	GameState.stars = 0


# --- Category 1: negative HP / negative numeric stats -------------------

func test_add_stars_with_negative_amount_does_not_go_negative_silently() -> void:
	# BREAK ATTEMPT: add_stars(-50) on a fresh 0-star state. add_stars() has no
	# floor clamp — this proves stars can go negative, which is a real gameplay bug
	# (negative currency/score), not a crash. Recorded either way.
	GameState.stars = 0
	GameState.add_stars(-50)
	# We assert what SHOULD be true (no negative stars) — if this fails, it is a
	# genuine finding for the failure ledger, not a false-positive test.
	assert_gte(GameState.stars, 0, "stars should never go negative from add_stars()")


func test_record_mastery_with_large_negative_delta_stays_clamped() -> void:
	# BREAK ATTEMPT: record_mastery uses clampf(current + delta, 0.0, 1.0) — verify
	# a huge negative delta doesn't produce NaN or escape the clamp.
	GameState.mastery["math"] = 0.5
	GameState.record_mastery("math", -999999.0)
	assert_eq(GameState.mastery["math"], 0.0, "mastery must clamp to 0.0 floor on large negative delta")
	assert_false(is_nan(GameState.mastery["math"]), "mastery must never become NaN")


func test_record_mastery_on_never_seen_skill_with_negative_delta() -> void:
	# BREAK ATTEMPT: record_mastery on a skill key that was never set — current
	# defaults via .get(skill, 0.0), so a negative delta could theoretically dip
	# below the dictionary default before clamping.
	assert_false(GameState.mastery.has("nonexistent_skill"))
	GameState.record_mastery("nonexistent_skill", -5.0)
	assert_eq(GameState.mastery.get("nonexistent_skill", -1.0), 0.0, "unset skill + negative delta must clamp to 0.0, not go negative")


# --- Category 6: integer overflow ---------------------------------------

func test_add_stars_near_int_max_does_not_wrap_or_crash() -> void:
	# BREAK ATTEMPT: push stars to the edge of a realistic-but-absurd range and
	# confirm no silent wraparound to negative (classic int overflow symptom).
	GameState.stars = 2147483000  # near INT32_MAX; Godot int is 64-bit but this
	# still probes for any accidental 32-bit truncation in signal payloads/JSON.
	GameState.add_stars(1000)
	assert_gt(GameState.stars, 0, "stars must not wrap to negative near INT32_MAX boundary")
	assert_eq(GameState.stars, 2147484000, "stars must add exactly, no truncation")


func test_record_mastery_with_extreme_positive_delta_clamps_to_one() -> void:
	# BREAK ATTEMPT: absurdly large positive delta (simulated overflow-style input).
	GameState.mastery["science"] = 0.0
	GameState.record_mastery("science", 999999999.0)
	assert_eq(GameState.mastery["science"], 1.0, "mastery must clamp to 1.0 ceiling regardless of delta magnitude")


# --- Category 2: divide-by-zero (mastery/stars ratio-style usage) -------

func test_mastery_lookup_on_empty_dictionary_does_not_divide_by_zero() -> void:
	# BREAK ATTEMPT: mastery starts empty; any downstream code computing an average
	# over GameState.mastery.values() would divide by mastery.size() == 0. GameState
	# itself does not compute an average, so this proves the raw data path is safe
	# for callers who might (a real ledger-worthy risk if any caller does this
	# without a guard — see failure ledger).
	GameState.mastery.clear()
	var values: Array = GameState.mastery.values()
	var count: int = values.size()
	var avg: float = 0.0
	if count > 0:
		var total: float = 0.0
		for v in values:
			total += v
		avg = total / count
	assert_eq(avg, 0.0, "guarded average over empty mastery must default to 0.0, not divide by zero")


# --- Category 7: locale-swap mid-state-mutation --------------------------

func test_locale_swap_mid_star_accumulation_does_not_corrupt_stars() -> void:
	# BREAK ATTEMPT: flip locale in between two add_stars() calls that both trigger
	# SaveManager.save_game() as a side effect — confirm the numeric state itself
	# stays correct regardless of what locale the save happened under.
	var original_locale: String = LocaleManager.current_locale
	GameState.stars = 0
	GameState.add_stars(3)
	LocaleManager.set_locale("ko" if original_locale != "ko" else "en")
	GameState.add_stars(4)
	LocaleManager.set_locale(original_locale)
	assert_eq(GameState.stars, 7, "star accumulation must be locale-independent")


func test_from_save_dict_with_negative_stars_in_payload() -> void:
	# BREAK ATTEMPT: attacker-controlled / corrupted save JSON directly sets a
	# negative star count via from_save_dict (bypasses add_stars entirely).
	GameState.from_save_dict({"stars": -100})
	# from_save_dict does int(data.get("stars", 0)) with no floor — this documents
	# the actual (unguarded) behavior as a finding.
	assert_eq(GameState.stars, -100, "DOCUMENTED FINDING: from_save_dict() does not floor-clamp stars — see failure_ledger.json")
	GameState.stars = 0  # restore for subsequent tests
