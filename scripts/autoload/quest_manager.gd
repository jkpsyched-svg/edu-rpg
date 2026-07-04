extends Node

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

signal quest_updated(quest_id: String)

var active_quests: Dictionary = {}
var completed_quests: Dictionary = {}

const HARBOR_CHAIN := [
	{"id": "harbor_dock", "next": "harbor_market", "gate": "math_k1_bridge_001"},
	{"id": "harbor_market", "next": "harbor_bridge", "gate": "econ_k1_market_001"},
	{"id": "harbor_bridge", "next": "", "gate": "lit_k1_owl_001"},
]

func _ready() -> void:
	reset()

func reset() -> void:
	active_quests = {"harbor_dock": true}
	completed_quests.clear()

func on_gate_completed(gate: LessonGate) -> void:
	for step in HARBOR_CHAIN:
		if step["gate"] == gate.id and active_quests.get(step["id"], false):
			completed_quests[step["id"]] = true
			active_quests.erase(step["id"])
			var next_id: String = step["next"]
			if not next_id.is_empty():
				active_quests[next_id] = true
			quest_updated.emit(step["id"])
			break
	_apply_reward(gate)

func _apply_reward(gate: LessonGate) -> void:
	match gate.reward_type:
		LessonGate.RewardType.WORLD_UNLOCK:
			if not gate.reward_value.is_empty():
				GameState.unlock_world(gate.reward_value)
		LessonGate.RewardType.STARS:
			GameState.add_stars(5)
	GameState.mark_gate_complete(gate.id)
	if not gate.subject.is_empty():
		GameState.record_mastery(gate.subject, 0.1)

func is_quest_active(quest_id: String) -> bool:
	return active_quests.get(quest_id, false)

func to_save_dict() -> Dictionary:
	return {
		"active": active_quests.duplicate(),
		"completed": completed_quests.duplicate(),
	}

func from_save_dict(data: Dictionary) -> void:
	active_quests = data.get("active", {"harbor_dock": true}).duplicate()
	completed_quests = data.get("completed", {}).duplicate()