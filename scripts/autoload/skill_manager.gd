extends Node

## Class-based combat skills — F1–F5 bar, right-click to cast with VFX.

signal skill_learned(skill_id: String)
signal bar_changed
signal active_slot_changed(slot: int)

const SLOT_COUNT := 5
const CombatVFX = preload("res://scripts/combat/combat_vfx.gd")

const SKILLS := {
	# Knight
	"k_slash": {"name_en": "Slash", "name_ko": "베기", "icon": "⚔️", "class": "knight", "type": "melee", "damage": 1, "range": 2.5, "cooldown": 0.4, "root_time": 0.0, "vfx": "slash_arc", "color": Color(0.7, 0.75, 0.95)},
	"k_shield": {"name_en": "Shield Bash", "name_ko": "방패 강타", "icon": "🛡️", "class": "knight", "type": "melee", "damage": 2, "range": 2.0, "cooldown": 0.75, "root_time": 0.0, "vfx": "shield_pulse", "color": Color(0.55, 0.65, 0.9)},
	"k_charge": {"name_en": "Charge", "name_ko": "돌진", "icon": "💨", "class": "knight", "type": "melee", "damage": 2, "range": 3.0, "cooldown": 0.85, "root_time": 0.0, "vfx": "charge", "color": Color(0.75, 0.8, 1.0)},
	"k_whirl": {"name_en": "Whirl", "name_ko": "회전 베기", "icon": "🌀", "class": "knight", "type": "melee_aoe", "damage": 1, "range": 3.5, "cooldown": 0.9, "root_time": 0.0, "vfx": "slash_arc", "color": Color(0.65, 0.7, 0.95)},
	"k_rally": {"name_en": "Rally", "name_ko": "사기 진작", "icon": "📯", "class": "knight", "type": "support", "damage": 0, "range": 0.0, "cooldown": 1.0, "root_time": 0.0, "vfx": "rally", "color": Color(0.95, 0.85, 0.45)},
	# Wizard
	"w_fireball": {"name_en": "Fireball", "name_ko": "파이어볼", "icon": "🔥", "class": "wizard", "type": "ranged", "damage": 2, "range": 9.0, "cooldown": 0.55, "root_time": 0.35, "vfx": "fireball", "color": Color(1.0, 0.45, 0.15)},
	"w_ice": {"name_en": "Ice Lance", "name_ko": "얼음 창", "icon": "❄️", "class": "wizard", "type": "ranged", "damage": 2, "range": 8.0, "cooldown": 0.6, "root_time": 0.35, "vfx": "ice_lance", "color": Color(0.55, 0.85, 1.0)},
	"w_lightning": {"name_en": "Lightning", "name_ko": "번개", "icon": "⚡", "class": "wizard", "type": "ranged", "damage": 3, "range": 8.5, "cooldown": 0.9, "root_time": 0.4, "vfx": "lightning", "color": Color(0.85, 0.9, 1.0)},
	"w_arcane": {"name_en": "Arcane Shield", "name_ko": "비전 방패", "icon": "🔮", "class": "wizard", "type": "support", "damage": 0, "range": 0.0, "cooldown": 1.1, "root_time": 0.0, "vfx": "arcane_shield", "color": Color(0.65, 0.45, 0.95)},
	"w_blink": {"name_en": "Blink", "name_ko": "순간이동", "icon": "✨", "class": "wizard", "type": "support", "damage": 0, "range": 0.0, "cooldown": 1.4, "root_time": 0.0, "vfx": "heal_burst", "color": Color(0.75, 0.55, 1.0)},
	# Elf
	"e_arrow": {"name_en": "Arrow Shot", "name_ko": "활 사격", "icon": "🏹", "class": "elf", "type": "ranged", "damage": 1, "range": 9.0, "cooldown": 0.4, "root_time": 0.3, "vfx": "arrow", "color": Color(0.45, 0.85, 0.55)},
	"e_pierce": {"name_en": "Piercing Shot", "name_ko": "관통 화살", "icon": "🎯", "class": "elf", "type": "ranged", "damage": 2, "range": 9.5, "cooldown": 0.65, "root_time": 0.35, "vfx": "pierce_arrow", "color": Color(0.35, 0.75, 0.45)},
	"e_rain": {"name_en": "Arrow Rain", "name_ko": "화살 비", "icon": "🌧️", "class": "elf", "type": "melee_aoe", "damage": 1, "range": 4.0, "cooldown": 1.0, "root_time": 0.4, "vfx": "arrow_rain", "color": Color(0.55, 0.9, 0.65)},
	"e_nature": {"name_en": "Nature Heal", "name_ko": "자연 치유", "icon": "🌿", "class": "elf", "type": "support", "damage": 0, "range": 0.0, "cooldown": 1.2, "root_time": 0.0, "vfx": "nature_heal", "color": Color(0.45, 0.92, 0.55)},
	"e_eagle": {"name_en": "Eagle Eye", "name_ko": "독수리 눈", "icon": "🦅", "class": "elf", "type": "support", "damage": 0, "range": 0.0, "cooldown": 0.8, "root_time": 0.0, "vfx": "heal_burst", "color": Color(0.75, 0.9, 0.95)},
	# Dwarf
	"d_hammer": {"name_en": "Hammer Smash", "name_ko": "망치 강타", "icon": "🔨", "class": "dwarf", "type": "melee", "damage": 2, "range": 2.2, "cooldown": 0.7, "root_time": 0.0, "vfx": "hammer", "color": Color(0.82, 0.55, 0.32)},
	"d_stone": {"name_en": "Stone Skin", "name_ko": "돌 가죽", "icon": "🪨", "class": "dwarf", "type": "support", "damage": 0, "range": 0.0, "cooldown": 1.0, "root_time": 0.0, "vfx": "stone_skin", "color": Color(0.62, 0.52, 0.42)},
	"d_quake": {"name_en": "Earthquake", "name_ko": "지진", "icon": "🌋", "class": "dwarf", "type": "melee_aoe", "damage": 2, "range": 4.0, "cooldown": 1.1, "root_time": 0.0, "vfx": "quake", "color": Color(0.72, 0.48, 0.28)},
	"d_forge": {"name_en": "Forge Spark", "name_ko": "대장간 불꽃", "icon": "🔥", "class": "dwarf", "type": "ranged", "damage": 2, "range": 6.0, "cooldown": 0.65, "root_time": 0.3, "vfx": "forge_spark", "color": Color(1.0, 0.55, 0.2)},
	"d_rush": {"name_en": "Pickaxe Rush", "name_ko": "곡괭이 돌진", "icon": "⛏️", "class": "dwarf", "type": "melee", "damage": 2, "range": 2.8, "cooldown": 0.8, "root_time": 0.0, "vfx": "charge", "color": Color(0.85, 0.62, 0.35)},
	# Summoner
	"s_wolf": {"name_en": "Summon Wolf", "name_ko": "늑대 소환", "icon": "🐺", "class": "summoner", "type": "summon", "damage": 2, "range": 5.0, "cooldown": 0.9, "root_time": 0.45, "vfx": "summon_wolf", "color": Color(0.55, 0.48, 0.82)},
	"s_spirit": {"name_en": "Summon Spirit", "name_ko": "정령 소환", "icon": "👻", "class": "summoner", "type": "summon", "damage": 1, "range": 5.5, "cooldown": 0.75, "root_time": 0.4, "vfx": "summon_spirit", "color": Color(0.72, 0.62, 0.95)},
	"s_soul": {"name_en": "Soul Bolt", "name_ko": "영혼 화살", "icon": "💜", "class": "summoner", "type": "ranged", "damage": 2, "range": 8.0, "cooldown": 0.55, "root_time": 0.35, "vfx": "soul_bolt", "color": Color(0.75, 0.45, 0.92)},
	"s_heal": {"name_en": "Heal Familiar", "name_ko": "펫 치유", "icon": "💚", "class": "summoner", "type": "support", "damage": 0, "range": 0.0, "cooldown": 1.2, "root_time": 0.0, "vfx": "heal_burst", "color": Color(0.45, 0.92, 0.65)},
	"s_mega": {"name_en": "Mega Summon", "name_ko": "대소환", "icon": "🌟", "class": "summoner", "type": "summon_aoe", "damage": 3, "range": 4.5, "cooldown": 1.4, "root_time": 0.5, "vfx": "mega_summon", "color": Color(0.85, 0.55, 1.0)},
	# Dragon
	"dr_breath": {"name_en": "Flame Breath", "name_ko": "화염 숨결", "icon": "🔥", "class": "dragon", "type": "melee_aoe", "damage": 2, "range": 4.5, "cooldown": 0.85, "root_time": 0.35, "vfx": "breath_cone", "color": Color(1.0, 0.35, 0.12)},
	"dr_wing": {"name_en": "Wing Slash", "name_ko": "날개 베기", "icon": "🪽", "class": "dragon", "type": "melee", "damage": 2, "range": 2.8, "cooldown": 0.6, "root_time": 0.0, "vfx": "wing_slash", "color": Color(0.95, 0.55, 0.35)},
	"dr_roar": {"name_en": "Dragon Roar", "name_ko": "용의 포효", "icon": "📢", "class": "dragon", "type": "melee_aoe", "damage": 1, "range": 3.5, "cooldown": 0.9, "root_time": 0.0, "vfx": "roar", "color": Color(0.92, 0.42, 0.25)},
	"dr_fire": {"name_en": "Fireball", "name_ko": "화염구", "icon": "☄️", "class": "dragon", "type": "ranged", "damage": 2, "range": 8.5, "cooldown": 0.55, "root_time": 0.35, "vfx": "fireball", "color": Color(1.0, 0.42, 0.15)},
	"dr_scale": {"name_en": "Scale Guard", "name_ko": "비늘 방어", "icon": "🛡️", "class": "dragon", "type": "support", "damage": 0, "range": 0.0, "cooldown": 1.0, "root_time": 0.0, "vfx": "scale_guard", "color": Color(0.88, 0.45, 0.28)},
	# Beast
	"b_claw": {"name_en": "Claw Fury", "name_ko": "발톱 난무", "icon": "🐾", "class": "beast", "type": "melee", "damage": 2, "range": 2.3, "cooldown": 0.45, "root_time": 0.0, "vfx": "claw_swipe", "color": Color(0.72, 0.55, 0.38)},
	"b_pounce": {"name_en": "Pounce", "name_ko": "습격", "icon": "🦘", "class": "beast", "type": "melee", "damage": 2, "range": 3.2, "cooldown": 0.75, "root_time": 0.0, "vfx": "charge", "color": Color(0.68, 0.48, 0.32)},
	"b_howl": {"name_en": "Howl", "name_ko": "울부짖음", "icon": "🌙", "class": "beast", "type": "melee_aoe", "damage": 1, "range": 3.8, "cooldown": 0.85, "root_time": 0.0, "vfx": "howl", "color": Color(0.58, 0.52, 0.72)},
	"b_bite": {"name_en": "Savage Bite", "name_ko": "사나운 물기", "icon": "🦷", "class": "beast", "type": "melee", "damage": 3, "range": 2.0, "cooldown": 0.9, "root_time": 0.0, "vfx": "claw_swipe", "color": Color(0.82, 0.42, 0.32)},
	"b_rage": {"name_en": "Primal Rage", "name_ko": "야성 분노", "icon": "💢", "class": "beast", "type": "melee_aoe", "damage": 2, "range": 3.2, "cooldown": 1.1, "root_time": 0.0, "vfx": "claw_swipe", "color": Color(0.95, 0.35, 0.25)},
}

