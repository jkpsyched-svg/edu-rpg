extends Node

## Combat skills: learn → assign to F1–F5 bar → right-click uses active slot.

signal skill_learned(skill_id: String)
signal bar_changed
signal active_slot_changed(slot: int)

const SLOT_COUNT := 5

const SKILLS := {
	"slash": {
		"name_en": "Slash",
		"name_ko": "베기",
		"icon": "⚔️",
		"type": "melee",
		"damage": 1,
		"range": 2.5,
		"cooldown": 0.45,
		"root_time": 0.0,
	},
	"power_shot": {
		"name_en": "Power Shot",
		"name_ko": "강한 사격",
		"icon": "🏹",
		"type": "ranged",
		"damage": 2,
		"range": 8.0,
		"cooldown": 0.65,
		"root_time": 0.4,
	},
	"whirl": {
		"name_en": "Whirl",
		"name_ko": "회전 베기",
		"icon": "🌀",
		"type": "melee_aoe",
		"damage": 1,
		"range": 3.5,
		"cooldown": 0.9,
		"root_time": 0.0,
	},
	"shield_bash": {
		"name_en": "Shield Bash",
		"name_ko": "방패 강타",
		"icon": "🛡️",
		"type": "melee",
		"damage": 2,
		"range": 2.0,
		"cooldown": 0.8,
		"root_time": 0.0,
	},
	"heal_spark": {
		"name_en": "Heal Spark",
		"name_ko": "치유 스파크",
		"icon": "✨",
		"type": "support",
		"damage": 0,
		"range": 0.0,
		"cooldown": 1.2,
		"root_time": 0.0,
	},
}

const LEARN_TRIGGERS := {
	"slash": "start",
	"power_shot": "start",
	"whirl": "gate:any",
	"shield_bash": "enemy:1",
	"heal_spark": "stars:5",
}

var learned: Array[String] = []
var bar: Array[String] = ["", "", "", "", ""]
var active_slot: int = 0
var _enemy_kills := 0
var _cooldowns: Dictionary = {}
var _initialized := false

func _ready() -> void:
	GameState.stars_changed.connect(_on_stars_changed)
	if not _initialized:
		_bootstrap_new_game()

func _bootstrap_new_game() -> void:
	if not learned.is_empty():
		return
	learn_skill("slash")
	learn_skill("power_shot")
	bar[0] = "slash"
	bar[1] = "power_shot"
	active_slot = 0
	_initialized = true
	bar_changed.emit()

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

func assign_slot(slot: int, skill_id: String) -> void:
	if slot < 0 or slot >= SLOT_COUNT:
		return
	if skill_id.is_empty() or skill_id in learned:
		bar[slot] = skill_id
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
	var damage: int = int(def.get("damage", 1))
	var range_: float = float(def.get("range", 2.5))
	var root_time: float = float(def.get("root_time", 0.0))
	_cooldowns[skill_id] = float(def.get("cooldown", 0.5))
	var result := {
		"ok": true,
		"skill_id": skill_id,
		"type": ctype,
		"root_time": root_time,
		"en": "%s!" % label_for(skill_id, "en"),
		"ko": "%s!" % label_for(skill_id, "ko"),
	}
	match ctype:
		"support":
			result["en"] = "Heal Spark — stay brave!"
			result["ko"] = "치유 스파크 — 힘내요!"
			return result
		"melee_aoe":
			result["hits"] = _damage_enemies_in_range(player, range_, damage)
			return result
		"melee", "ranged":
			var hit := enemy
			if hit == null:
				hit = _nearest_enemy(player, minf(range_, 8.0))
			if hit != null and hit.has_method("take_hit"):
				hit.take_hit(damage)
				result["hits"] = 1
			else:
				result["en"] = "%s — no target in range." % label_for(skill_id, "en")
				result["ko"] = "%s — 범위 안에 적이 없어요." % label_for(skill_id, "ko")
			return result
	return fail

func on_gate_completed(_gate_id: String) -> void:
	_try_learn("whirl")

func on_enemy_defeated() -> void:
	_enemy_kills += 1
	if _enemy_kills >= 1:
		_try_learn("shield_bash")

func _on_stars_changed(_amount: int) -> void:
	if GameState.stars >= 5:
		_try_learn("heal_spark")

func _try_learn(skill_id: String) -> void:
	var rule: String = LEARN_TRIGGERS.get(skill_id, "")
	if rule == "start":
		return
	learn_skill(skill_id)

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
			if node.has_method("take_hit") and node.take_hit(damage):
				hits += 1
			elif node.has_method("take_hit"):
				node.take_hit(damage)
				hits += 1
	return hits

func to_save_dict() -> Dictionary:
	return {
		"learned": learned.duplicate(),
		"bar": bar.duplicate(),
		"active_slot": active_slot,
		"enemy_kills": _enemy_kills,
	}

func from_save_dict(data: Dictionary) -> void:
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
		_bootstrap_new_game()
	bar_changed.emit()

func reset() -> void:
	learned.clear()
	bar = ["", "", "", "", ""]
	active_slot = 0
	_enemy_kills = 0
	_cooldowns.clear()
	_initialized = false
	_bootstrap_new_game()