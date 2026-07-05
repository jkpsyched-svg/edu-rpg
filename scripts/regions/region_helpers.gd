class_name RegionHelpers
extends RefCounted

static func setup_sky_light(parent: Node3D, sky: Color, sun_tilt := Vector3(-50, -35, 0)) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_tilt
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	parent.add_child(sun)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = sky.lightened(0.25)
	env.ambient_light_energy = 0.7
	env_node.environment = env
	parent.add_child(env_node)

static func mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m

static func add_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(color)
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.position = pos
		sb.add_child(cs)
		parent.add_child(sb)
	return mi

static func add_prop_glb(parent: Node3D, path: String, pos: Vector3, scale := Vector3.ONE, rot_y := 0.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var scene: PackedScene = load(path)
	var inst := scene.instantiate()
	inst.position = pos
	inst.scale = scale
	inst.rotation.y = rot_y
	parent.add_child(inst)
	return inst

static func add_gate_trigger(
	parent: Node3D,
	gate_id: String,
	pos: Vector3,
	label: String,
	color: Color,
	on_interact: Callable
) -> Area3D:
	var mesh_pos := pos + Vector3(0, 0.8, 0)
	add_box(parent, mesh_pos, Vector3(1.2, 1.6, 1.2), color, false)
	var lbl := Label3D.new()
	lbl.text = label
	lbl.font_size = 64
	lbl.position = pos + Vector3(0, 2.0, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.004
	parent.add_child(lbl)
	# Clickable body for mouse raycast (Web-friendly).
	var body := StaticBody3D.new()
	body.name = "Gate_%s" % gate_id
	body.position = mesh_pos
	body.set_meta("gate_id", gate_id)
	body.set_meta("interact_kind", "gate")
	body.add_to_group("interactable_gate")
	body.collision_layer = 8
	body.collision_mask = 0
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(2.0, 2.4, 2.0)
	bcs.shape = bsh
	body.add_child(bcs)
	parent.add_child(body)
	var area := Area3D.new()
	area.set_meta("gate_id", gate_id)
	area.add_to_group("interactable_gate")
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.8
	cs.shape = sh
	area.add_child(cs)
	area.position = pos + Vector3(0, 0.5, 0)
	area.body_entered.connect(func(node: Node):
		if node.is_in_group("player") and Input.is_action_just_pressed("interact"):
			on_interact.call(gate_id)
	)
	parent.add_child(area)
	return area

static func wire_player(
	player: CharacterBody3D,
	on_gate: Callable,
	on_portal: Callable = Callable(),
	on_combat_msg: Callable = Callable(),
	on_dialog: Callable = Callable()
) -> void:
	if player == null:
		return
	if player.has_signal("interact_requested"):
		player.interact_requested.connect(func(gate_id: String): on_gate.call(gate_id))
	if on_portal.is_valid() and player.has_signal("portal_requested"):
		player.portal_requested.connect(func(region_id: String): on_portal.call(region_id))
	if on_combat_msg.is_valid() and player.has_signal("attack_feedback"):
		player.attack_feedback.connect(func(en: String, ko: String): on_combat_msg.call(en, ko))
	if on_dialog.is_valid() and player.has_signal("dialog_requested"):
		player.dialog_requested.connect(func(npc: Node): on_dialog.call(npc))

static func spawn_dialog_npc(
	parent: Node3D,
	pos: Vector3,
	name_en: String,
	name_ko: String,
	icon: String,
	lines_en: PackedStringArray,
	lines_ko: PackedStringArray
) -> StaticBody3D:
	var script := load("res://scripts/npc/dialog_npc.gd")
	var npc: StaticBody3D = script.new()
	npc.npc_name_en = name_en
	npc.npc_name_ko = name_ko
	npc.icon = icon
	npc.lines_en = lines_en
	npc.lines_ko = lines_ko
	npc.position = pos
	parent.add_child(npc)
	return npc

static func add_click_portal(parent: Node3D, pos: Vector3, region_id: String, label: String, color: Color) -> void:
	add_box(parent, pos, Vector3(2.5, 3, 0.5), color, false)
	var pl := Label3D.new()
	pl.text = label
	pl.font_size = 52
	pl.position = pos + Vector3(0, 2.2, 0)
	pl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pl.pixel_size = 0.004
	parent.add_child(pl)
	var body := StaticBody3D.new()
	body.position = pos
	body.set_meta("region", region_id)
	body.set_meta("interact_kind", "portal")
	body.collision_layer = 8
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3, 3, 1.2)
	cs.shape = sh
	body.add_child(cs)
	parent.add_child(body)

static func spawn_trouble(parent: Node3D, pos: Vector3, label: String = "👾 Trouble") -> Area3D:
	var script := load("res://scripts/npc/trouble_sprite.gd")
	var enemy: Area3D = script.new()
	enemy.label_text = label
	enemy.position = pos
	enemy.defeated.connect(func(): SkillManager.on_enemy_defeated())
	parent.add_child(enemy)
	return enemy

static func bake_navmesh(parent: Node3D, ground_size := Vector3(40, 0.5, 40)) -> NavigationRegion3D:
	var region := NavigationRegion3D.new()
	var nav := NavigationMesh.new()
	nav.agent_height = 1.6
	nav.agent_radius = 0.35
	nav.cell_size = 0.25
	nav.cell_height = 0.15
	var verts := PackedVector3Array([
		Vector3(-ground_size.x * 0.5, 0, -ground_size.z * 0.5),
		Vector3(ground_size.x * 0.5, 0, -ground_size.z * 0.5),
		Vector3(ground_size.x * 0.5, 0, ground_size.z * 0.5),
		Vector3(-ground_size.x * 0.5, 0, ground_size.z * 0.5),
	])
	nav.vertices = verts
	nav.polygons = [PackedInt32Array([0, 1, 2, 3])]
	region.navigation_mesh = nav
	parent.add_child(region)
	return region