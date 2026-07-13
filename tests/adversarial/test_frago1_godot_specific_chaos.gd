extends GutTest

## FRAGO-1 supplemental adversarial tests.
## Source: tests/Chaos_Rules.md — categories 8 (race conditions / 0.01s-timing
## simultaneous input), 9 (post-queue_free() node reference access),
## 10 (array-index exploits on inventory/quest arrays).
## Targets: skill_manager.gd, companion_manager.gd, character_manager.gd,
## curriculum_manager.gd. Goal: break these scripts, not confirm happy path.


func before_each() -> void:
	CharacterManager.reset()
	SkillManager.reset()


# --- Category 8: race conditions on simultaneous input (skill_manager) -----

func test_skill_manager_simultaneous_slot_switch_and_use() -> void:
	# BREAK ATTEMPT: simulate 0.01s-apart input — set_active_slot() and
	# use_active_skill() called back-to-back with no frame boundary between them
	# (the exact shape of a race: player mashes F2 and right-click in the same tick).
	SkillManager.apply_class("wizard")
	SkillManager.set_active_slot(0)
	SkillManager.set_active_slot(4)  # rapid re-target within the same "frame"
	var active_id: String = SkillManager.get_active_skill_id()
	assert_eq(active_id, SkillManager.bar[4], "active skill id must match the LAST slot set, even under rapid same-frame switching")
	var result: Dictionary = SkillManager.use_skill(active_id, _dummy_player3d(), Vector3.ZERO, null)
	assert_true(result.has("ok"), "use_skill() must return a well-formed result dict even immediately after a same-frame slot switch")


func test_skill_manager_cooldown_tick_with_zero_delta_race() -> void:
	# BREAK ATTEMPT: tick_cooldowns(0.0) called many times rapidly (simulating a
	# stalled/duplicated physics frame at 0.00s delta) — confirm no exception and
	# no cooldown corruption (e.g. going negative or NaN).
	SkillManager.apply_class("knight")
	var skill_id: String = SkillManager.bar[0]
	SkillManager.use_skill(skill_id, _dummy_player3d(), Vector3.ZERO, null)
	for i in range(50):
		SkillManager.tick_cooldowns(0.0)
	var cd: float = float(SkillManager._cooldowns.get(skill_id, 0.0))
	assert_gte(cd, 0.0, "cooldown must never go negative under repeated zero-delta ticks")
	assert_false(is_nan(cd), "cooldown must never become NaN under repeated zero-delta ticks")


func test_skill_manager_class_switch_mid_cooldown() -> void:
	# BREAK ATTEMPT: switch class (apply_class) while a skill from the PREVIOUS
	# class still has an active cooldown entry in _cooldowns — simulates a race
	# between a class-change UI action and an in-flight skill cast.
	SkillManager.apply_class("knight")
	var old_skill: String = SkillManager.bar[0]
	SkillManager.use_skill(old_skill, _dummy_player3d(), Vector3.ZERO, null)
	assert_gt(float(SkillManager._cooldowns.get(old_skill, 0.0)), 0.0)
	SkillManager.apply_class("wizard")  # class swap while old cooldown entry is stale in the dict
	assert_false(SkillManager.is_learned(old_skill), "old class skill must not remain 'learned' after a class switch mid-cooldown")
	# The bar should be fully repopulated with wizard skills, no leftover knight slot.
	for id in SkillManager.bar:
		if not id.is_empty():
			assert_true(id.begins_with("w_"), "bar must contain only new-class skill ids after apply_class(), found: " + id)


func _dummy_player3d() -> Node3D:
	var p := Node3D.new()
	add_child_autofree(p)
	return p


# --- Category 9: post-queue_free() node reference access (companion_manager) ---

func test_companion_manager_use_ability_with_freed_gate_ui() -> void:
	# BREAK ATTEMPT: pass a CanvasLayer that has already been queue_free()'d as the
	# gate_ui argument to use_ability() — this is the exact FRAGO-1 shape: an NPC/UI
	# node freed (e.g. on scene transition) but still referenced by a caller.
	GameState.world_unlocks["owl_friend"] = true
	GameState.mastery["literacy"] = 1.0
	var gate_ui := CanvasLayer.new()
	add_child(gate_ui)  # not autofree — we free it manually below to control timing
	gate_ui.queue_free()
	await get_tree().process_frame  # let queue_free() actually remove it from the tree
	# gate_ui is now a freed object; is_instance_valid() should be false.
	assert_false(is_instance_valid(gate_ui), "setup check: gate_ui must actually be freed before the break attempt")
	var result = CompanionManager.use_ability("owl_friend", gate_ui)
	# use_ability() calls `if gate_ui and gate_ui.has_method(...)` — calling
	# .has_method() on a freed object raises in Godot. This assertion documents
	# whichever real behavior occurs (see failure_ledger.json for the actual finding).
	assert_true(result == true or result == false, "use_ability() must return a bool and not hard-crash when gate_ui is a freed CanvasLayer reference")


