extends Node

## Seven playable classes — visuals, build stats, and skill loadouts.

signal class_changed(class_id: String)

const CLASS_IDS: Array[String] = [
	"knight", "wizard", "elf", "dwarf", "summoner", "dragon", "beast",
]

const CLASSES := {
	"knight": {
		"name_en": "Knight", "name_ko": "나이트", "icon": "⚔️",
		"role_en": "Tank", "role_ko": "탱커",
		"tagline_en": "Heavy armor · shield skills · front-line fighter",
		"tagline_ko": "중갑 · 방패 스킬 · 최전방 싸움꾼",
		"color": Color(0.55, 0.62, 0.82), "accent": Color(0.78, 0.82, 0.95),
		"body_scale": Vector3(1.0, 1.0, 1.0),
		"model": "res://assets/kaykit/shipped/Knight.glb",
		"speed": 0.95, "power": 1.15, "defense": 1.25, "reach": 0.9,
		"style": "melee",
		"skills": ["k_slash", "k_shield", "k_charge", "k_whirl", "k_rally"],
	},
	"wizard": {
		"name_en": "Wizard", "name_ko": "마법사", "icon": "🧙",
		"role_en": "Caster", "role_ko": "마법사",
		"tagline_en": "Fire · ice · lightning — long-range burst",
		"tagline_ko": "화염·얼음·번개 — 원거리 폭딜",
		"color": Color(0.55, 0.42, 0.92), "accent": Color(0.75, 0.55, 1.0),
		"body_scale": Vector3(0.92, 1.05, 0.92),
		"model": "",
		"speed": 0.9, "power": 1.25, "defense": 0.85, "reach": 1.35,
		"style": "magic",
		"skills": ["w_fireball", "w_ice", "w_lightning", "w_arcane", "w_blink"],
	},
	"elf": {
		"name_en": "Elf", "name_ko": "엘프", "icon": "🏹",
		"role_en": "Ranger", "role_ko": "궁수",
		"tagline_en": "Swift bow · piercing shots · arrow rain",
		"tagline_ko": "빠른 활 · 관통 사격 · 화살 비",
		"color": Color(0.42, 0.78, 0.55), "accent": Color(0.62, 0.92, 0.68),
		"body_scale": Vector3(0.88, 1.08, 0.88),
		"model": "",
		"speed": 1.15, "power": 1.0, "defense": 0.9, "reach": 1.4,
		"style": "ranged",
		"skills": ["e_arrow", "e_pierce", "e_rain", "e_nature", "e_eagle"],
	},
	"dwarf": {
		"name_en": "Dwarf", "name_ko": "드워프", "icon": "⛏️",
		"role_en": "Bruiser", "role_ko": "브루저",
		"tagline_en": "Hammer smash · earthquake · stone skin",
		"tagline_ko": "망치 강타 · 지진 · 돌 가죽",
		"color": Color(0.72, 0.52, 0.35), "accent": Color(0.88, 0.68, 0.42),
		"body_scale": Vector3(1.15, 0.82, 1.1),
		"model": "",
		"speed": 0.85, "power": 1.2, "defense": 1.2, "reach": 0.85,
		"style": "melee",
		"skills": ["d_hammer", "d_stone", "d_quake", "d_forge", "d_rush"],
	},
	"summoner": {
		"name_en": "Summoner", "name_ko": "서모너", "icon": "🔮",
		"role_en": "Summoner", "role_ko": "소환사",
		"tagline_en": "Wolf & spirit pets · soul bolts · heal familiar",
		"tagline_ko": "늑대·정령 소환 · 영혼탄 · 펫 치유",
		"color": Color(0.62, 0.48, 0.88), "accent": Color(0.82, 0.62, 1.0),
		"body_scale": Vector3(0.95, 1.0, 0.95),
		"model": "",
		"speed": 0.92, "power": 1.1, "defense": 0.95, "reach": 1.15,
		"style": "summon",
		"skills": ["s_wolf", "s_spirit", "s_soul", "s_heal", "s_mega"],
	},
	"dragon": {
		"name_en": "Dragon", "name_ko": "드래곤", "icon": "🐉",
		"role_en": "Dragon", "role_ko": "드래곤",
		"tagline_en": "Flame breath · wing slash · scale guard",
		"tagline_ko": "화염 숨결 · 날개 베기 · 비늘 방어",
		"color": Color(0.88, 0.38, 0.28), "accent": Color(1.0, 0.55, 0.22),
		"body_scale": Vector3(1.18, 1.1, 1.22),
		"model": "",
		"speed": 0.88, "power": 1.3, "defense": 1.15, "reach": 1.2,
		"style": "breath",
		"skills": ["dr_breath", "dr_wing", "dr_roar", "dr_fire", "dr_scale"],
	},
	"beast": {
		"name_en": "Beast", "name_ko": "야수", "icon": "🐺",
		"role_en": "Berserker", "role_ko": "광전사",
		"tagline_en": "Claw fury · pounce · primal rage",
		"tagline_ko": "발톱 난무 · 습격 · 야성 분노",
		"color": Color(0.58, 0.48, 0.38), "accent": Color(0.78, 0.62, 0.45),
		"body_scale": Vector3(1.08, 0.92, 1.12),
		"model": "",
		"speed": 1.2, "power": 1.18, "defense": 0.88, "reach": 0.95,
		"style": "melee",
		"skills": ["b_claw", "b_pounce", "b_howl", "b_bite", "b_rage"],
	},
}