var learned: Array[String] = []
var bar: Array[String] = ["", "", "", "", ""]
var active_slot: int = 0
var _enemy_kills := 0
var _cooldowns: Dictionary = {}
var _initialized := false

func _ready() -> void:
	GameState.stars_changed.connect(_on_stars_changed)
	CharacterManager.class_changed.connect(_on_class_changed)
	if not _initialized:
		apply_class(CharacterManager.current_class)

func apply_class(class_id: String) -> void:
	learned.clear()
	bar = ["", "", "", "", ""]
	var skills: Array = CharacterManager.skills_for(class_id)
	for i in mini(skills.size(), SLOT_COUNT):
		var sid: String = str(skills[i])
		if SKILLS.has(sid):
			learned.append(sid)
			bar[i] = sid
	active_slot = 0
	_initialized = true
	bar_changed.emit()

func _on_class_changed(_class_id: String) -> void:
	apply_class(CharacterManager.current_class)

func label_for(skill_id: String, locale: String = "") -> String:
	if skill_id.is_empty():
		return "—"
	var def: Dictionary = SKILLS.get(skill_id, {})
	if locale.is_empty():
		locale = LocaleManager.current_locale
	if locale == "ko":
		return str(def.get("name_ko", skill_id))
	return str(def.get("name_en", skill_id))

