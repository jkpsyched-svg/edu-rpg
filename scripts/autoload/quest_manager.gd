extends Node

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

signal quest_updated(quest_id: String)

var active_quests: Dictionary = {}
var completed_quests: Dictionary = {}

const HARBOR_CHAIN := [
	{"id": "harbor_dock", "next": "harbor_market", "gate": "math_k1_bridge_001"},
	{"id": "harbor_market", "next": "harbor_bridge", "gate": "econ_k1_market_001"},
	{"id": "harbor_bridge", "next": "harbor_portal", "gate": "lit_k1_owl_001"},
	{"id": "harbor_portal", "next": "", "gate": "math_k1_add_star_003"},
]

const SKY_CHAIN := [
	{"id": "sky_weather", "next": "sky_living", "gate": "sci_k1_weather_rain_001"},
	{"id": "sky_living", "next": "sky_fog", "gate": "sci_k1_living_plant_002"},
	{"id": "sky_fog", "next": "", "gate": "enc_fog_pest_005"},
]

const MUSEUM_CHAIN := [
	{"id": "museum_time", "next": "museum_map", "gate": "hist_k1_order_001"},
	{"id": "museum_map", "next": "museum_exhibit", "gate": "geo_k1_map_002"},
	{"id": "museum_exhibit", "next": "", "gate": "math_k1_timeline_005"},
]

func _ready() -> void:
	reset()

func reset() -> void:
	active_quests = {"harbor_dock": true}
	completed_quests.clear()

func on_gate_completed(gate: LessonGate) -> void:
	for step in HARBOR_CHAIN:
		if step["gate"] == gate.id and active_quests.get(step["id"], false):
			_complete_step(step)
			break
	for step in SKY_CHAIN:
		if step["gate"] == gate.id and active_quests.get(step["id"], false):
			_complete_step(step)
			break
	for step in MUSEUM_CHAIN:
		if step["gate"] == gate.id and active_quests.get(step["id"], false):
			_complete_step(step)
			break
	_apply_reward(gate)

func _complete_step(step: Dictionary) -> void:
	completed_quests[step["id"]] = true
	active_quests.erase(step["id"])
	var next_id: String = step["next"]
	if not next_id.is_empty():
		active_quests[next_id] = true
	quest_updated.emit(step["id"])

func begin_sky_quests() -> void:
	if not active_quests.has("sky_weather") and not completed_quests.has("sky_weather"):
		active_quests["sky_weather"] = true

func begin_museum_quests() -> void:
	if not active_quests.has("museum_time") and not completed_quests.has("museum_time"):
		active_quests["museum_time"] = true

func _apply_reward(gate: LessonGate) -> void:
	match gate.reward_type:
		LessonGate.RewardType.WORLD_UNLOCK:
			if not gate.reward_value.is_empty():
				GameState.unlock_world(gate.reward_value)
		LessonGate.RewardType.STARS:
			GameState.add_stars(5)
		LessonGate.RewardType.COMPANION:
			GameState.unlock_world(gate.reward_value)
	GameState.mark_gate_complete(gate.id)
	if not gate.subject.is_empty():
		GameState.record_mastery(gate.subject, 0.1)
	if gate.id == "lit_k1_owl_001":
		GameState.unlock_world("sky_portal_open")
		begin_sky_quests()
	if gate.reward_value == "fog_cleared":
		begin_museum_quests()

func is_quest_active(quest_id: String) -> bool:
	return active_quests.get(quest_id, false)

func to_save_dict() -> Dictionary:
	return {
		"active": active_quests.duplicate(),
		"completed": completed_quests.duplicate(),
	}

func from_save_dict(data: Dictionary) -> void:
	# P1 guard clause (2026-07-12, OPORD-044 adversarial QA): a corrupted save file
	# can carry a wrong-typed value for "active"/"completed" (e.g. an Array where a
	# Dictionary is expected). Assigning the wrong type into these statically-typed
	# Dictionary fields raises mid-function, leaving quest state half-restored.
	active_quests = _safe_dict(data.get("active", {"harbor_dock": true}))
	completed_quests = _safe_dict(data.get("completed", {}))

func _safe_dict(value) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary).duplicate()
	return {}