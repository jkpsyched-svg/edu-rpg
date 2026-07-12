extends Node

signal ability_unlocked(ability_id: String)
signal ability_used(ability_id: String)

const ABILITIES := {
	"owl_friend": {
		"unlock": "owl_friend",
		"skill": "literacy",
		"mastery": 0.2,
		"label_ko": "🦉 힌트 보기",
		"label_en": "🦉 Reveal Hint",
		"effect": "show_hint_early",
	},
	"guide_spark": {
		"unlock": "fog_cleared",
		"skill": "science",
		"mastery": 0.25,
		"label_ko": "✨ 천천히",
		"label_en": "✨ Slow Pace",
		"effect": "slow_pace",
	},
	"museum_scholar": {
		"unlock": "museum_lights_on",
		"skill": "history",
		"mastery": 0.2,
		"label_ko": "📜 설명 듣기",
		"label_en": "📜 Hear Explain",
		"effect": "play_explanation",
	},
}

var _used_this_session: Dictionary = {}

func _ready() -> void:
	GameState.unlock_changed.connect(_on_unlock_changed)
	GameState.band_changed.connect(func(_b): _used_this_session.clear())

func get_available_abilities() -> Array:
	var out: Array = []
	for ability_id in ABILITIES.keys():
		if is_available(ability_id):
			out.append(ability_id)
	return out

func is_available(ability_id: String) -> bool:
	var def: Dictionary = ABILITIES.get(ability_id, {})
	if def.is_empty():
		return false
	var unlock_key: String = def.get("unlock", "")
	if not unlock_key.is_empty() and not GameState.is_unlocked(unlock_key):
		return false
	var skill: String = def.get("skill", "")
	var need: float = float(def.get("mastery", 0.0))
	if skill.is_empty():
		return true
	return GameState.mastery.get(skill, 0.0) >= need

func label_for(ability_id: String, locale: String) -> String:
	var def: Dictionary = ABILITIES.get(ability_id, {})
	if locale == "ko":
		return str(def.get("label_ko", ability_id))
	return str(def.get("label_en", ability_id))

func use_ability(ability_id: String, gate_ui) -> bool:
	if not is_available(ability_id):
		return false
	if _used_this_session.get(ability_id, false):
		return false
	var def: Dictionary = ABILITIES[ability_id]
	var effect: String = def.get("effect", "")
	# F006 fix: gate_ui deliberately untyped (Variant) — Godot 4.6 rejects a
	# freed instance at the call boundary for ANY statically-typed Object
	# parameter, even the base `Object` type, so the liveness check has to
	# happen here instead of via param typing.
	if is_instance_valid(gate_ui) and gate_ui is CanvasLayer and gate_ui.has_method("apply_companion_effect"):
		gate_ui.apply_companion_effect(effect)
	_used_this_session[ability_id] = true
	ability_used.emit(ability_id)
	return true

func _on_unlock_changed(unlock_id: String) -> void:
	for ability_id in ABILITIES.keys():
		var def: Dictionary = ABILITIES[ability_id]
		if def.get("unlock", "") == unlock_id and is_available(ability_id):
			ability_unlocked.emit(ability_id)