func icon_for(skill_id: String) -> String:
	return str(SKILLS.get(skill_id, {}).get("icon", "❓"))

func vfx_for(skill_id: String) -> String:
	return str(SKILLS.get(skill_id, {}).get("vfx", ""))

func color_for(skill_id: String) -> Color:
	return SKILLS.get(skill_id, {}).get("color", Color.WHITE)

func is_learned(skill_id: String) -> bool:
	return skill_id in learned

func learn_skill(skill_id: String) -> bool:
	if not SKILLS.has(skill_id) or skill_id in learned:
		return false
	learned.append(skill_id)
	skill_learned.emit(skill_id)
	_auto_fill_empty_slot(skill_id)
	bar_changed.emit()
	SaveManager.save_game()
	return true

func _auto_fill_empty_slot(skill_id: String) -> void:
	for i in SLOT_COUNT:
		if bar[i].is_empty():
			bar[i] = skill_id
			return

func set_active_slot(slot: int) -> void:
	if slot < 0 or slot >= SLOT_COUNT:
		return
	active_slot = slot
	active_slot_changed.emit(slot)
	bar_changed.emit()

func cycle_slot_assignment(slot: int) -> void:
	if slot < 0 or slot >= SLOT_COUNT or learned.is_empty():
		return
	var current := bar[slot]
	var idx := learned.find(current)
	if idx < 0:
		bar[slot] = learned[0]
	else:
		bar[slot] = learned[(idx + 1) % learned.size()]
	bar_changed.emit()
	SaveManager.save_game()

