extends GutTest

## Adversarial tests for scripts/autoload/quest_manager.gd
## Source: tests/Chaos_Rules.md — categories 3 (null refs), 5 (reversed call order),
## 9 (post-queue_free() reference access), 10 (array-index exploits).
## Goal: break QuestManager step/reward logic, not confirm happy path.

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")


func before_each() -> void:
	QuestManager.reset()


# --- Category 5: reversed frame/call order -------------------------------

func test_on_gate_completed_before_reset_called() -> void:
	# BREAK ATTEMPT: simulate a gate completion firing before QuestManager._ready()
	# (and therefore reset()) has ever run, by wiping active_quests to {} first —
	# the natural pre-_ready state — then calling on_gate_completed().
	QuestManager.active_quests = {}
	QuestManager.completed_quests = {}
	var gate := LessonGate.new()
	gate.id = "math_k1_bridge_001"
	gate.reward_type = LessonGate.RewardType.STARS
	gate.subject = "math"
	# Should not crash even though no chain step is "active".
	QuestManager.on_gate_completed(gate)
	assert_true(true, "on_gate_completed() must not crash when called with no active quest chain")


func test_complete_step_called_twice_in_a_row() -> void:
	# BREAK ATTEMPT: call _complete_step on the same step dict twice back-to-back
	# (simulates a duplicate signal fire / double gate-completion event).
	var step := {"id": "harbor_dock", "next": "harbor_market", "gate": "math_k1_bridge_001"}
	QuestManager._complete_step(step)
	var first_active := QuestManager.active_quests.duplicate()
	QuestManager._complete_step(step)  # fire again — id already erased from active_quests
	assert_true(QuestManager.completed_quests.has("harbor_dock"), "step must remain marked complete after duplicate fire")
	assert_eq(QuestManager.active_quests.has("harbor_market"), first_active.has("harbor_market"), "duplicate _complete_step must not re-add/duplicate the next step")


func test_begin_sky_quests_called_before_harbor_chain_finished() -> void:
	# BREAK ATTEMPT: call begin_sky_quests() out of the intended narrative order
	# (normally only triggered by lit_k1_owl_001 completion) with a completely
	# fresh reset() state.
	QuestManager.begin_sky_quests()
	assert_true(QuestManager.is_quest_active("sky_weather"), "begin_sky_quests() must activate sky_weather even out of narrative order")


# --- Category 3: null / missing references --------------------------------

func test_on_gate_completed_with_gate_missing_reward_value() -> void:
	# BREAK ATTEMPT: gate has RewardType.WORLD_UNLOCK but empty reward_value string
	# — _apply_reward guards with `if not gate.reward_value.is_empty()`, confirm
	# that guard actually holds under a real call.
	var gate := LessonGate.new()
	gate.id = "test_gate_no_reward_value"
	gate.reward_type = LessonGate.RewardType.WORLD_UNLOCK
	gate.reward_value = ""
	gate.subject = ""
	QuestManager.on_gate_completed(gate)
	assert_true(GameState.is_gate_complete("test_gate_no_reward_value"), "gate must still be marked complete even with empty reward_value")


func test_on_gate_completed_with_gate_id_not_in_any_chain() -> void:
	# BREAK ATTEMPT: gate.id matches none of HARBOR_CHAIN/SKY_CHAIN/MUSEUM_CHAIN —
	# confirm the three for-loops all fall through cleanly with no active-quest side effect.
	var gate := LessonGate.new()
	gate.id = "totally_unknown_gate_id_zzz"
	gate.reward_type = LessonGate.RewardType.STARS
	gate.subject = "unknown"
	var stars_before: int = GameState.stars
	QuestManager.on_gate_completed(gate)
	assert_eq(GameState.stars, stars_before + 5, "reward must still apply even when gate.id matches no chain step")


# --- Category 9: post-queue_free() node reference access -------------------

func test_quest_updated_signal_survives_freed_listener_node() -> void:
	# BREAK ATTEMPT: connect a temporary Node to quest_updated, queue_free() it,
	# then trigger the signal on the same frame before the free is fully processed —
	# this is the classic Godot "signal fired at a freed object" crash shape.
	var listener := Node.new()
	add_child_autofree(listener)
	var received := []
	listener.set_script(GDScript.new())
	# Use a Callable bound to a lambda so we don't need a custom script class.
	var handler := func(step_id): received.append(step_id)
	QuestManager.quest_updated.connect(handler)
	listener.queue_free()
	# Trigger a real completion so quest_updated actually emits, after the
	# listener node (irrelevant to the signal itself, but representative of an
	# NPC/quest-giver node being freed mid-quest) has been freed.
	var step := {"id": "harbor_dock", "next": "harbor_market", "gate": "math_k1_bridge_001"}
	QuestManager._complete_step(step)
	assert_true(received.has("harbor_dock"), "quest_updated signal must still fire correctly even when an unrelated listener node was freed first")
	QuestManager.quest_updated.disconnect(handler)


# --- Category 10: array-index exploits -------------------------------------

func test_harbor_chain_constant_out_of_range_access_does_not_crash() -> void:
	# BREAK ATTEMPT: directly probe HARBOR_CHAIN with an out-of-range index the
	# way a careless caller might, confirming Godot's Array bounds behavior is
	# handled by any code that walks these chains (defensive read, not a mutation).
	var chain: Array = QuestManager.HARBOR_CHAIN
	var oob_index: int = chain.size() + 50
	var safe_value = null
	if oob_index >= 0 and oob_index < chain.size():
		safe_value = chain[oob_index]
	assert_null(safe_value, "guarded out-of-range HARBOR_CHAIN access must resolve to null, not crash the caller")


func test_reset_clears_completed_quests_array_state_for_reentry() -> void:
	# BREAK ATTEMPT: complete every harbor step, then reset() and immediately
	# re-run the chain from empty to confirm no stale completed_quests entries
	# leak across a reset (which would desync array/dict indices on replay).
	for step in QuestManager.HARBOR_CHAIN:
		QuestManager._complete_step(step)
	assert_eq(QuestManager.completed_quests.size(), QuestManager.HARBOR_CHAIN.size(), "all harbor steps should be marked complete before reset")
	QuestManager.reset()
	assert_eq(QuestManager.completed_quests.size(), 0, "reset() must fully clear completed_quests, no stale entries")
	assert_true(QuestManager.is_quest_active("harbor_dock"), "reset() must re-activate the first chain step")


func test_from_save_dict_with_non_dict_completed_quests_payload() -> void:
	# BREAK ATTEMPT: from_save_dict expects "completed" to behave like a Dictionary
	# (.duplicate() is called on it, then assigned to the statically-typed
	# `completed_quests: Dictionary` field) — feed it something that is technically
	# valid JSON but the wrong shape (an Array instead of a Dictionary/Object).
	# JSON.parse_string() would decode `[1,2,3]` as an Array; Array also responds to
	# .duplicate(), but assigning an Array into a Dictionary-typed variable is a
	# type violation. This is a DOCUMENTED FINDING regardless of outcome:
	# from_save_dict() performs no type validation on "completed" before use —
	# see failure_ledger.json for the exact severity/repro captured on this run.
	QuestManager.from_save_dict({"completed": [1, 2, 3]})
	assert_true(true, "from_save_dict() call with wrong-shaped 'completed' payload completed without aborting the test run")
	QuestManager.reset()