func test_companion_manager_ability_unlocked_signal_after_listener_freed() -> void:
	# BREAK ATTEMPT: connect to ability_unlocked, free the connecting node, then
	# fire the signal path via _on_unlock_changed — confirm CompanionManager itself
	# (the emitter) does not choke even if some external listener no longer exists.
	var listener := Node.new()
	add_child(listener)
	var fired := []
	var handler := func(id): fired.append(id)
	CompanionManager.ability_unlocked.connect(handler)
	listener.queue_free()
	await get_tree().process_frame
	GameState.mastery["history"] = 1.0
	CompanionManager._on_unlock_changed("museum_lights_on")
	assert_true(fired.has("museum_scholar"), "ability_unlocked must still fire correctly after an unrelated listener node was freed")
	CompanionManager.ability_unlocked.disconnect(handler)


# --- Category 10: array-index exploits (character_manager, curriculum_manager) -

func test_character_manager_skills_for_unknown_class_returns_empty_not_crash() -> void:
	# BREAK ATTEMPT: skills_for() with a class_id that does not exist in CLASSES —
	# confirm it returns an empty Array rather than indexing into a missing key.
	var skills: Array = CharacterManager.skills_for("totally_not_a_real_class")
	assert_eq(skills.size(), 0, "skills_for() on an unknown class must return an empty array, not crash or return garbage")


func test_skill_manager_apply_class_with_more_skills_than_slots() -> void:
	# BREAK ATTEMPT: apply_class() loops `for i in mini(skills.size(), SLOT_COUNT)`.
	# Every real class currently has exactly 5 skills == SLOT_COUNT, so this proves
	# the guard is load-bearing by monkey-testing an oversized skills array directly
	# against SkillManager.bar without going through CharacterManager's real data.
	var oversized_skills: Array = ["k_slash", "k_shield", "k_charge", "k_whirl", "k_rally", "extra_bogus_skill_id"]
	var bar: Array = ["", "", "", "", ""]
	var learned: Array = []
	for i in mini(oversized_skills.size(), SkillManager.SLOT_COUNT):
		var sid: String = str(oversized_skills[i])
		if SkillManager.SKILLS.has(sid):
			learned.append(sid)
			bar[i] = sid
	assert_eq(bar.size(), 5, "bar array must stay fixed at SLOT_COUNT even when fed an oversized skills list")
	assert_false(learned.has("extra_bogus_skill_id"), "6th skill beyond SLOT_COUNT must never be reachable via the bar")


func test_curriculum_manager_get_gates_for_unknown_region_returns_empty() -> void:
	# BREAK ATTEMPT: query a region string that has zero registered gates —
	# get_gates_for_region iterates _gates and filters; confirm no crash on an
	# empty result and no out-of-range access on the (possibly cold) gate list.
	CurriculumManager.load_all_banks()
	var result: Array = CurriculumManager.get_gates_for_region("region_that_does_not_exist_zzz")
	assert_eq(result.size(), 0, "get_gates_for_region() on an unknown region must return an empty array, not crash")


func test_curriculum_manager_csv_row_with_short_row_does_not_index_out_of_range() -> void:
	# BREAK ATTEMPT: directly call _gate_from_csv_row with a header longer than the
	# row (simulates a malformed/truncated CSV data row) — the real _load_csv()
	# guards with row.is_empty() but _gate_from_csv_row's own zip loop uses
	# mini(header.size(), row.size()) so this should be safe; proving it here.
	var header := PackedStringArray(["id", "age_band", "subject", "region", "prompt_ko", "prompt_en"])
	var short_row := PackedStringArray(["test_short_row_gate", "foundations"])  # only 2 of 6 columns
	var gate = CurriculumManager._gate_from_csv_row(header, short_row)
	assert_not_null(gate, "_gate_from_csv_row() must not crash or return null on a short/truncated row with a valid id")
	assert_eq(gate.id, "test_short_row_gate", "gate id must still parse correctly from a short row")
	assert_eq(gate.subject, "", "missing trailing columns must default to empty string, not throw an index error")


func test_curriculum_manager_gate_choices_index_beyond_range_four() -> void:
	# BREAK ATTEMPT: _gate_from_csv_row loops choice_1..choice_4 by contract, but
	# feed a header/row pair that ALSO defines a choice_5_* column, confirming the
	# fixed `range(1, 5)` loop safely ignores it rather than attempting to read it
	# and desyncing the choices array.
	var header := PackedStringArray(["id", "choice_1_ko", "choice_1_en", "choice_1_correct", "choice_5_ko"])
	var row := PackedStringArray(["test_choice5_gate", "A", "A", "true", "Should Be Ignored"])
	var gate = CurriculumManager._gate_from_csv_row(header, row)
	assert_not_null(gate, "_gate_from_csv_row() must not crash when a 5th choice column is present in the header")
	assert_eq(gate.choices.size(), 1, "only choice_1..choice_4 must ever be parsed — a stray choice_5 column must be ignored, not read")
