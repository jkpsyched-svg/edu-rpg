extends Node

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

signal band_changed(band: LessonGate.AgeBand)
signal unlock_changed(unlock_id: String)
signal stars_changed(amount: int)

var age_band: LessonGate.AgeBand = LessonGate.AgeBand.FOUNDATIONS
var stars: int = 0
var world_unlocks: Dictionary = {}
var completed_gates: Dictionary = {}
var mastery: Dictionary = {}
var current_region: String = "sunlit_harbor"
var player_name: String = "Explorer"

func set_age_band(band: LessonGate.AgeBand) -> void:
	age_band = band
	band_changed.emit(band)

func is_unlocked(unlock_id: String) -> bool:
	return world_unlocks.get(unlock_id, false)

func unlock_world(unlock_id: String) -> void:
	if world_unlocks.get(unlock_id, false):
		return
	world_unlocks[unlock_id] = true
	unlock_changed.emit(unlock_id)
	SaveManager.save_game()

func mark_gate_complete(gate_id: String) -> void:
	completed_gates[gate_id] = true
	SaveManager.save_game()

func is_gate_complete(gate_id: String) -> bool:
	return completed_gates.get(gate_id, false)

func add_stars(amount: int) -> void:
	stars += amount
	stars_changed.emit(stars)
	SaveManager.save_game()

func record_mastery(skill: String, delta: float) -> void:
	var current: float = mastery.get(skill, 0.0)
	mastery[skill] = clampf(current + delta, 0.0, 1.0)

func to_save_dict() -> Dictionary:
	return {
		"age_band": LessonGate.age_band_to_string(age_band),
		"stars": stars,
		"world_unlocks": world_unlocks.duplicate(),
		"completed_gates": completed_gates.duplicate(),
		"mastery": mastery.duplicate(),
		"current_region": current_region,
		"player_name": player_name,
	}

func from_save_dict(data: Dictionary) -> void:
	# P1 guard clause (2026-07-12, OPORD-044 adversarial QA): a malformed/corrupted
	# save file can carry a wrong-typed value for these fields (e.g. a String where
	# a Dictionary is expected). Without a type check, .duplicate() on the wrong
	# type raises mid-function, leaving GameState half-restored. Default safely
	# instead of crashing partway through the restore.
	age_band = LessonGate.age_band_from_string(str(data.get("age_band", "foundations")))
	stars = int(data.get("stars", 0))
	world_unlocks = _safe_dict(data.get("world_unlocks", {}))
	completed_gates = _safe_dict(data.get("completed_gates", {}))
	mastery = _safe_dict(data.get("mastery", {}))
	current_region = str(data.get("current_region", "sunlit_harbor"))
	player_name = str(data.get("player_name", "Explorer"))

func _safe_dict(value) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary).duplicate()
	return {}