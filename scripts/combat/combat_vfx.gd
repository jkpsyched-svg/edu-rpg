class_name CombatVFX
extends RefCounted

## Short-lived 3D combat visuals — magic, arrows, summons, slashes.

static func spawn(parent: Node3D, vfx: String, from_pos: Vector3, to_pos: Vector3, color: Color = Color.WHITE) -> void:
	if parent == null or vfx.is_empty():
		return
	match vfx:
		"slash_arc", "wing_slash", "claw_swipe":
			_arc_slash(parent, from_pos, to_pos, color)
		"fireball", "soul_bolt", "forge_spark":
			_projectile(parent, from_pos, to_pos, color, 0.35, 0.28)
		"ice_lance", "lightning", "arrow", "pierce_arrow":
			_beam(parent, from_pos, to_pos, color, vfx == "lightning")
		"arrow_rain":
			_rain(parent, from_pos, color, 6)
		"hammer", "charge":
			_smash_ring(parent, to_pos, color, 1.6)
		"quake", "quake_ring":
			_smash_ring(parent, to_pos, color, 3.2)
		"summon_wolf", "summon_spirit", "mega_summon":
			_summon_burst(parent, to_pos, color, vfx == "mega_summon")
		"breath_cone":
			_cone_flame(parent, from_pos, to_pos, color)
		"heal_burst", "nature_heal", "rally":
			_heal_sparkles(parent, from_pos, color)
		"shield_pulse", "arcane_shield", "stone_skin", "scale_guard":
			_shield_ring(parent, from_pos, color)
		"howl", "roar":
			_shock_wave(parent, from_pos, color)
		_:
			_projectile(parent, from_pos, to_pos, color, 0.3, 0.2)

static func _make_mat(color: Color, emission := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = emission
	m.emission = color * 0.65
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func _arc_slash(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	var root := Node3D.new()
	root.position = from_pos + Vector3(0, 1.0, 0)
	parent.add_child(root)
	var flat := Vector3(to_pos.x - from_pos.x, 0, to_pos.z - from_pos.z)
	if flat.length() > 0.05:
		root.look_at(from_pos + flat, Vector3.UP)
	for i in 3:
		var arc := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.55 + i * 0.12
		t.outer_radius = 0.72 + i * 0.12
		arc.mesh = t
		arc.material_override = _make_mat(color.lightened(0.15 * i))
		arc.rotation.x = PI * 0.5
		root.add_child(arc)
	_tween_fade(root, 0.35)

static func _projectile(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color, dur: float, size: float) -> void:
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2
	ball.mesh = s
	ball.material_override = _make_mat(color)
	ball.position = from_pos + Vector3(0, 1.1, 0)
	parent.add_child(ball)
	var tween := ball.create_tween()
	tween.tween_property(ball, "position", to_pos + Vector3(0, 1.0, 0), dur)
	tween.parallel().tween_property(ball, "scale", Vector3(1.8, 1.8, 1.8), dur * 0.5)
	tween.tween_callback(ball.queue_free)

static func _beam(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color, jagged: bool) -> void:
	var mid := (from_pos + to_pos) * 0.5 + Vector3(0, 1.0, 0)
	var dir := to_pos - from_pos
	var len := maxf(dir.length(), 0.5)
	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12 if not jagged else 0.22, 0.12 if not jagged else 0.35, len)
	beam.mesh = box
	beam.material_override = _make_mat(color)
	beam.position = mid
	if dir.length() > 0.05:
		beam.look_at(to_pos + Vector3(0, 1, 0), Vector3.UP)
	parent.add_child(beam)
	_tween_fade(beam, 0.28)

static func _rain(parent: Node3D, center: Vector3, color: Color, count: int) -> void:
	for i in count:
		var offset := Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
		var start := center + offset + Vector3(0, 5, 0)
		var end := center + offset + Vector3(0, 0.2, 0)
		_projectile(parent, start, end, color, 0.25 + i * 0.04, 0.12)

static func _smash_ring(parent: Node3D, pos: Vector3, color: Color, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius * 0.85
	t.outer_radius = radius
	ring.mesh = t
	ring.material_override = _make_mat(color)
	ring.position = pos + Vector3(0, 0.15, 0)
	ring.rotation.x = PI * 0.5
	parent.add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(1.4, 1.4, 1.4), 0.4)
	tween.parallel().tween_property(ring, "scale", Vector3(1.6, 1.6, 1.6), 0.4)
	tween.tween_callback(ring.queue_free)

static func _summon_burst(parent: Node3D, pos: Vector3, color: Color, big: bool) -> void:
	var pillar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.2 if not big else 0.45
	cyl.bottom_radius = 0.35 if not big else 0.7
	cyl.height = 2.2 if not big else 3.5
	pillar.mesh = cyl
	pillar.material_override = _make_mat(color)
	pillar.position = pos + Vector3(0, cyl.height * 0.5, 0)
	parent.add_child(pillar)
	var orb := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.35 if not big else 0.65
	orb.mesh = s
	orb.material_override = _make_mat(color.lightened(0.2))
	orb.position = pos + Vector3(0, 1.8 if not big else 2.8, 0)
	parent.add_child(orb)
	_tween_fade(pillar, 0.65)
	_tween_fade(orb, 0.65)

static func _cone_flame(parent: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	var root := Node3D.new()
	root.position = from_pos + Vector3(0, 1.0, 0)
	parent.add_child(root)
	var flat := Vector3(to_pos.x - from_pos.x, 0, to_pos.z - from_pos.z)
	if flat.length() > 0.05:
		root.look_at(from_pos + flat, Vector3.UP)
	for i in 4:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.5 + i * 0.2
		cm.height = 1.2 + i * 0.35
		cone.mesh = cm
		cone.material_override = _make_mat(Color(color.r, color.g * 0.7, color.b * 0.4))
		cone.position = Vector3(0, 0.4, 0.6 + i * 0.45)
		cone.rotation.x = PI * 0.5
		root.add_child(cone)
	_tween_fade(root, 0.5)

static func _heal_sparkles(parent: Node3D, pos: Vector3, color: Color) -> void:
	for i in 6:
		var spark := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.15
		spark.mesh = s
		spark.material_override = _make_mat(color.lightened(0.3))
		spark.position = pos + Vector3(randf_range(-0.8, 0.8), 0.5 + i * 0.25, randf_range(-0.8, 0.8))
		parent.add_child(spark)
		_tween_fade(spark, 0.55)

static func _shield_ring(parent: Node3D, pos: Vector3, color: Color) -> void:
	var shield := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.1
	shield.mesh = s
	var mat := _make_mat(color)
	mat.albedo_color.a = 0.45
	shield.material_override = mat
	shield.position = pos + Vector3(0, 1.0, 0)
	parent.add_child(shield)
	_tween_fade(shield, 0.45)

static func _shock_wave(parent: Node3D, pos: Vector3, color: Color) -> void:
	_smash_ring(parent, pos, color, 2.4)

static func _tween_fade(node: Node3D, duration: float) -> void:
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3(0.01, 0.01, 0.01), duration)
	tween.tween_callback(node.queue_free)