extends CharacterBody3D

enum WeaponMode { MELEE, RANGED }

const BASE_SPEED := 4.5
const BASE_CROUCH_SPEED := 2.2
const JUMP_VELOCITY := 5.5
const GRAVITY := 18.0
const ATTACK_COOLDOWN := 0.5
const RANGED_ROOT_TIME := 0.4
const INTERACT_RANGE := 4.5
const INTERACT_LAYER := 8
const CombatVFX = preload("res://scripts/combat/combat_vfx.gd")
const CharacterBuilder = preload("res://scripts/player/character_builder.gd")

signal interact_requested(gate_id: String)
signal dialog_requested(npc: Node)
signal portal_requested(region_id: String)
signal attack_feedback(message_en: String, message_ko: String)

var model: Node3D
var anim: AnimationPlayer
var camera: Camera3D
var weapon_mode: WeaponMode = WeaponMode.MELEE

var _attack_cooldown := 0.0
var _ranged_root_timer := 0.0
var _is_crouching := false
var _model_base_y := 0.0
var _model_base_scale := Vector3.ONE

func _ready() -> void:
	add_to_group("player")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.2
	cs.shape = cap
	cs.position.y = 0.7
	add_child(cs)
	_apply_character_visual(CharacterManager.current_class)
	_apply_class_combat_profile(CharacterManager.current_class)
	CharacterManager.class_changed.connect(_on_class_changed)
	camera = Camera3D.new()
	camera.position = Vector3(0, 7.0, 6.0)
	camera.rotation_degrees = Vector3(-48, 0, 0)
	camera.current = true
	add_child(camera)

func _on_class_changed(class_id: String) -> void:
	_apply_character_visual(class_id)
	_apply_class_combat_profile(class_id)

func _apply_class_combat_profile(class_id: String) -> void:
	var style := CharacterManager.combat_style(class_id)
	if style in ["ranged", "magic", "summon", "breath"]:
		weapon_mode = WeaponMode.RANGED
	else:
		weapon_mode = WeaponMode.MELEE

func _apply_character_visual(class_id: String) -> void:
	if model != null:
		model.queue_free()
		model = null
		anim = null
	model = CharacterBuilder.build(class_id)
	model.position.y = 0.0
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	if anim == null:
		for child in model.get_children():
			anim = child.find_child("AnimationPlayer", true, false)
			if anim != null:
				break
	_model_base_y = model.position.y
	_model_base_scale = model.scale

func _move_speed() -> float:
	return BASE_SPEED * CharacterManager.speed_mult()

func _crouch_speed() -> float:
	return BASE_CROUCH_SPEED * CharacterManager.speed_mult()

func _attack_damage() -> int:
	return maxi(1, int(round(CharacterManager.power_mult())))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_left_click(mb.position)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			_do_skill()
	_handle_skill_slots(event)

func _physics_process(delta: float) -> void:
	SkillManager.tick_cooldowns(delta)
	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta
	if _ranged_root_timer > 0.0:
		_ranged_root_timer -= delta

	if Input.is_action_just_pressed("interact"):
		_try_nearest_interact()

	_is_crouching = Input.is_action_pressed("crouch")
	_apply_crouch_pose()

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	if Input.is_action_just_pressed("weapon_switch"):
		weapon_mode = WeaponMode.RANGED if weapon_mode == WeaponMode.MELEE else WeaponMode.MELEE
		var en := "Ranged (Shift = shoot)" if weapon_mode == WeaponMode.RANGED else "Melee (Shift = slash)"
		var ko := "원거리 (Shift = 사격)" if weapon_mode == WeaponMode.RANGED else "근거리 (Shift = 베기)"
		attack_feedback.emit(en, ko)

	if Input.is_action_just_pressed("attack") and _attack_cooldown <= 0.0:
		_do_attack(_mouse_world_target())

	var rooted := _ranged_root_timer > 0.0
	if not rooted:
		var dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var speed := _crouch_speed() if _is_crouching else _move_speed()
		velocity.x = dir.x * speed
		velocity.z = dir.y * speed
		if dir.length() > 0.05:
			if model:
				model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.y), 0.2)
			_play("Walking_A" if anim != null and anim.has_animation("Walking_A") else "Walk")
		else:
			_play("Idle")
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_play("Idle")

	move_and_slide()