var current_class: String = "knight"

func _ready() -> void:
	if not CLASS_IDS.has(current_class):
		current_class = "knight"

func get_def(class_id: String = "") -> Dictionary:
	var id := class_id if not class_id.is_empty() else current_class
	return CLASSES.get(id, {})

func set_class(class_id: String) -> void:
	if not CLASSES.has(class_id):
		return
	current_class = class_id
	class_changed.emit(class_id)
	SkillManager.apply_class(class_id)
	SaveManager.save_game()

func label_for(class_id: String = "", locale: String = "") -> String:
	var def := get_def(class_id)
	if locale.is_empty():
		locale = LocaleManager.current_locale
	if locale == "ko":
		return str(def.get("name_ko", class_id))
	return str(def.get("name_en", class_id))

func role_for(class_id: String = "", locale: String = "") -> String:
	var def := get_def(class_id)
	if locale.is_empty():
		locale = LocaleManager.current_locale
	if locale == "ko":
		return str(def.get("role_ko", ""))
	return str(def.get("role_en", ""))

func tagline_for(class_id: String = "", locale: String = "") -> String:
	var def := get_def(class_id)
	if locale.is_empty():
		locale = LocaleManager.current_locale
	if locale == "ko":
		return str(def.get("tagline_ko", ""))
	return str(def.get("tagline_en", ""))

func icon_for(class_id: String = "") -> String:
	return str(get_def(class_id).get("icon", "❓"))

func color_for(class_id: String = "") -> Color:
	return get_def(class_id).get("color", Color(0.7, 0.7, 0.8))

func accent_for(class_id: String = "") -> Color:
	return get_def(class_id).get("accent", color_for(class_id))

func model_path_for(class_id: String = "") -> String:
	return str(get_def(class_id).get("model", ""))

func skills_for(class_id: String = "") -> Array:
	return get_def(class_id).get("skills", [])

func speed_mult(class_id: String = "") -> float:
	return float(get_def(class_id).get("speed", 1.0))

func power_mult(class_id: String = "") -> float:
	return float(get_def(class_id).get("power", 1.0))

func defense_mult(class_id: String = "") -> float:
	return float(get_def(class_id).get("defense", 1.0))

func reach_mult(class_id: String = "") -> float:
	return float(get_def(class_id).get("reach", 1.0))

func combat_style(class_id: String = "") -> String:
	return str(get_def(class_id).get("style", "melee"))

func build_summary(class_id: String = "", locale: String = "") -> String:
	var def := get_def(class_id)
	if locale.is_empty():
		locale = LocaleManager.current_locale
	var spd := int(float(def.get("speed", 1.0)) * 100)
	var pwr := int(float(def.get("power", 1.0)) * 100)
	var defn := int(float(def.get("defense", 1.0)) * 100)
	if locale == "ko":
		return "속도 %d%% · 공격 %d%% · 방어 %d%%" % [spd, pwr, defn]
	return "SPD %d%% · PWR %d%% · DEF %d%%" % [spd, pwr, defn]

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