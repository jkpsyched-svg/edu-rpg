extends Node

## Seven playable classes — each with its own skill set (F1–F5 bar).

signal class_changed(class_id: String)

const CLASS_IDS: Array[String] = [
	"knight", "wizard", "elf", "dwarf", "summoner", "dragon", "beast",
]

const CLASSES := {
	"knight": {
		"name_en": "Knight",
		"name_ko": "나이트",
		"icon": "⚔️",
		"color": Color(0.55, 0.62, 0.82),
		"model": "res://assets/kaykit/shipped/Knight.glb",
		"skills": ["k_slash", "k_shield", "k_charge", "k_whirl", "k_rally"],
	},
	"wizard": {
		"name_en": "Wizard",
		"name_ko": "마법사",
		"icon": "🧙",
		"color": Color(0.55, 0.42, 0.92),
		"model": "",
		"skills": ["w_fireball", "w_ice", "w_lightning", "w_arcane", "w_blink"],
	},
	"elf": {
		"name_en": "Elf",
		"name_ko": "엘프",
		"icon": "🏹",
		"color": Color(0.42, 0.78, 0.55),
		"model": "",
		"skills": ["e_arrow", "e_pierce", "e_rain", "e_nature", "e_eagle"],
	},
	"dwarf": {
		"name_en": "Dwarf",
		"name_ko": "드워프",
		"icon": "⛏️",
		"color": Color(0.72, 0.52, 0.35),
		"model": "",
		"skills": ["d_hammer", "d_stone", "d_quake", "d_forge", "d_rush"],
	},
	"summoner": {
		"name_en": "Summoner",
		"name_ko": "서모너",
		"icon": "🔮",
		"color": Color(0.62, 0.48, 0.88),
		"model": "",
		"skills": ["s_wolf", "s_spirit", "s_soul", "s_heal", "s_mega"],
	},
	"dragon": {
		"name_en": "Dragon",
		"name_ko": "드래곤",
		"icon": "🐉",
		"color": Color(0.88, 0.38, 0.28),
		"model": "",
		"skills": ["dr_breath", "dr_wing", "dr_roar", "dr_fire", "dr_scale"],
	},
	"beast": {
		"name_en": "Beast",
		"name_ko": "야수",
		"icon": "🐺",
		"color": Color(0.58, 0.48, 0.38),
		"model": "",
		"skills": ["b_claw", "b_pounce", "b_howl", "b_bite", "b_rage"],
	},
}

var current_class: String = "knight"

func _ready() -> void:
	if not CLASS_IDS.has(current_class):
		current_class = "knight"

func set_class(class_id: String) -> void:
	if not CLASSES.has(class_id):
		return
	current_class = class_id
	class_changed.emit(class_id)
	SkillManager.apply_class(class_id)
	SaveManager.save_game()

func label_for(class_id: String = "", locale: String = "") -> String:
	var id := class_id if not class_id.is_empty() else current_class
	var def: Dictionary = CLASSES.get(id, {})
	if locale.is_empty():
		locale = LocaleManager.current_locale
	if locale == "ko":
		return str(def.get("name_ko", id))
	return str(def.get("name_en", id))

func icon_for(class_id: String = "") -> String:
	var id := class_id if not class_id.is_empty() else current_class
	return str(CLASSES.get(id, {}).get("icon", "❓"))

func color_for(class_id: String = "") -> Color:
	var id := class_id if not class_id.is_empty() else current_class
	return CLASSES.get(id, {}).get("color", Color(0.7, 0.7, 0.8))

func model_path_for(class_id: String = "") -> String:
	var id := class_id if not class_id.is_empty() else current_class
	return str(CLASSES.get(id, {}).get("model", ""))

func skills_for(class_id: String = "") -> Array:
	var id := class_id if not class_id.is_empty() else current_class
	return CLASSES.get(id, {}).get("skills", [])

func to_save_dict() -> Dictionary:
	return {"class_id": current_class}

func from_save_dict(data: Dictionary) -> void:
	var saved := str(data.get("class_id", "knight"))
	if CLASSES.has(saved):
		current_class = saved
	class_changed.emit(current_class)

func reset() -> void:
	current_class = "knight"
	class_changed.emit(current_class)