func get_active_skill_id() -> String:
	return bar[active_slot] if active_slot >= 0 and active_slot < SLOT_COUNT else ""

func can_use(skill_id: String) -> bool:
	if skill_id.is_empty() or not is_learned(skill_id):
		return false
	return float(_cooldowns.get(skill_id, 0.0)) <= 0.0

func tick_cooldowns(delta: float) -> void:
	for key in _cooldowns.keys():
		_cooldowns[key] = maxf(0.0, float(_cooldowns[key]) - delta)

func use_active_skill(player: Node3D, target_pos: Vector3, enemy: Node = null) -> Dictionary:
	return use_skill(get_active_skill_id(), player, target_pos, enemy)

func use_skill(skill_id: String, player: Node3D, target_pos: Vector3, enemy: Node = null) -> Dictionary:
	var fail := {"ok": false, "en": "No skill ready.", "ko": "스킬이 없어요."}
	if not can_use(skill_id):
		if skill_id.is_empty():
			return fail
		return {"ok": false, "en": "Skill cooling down.", "ko": "스킬 쿨다운 중이에요."}
	var def: Dictionary = SKILLS.get(skill_id, {})
	if def.is_empty():
		return fail
	var ctype: String = def.get("type", "melee")
	var damage: int = maxi(1, int(round(int(def.get("damage", 1)) * CharacterManager.power_mult())))
	var range_: float = float(def.get("range", 2.5)) * CharacterManager.reach_mult()
	var root_time: float = float(def.get("root_time", 0.0))
	_cooldowns[skill_id] = float(def.get("cooldown", 0.5))
	var vfx: String = str(def.get("vfx", ""))
	var color: Color = def.get("color", CharacterManager.accent_for())
	var result := {
		"ok": true,
		"skill_id": skill_id,
		"type": ctype,
		"root_time": root_time,
		"vfx": vfx,
		"color": color,
		"en": "%s!" % label_for(skill_id, "en"),
		"ko": "%s!" % label_for(skill_id, "ko"),
	}
	var world := player.get_parent()
	if world is Node3D:
		CombatVFX.spawn(world, vfx, player.global_position, target_pos, color)
	match ctype:
		"support":
			return result
		"summon", "summon_aoe", "melee_aoe":
			result["hits"] = _damage_enemies_in_range(player, range_, damage)
			return result
		"melee", "ranged":
			var hit := enemy
			if hit == null:
				hit = _nearest_enemy(player, minf(range_, 9.0))
			if hit != null and hit.has_method("take_hit"):
				hit.take_hit(damage)
				result["hits"] = 1
			else:
				result["en"] = "%s — no target in range." % label_for(skill_id, "en")
				result["ko"] = "%s — 범위 안에 적이 없어요." % label_for(skill_id, "ko")
			return result
	return fail