func _apply_crouch_pose() -> void:
	if model == null:
		return
	if _is_crouching:
		model.position.y = _model_base_y * 0.55
		model.scale = _model_base_scale * Vector3(1.0, 0.72, 1.0)
	else:
		model.position.y = _model_base_y
		model.scale = _model_base_scale

func _handle_left_click(screen_pos: Vector2) -> void:
	var hit := _interact_raycast(screen_pos)
	if not hit.is_empty():
		var gate_id := _meta_from_hit(hit, "gate_id")
		if gate_id != "":
			interact_requested.emit(gate_id)
			return
		var npc := _npc_from_hit(hit)
		if npc != null:
			dialog_requested.emit(npc)
			return
		var region_id := _meta_from_hit(hit, "region")
		if region_id != "":
			portal_requested.emit(region_id)
			return
		var enemy := _enemy_from_hit(hit)
		if enemy != null:
			_face_toward(enemy.global_position)
			_do_attack(enemy.global_position, enemy)
			return
	_try_nearest_interact()

func _try_nearest_interact() -> void:
	var npc := _nearest_npc(INTERACT_RANGE)
	if npc != null:
		dialog_requested.emit(npc)
		return
	_try_nearest_gate_interact()

func _handle_skill_slots(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	const SLOT_ACTIONS := [
		"skill_slot_1", "skill_slot_2", "skill_slot_3", "skill_slot_4", "skill_slot_5",
	]
	for i in SLOT_ACTIONS.size():
		if not key.is_action(SLOT_ACTIONS[i]):
			continue
		if key.shift_pressed:
			SkillManager.cycle_slot_assignment(i)
			var sid: String = SkillManager.bar[i]
			if not sid.is_empty():
				attack_feedback.emit(
					"F%d = %s" % [i + 1, SkillManager.label_for(sid, "en")],
					"F%d = %s" % [i + 1, SkillManager.label_for(sid, "ko")],
				)
		else:
			SkillManager.set_active_slot(i)
			var active: String = SkillManager.get_active_skill_id()
			if not active.is_empty():
				attack_feedback.emit(
					"Ready: %s (right-click)" % SkillManager.label_for(active, "en"),
					"준비: %s (우클릭)" % SkillManager.label_for(active, "ko"),
				)
		break

func _do_skill() -> void:
	var mouse := get_viewport().get_mouse_position()
	var hit := _interact_raycast(mouse)
	var enemy: Node = null
	if not hit.is_empty():
		enemy = _enemy_from_hit(hit)
	var target_pos := _mouse_world_target()
	var result: Dictionary = SkillManager.use_active_skill(self, target_pos, enemy)
	var en: String = result.get("en", "No skill.")
	var ko: String = result.get("ko", "스킬 없음.")
	attack_feedback.emit(en, ko)
	if not result.get("ok", false):
		return
	_face_toward(target_pos)
	var root_time: float = float(result.get("root_time", 0.0))
	if root_time > 0.0:
		_ranged_root_timer = root_time
	var skill_id: String = str(result.get("skill_id", ""))
	var ctype: String = str(SkillManager.SKILLS.get(skill_id, {}).get("type", "melee"))
	if ctype in ["melee", "melee_aoe", "summon", "summon_aoe"]:
		_play("Hit_A" if anim != null and anim.has_animation("Hit_A") else "Idle")
	elif ctype == "ranged":
		_play("Idle")
	else:
		_play("Idle")

func _do_attack(target_pos: Vector3, enemy: Node = null) -> void:
	_attack_cooldown = ATTACK_COOLDOWN
	_face_toward(target_pos)
	var cls := CharacterManager.current_class
	var vfx := "slash_arc"
	var color := CharacterManager.accent_for(cls)
	if weapon_mode == WeaponMode.RANGED or cls == "elf":
		vfx = "arrow"
		_ranged_root_timer = RANGED_ROOT_TIME
		_play("Idle")
		attack_feedback.emit("Shot!", "사격!")
	else:
		_play("Hit_A" if anim != null and anim.has_animation("Hit_A") else "Idle")
		attack_feedback.emit("Slash!", "베기!")
	var world := get_parent()
	if world is Node3D:
		CombatVFX.spawn(world, vfx, global_position, target_pos, color)
	var dmg := _attack_damage()
	if enemy != null and enemy.has_method("take_hit"):
		enemy.take_hit(dmg)
	elif enemy == null:
		var hit_enemy := _enemy_in_range(target_pos, 2.5 * CharacterManager.reach_mult())
		if hit_enemy != null and hit_enemy.has_method("take_hit"):
			hit_enemy.take_hit(dmg)

func _try_nearest_gate_interact() -> void:
	var best_id := ""
	var best_dist := INTERACT_RANGE
	for node in get_tree().get_nodes_in_group("interactable_gate"):
		if not node is Node3D:
			continue
		var gate_id: String = str(node.get_meta("gate_id", ""))
		if gate_id.is_empty():
			continue
		var dist: float = global_position.distance_to((node as Node3D).global_position)
		if dist < best_dist:
			best_dist = dist
			best_id = gate_id
	if not best_id.is_empty():
		interact_requested.emit(best_id)

func _nearest_npc(radius: float) -> Node:
	var best: Node = null
	var best_dist := radius
	for node in get_tree().get_nodes_in_group("dialog_npc"):
		if not node is Node3D:
			continue
		var dist: float = global_position.distance_to((node as Node3D).global_position)
		if dist < best_dist:
			best_dist = dist
			best = node
	return best

func _interact_raycast(screen_pos: Vector2) -> Dictionary:
	if camera == null:
		return {}
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 80.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = INTERACT_LAYER
	return get_world_3d().direct_space_state.intersect_ray(query)

func _raycast(screen_pos: Vector2) -> Dictionary:
	if camera == null:
		return {}
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 80.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	return get_world_3d().direct_space_state.intersect_ray(query)

func _meta_from_hit(hit: Dictionary, key: String) -> String:
	var node: Node = hit.get("collider")
	while node != null:
		if node.has_meta(key):
			return str(node.get_meta(key))
		node = node.get_parent()
	return ""

func _npc_from_hit(hit: Dictionary) -> Node:
	var node: Node = hit.get("collider")
	while node != null:
		if node.is_in_group("dialog_npc"):
			return node
		node = node.get_parent()
	return null

func _enemy_from_hit(hit: Dictionary) -> Node:
	var node: Node = hit.get("collider")
	while node != null:
		if node.is_in_group("enemy"):
			return node
		node = node.get_parent()
	return null

func _enemy_in_range(world_pos: Vector3, radius: float) -> Node:
	var best: Node = null
	var best_dist := radius
	for node in get_tree().get_nodes_in_group("enemy"):
		if not node is Node3D:
			continue
		var dist: float = global_position.distance_to((node as Node3D).global_position)
		if dist < best_dist:
			best_dist = dist
			best = node
	return best

func _mouse_world_target() -> Vector3:
	var mouse := get_viewport().get_mouse_position()
	var hit := _raycast(mouse)
	if hit.is_empty():
		return global_position + -camera.global_transform.basis.z * 2.0
	return hit.position

func _face_toward(world_pos: Vector3) -> void:
	if model == null:
		return
	var flat := Vector3(world_pos.x - global_position.x, 0.0, world_pos.z - global_position.z)
	if flat.length() > 0.05:
		model.rotation.y = atan2(flat.x, flat.z)

func _play(name_: String) -> void:
	if anim != null and anim.has_animation(name_) and anim.current_animation != name_:
		anim.play(name_, 0.15)

func get_weapon_label() -> String:
	return "Ranged" if weapon_mode == WeaponMode.RANGED else "Melee"