func on_gate_completed(_gate_id: String) -> void:
	pass

func on_enemy_defeated() -> void:
	_enemy_kills += 1

func _on_stars_changed(_amount: int) -> void:
	pass

func _nearest_enemy(player: Node3D, radius: float) -> Node:
	var best: Node = null
	var best_dist := radius
	for node in player.get_tree().get_nodes_in_group("enemy"):
		if not node is Node3D:
			continue
		var dist: float = player.global_position.distance_to((node as Node3D).global_position)
		if dist < best_dist:
			best_dist = dist
			best = node
	return best

func _damage_enemies_in_range(player: Node3D, radius: float, damage: int) -> int:
	var hits := 0
	for node in player.get_tree().get_nodes_in_group("enemy"):
		if not node is Node3D:
			continue
		if player.global_position.distance_to((node as Node3D).global_position) <= radius:
			if node.has_method("take_hit"):
				node.take_hit(damage)
				hits += 1
	return hits

func to_save_dict() -> Dictionary:
	return {
		"learned": learned.duplicate(),
		"bar": bar.duplicate(),
		"active_slot": active_slot,
		"enemy_kills": _enemy_kills,
		"class_id": CharacterManager.current_class,
	}

func from_save_dict(data: Dictionary) -> void:
	if data.has("class_id"):
		CharacterManager.from_save_dict({"class_id": data["class_id"]})
	learned.clear()
	for s in data.get("learned", []):
		learned.append(str(s))
	var saved_bar: Array = data.get("bar", [])
	bar = ["", "", "", "", ""]
	for i in mini(saved_bar.size(), SLOT_COUNT):
		bar[i] = str(saved_bar[i])
	active_slot = clampi(int(data.get("active_slot", 0)), 0, SLOT_COUNT - 1)
	_enemy_kills = int(data.get("enemy_kills", 0))
	_initialized = true
	if learned.is_empty():
		apply_class(CharacterManager.current_class)
	bar_changed.emit()

func reset() -> void:
	learned.clear()
	bar = ["", "", "", "", ""]
	active_slot = 0
	_enemy_kills = 0
	_cooldowns.clear()
	_initialized = false
	apply_class(CharacterManager.current_class)