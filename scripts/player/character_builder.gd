class_name CharacterBuilder
extends RefCounted

## Procedural 3D character silhouettes — unique body + gear per class.

static func build(class_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "CharacterVisual"
	var def: Dictionary = CharacterManager.get_def(class_id)
	var primary: Color = def.get("color", Color.WHITE)
	var accent: Color = def.get("accent", primary.lightened(0.25))
	var body_scale: Vector3 = def.get("body_scale", Vector3.ONE)
	var knights_glb: String = str(def.get("model", ""))
	if class_id == "knight" and not knights_glb.is_empty() and ResourceLoader.exists(knights_glb):
		var scene: PackedScene = load(knights_glb)
		var inst := scene.instantiate()
		inst.scale = Vector3(0.5, 0.5, 0.5) * body_scale
		root.add_child(inst)
		_add_aura(root, primary, 0.55)
		return root
	match class_id:
		"wizard":
			_build_wizard(root, primary, accent, body_scale)
		"elf":
			_build_elf(root, primary, accent, body_scale)
		"dwarf":
			_build_dwarf(root, primary, accent, body_scale)
		"summoner":
			_build_summoner(root, primary, accent, body_scale)
		"dragon":
			_build_dragon(root, primary, accent, body_scale)
		"beast":
			_build_beast(root, primary, accent, body_scale)
		_:
			_build_knight_fallback(root, primary, accent, body_scale)
	_add_aura(root, primary, 0.42)
	return root

static func _mat(color: Color, emission_strength := 0.3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = emission_strength > 0.0
	m.emission = color * emission_strength
	return m

static func _part(mesh: Mesh, color: Color, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	return mi

static func _capsule(r: float, h: float, color: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	return _part(cm, color, pos, Vector3.ZERO, scl)

static func _box(size: Vector3, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _part(bm, color, pos, rot)

static func _cone(r: float, h: float, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = r
	cm.height = h
	return _part(cm, color, pos, rot)

static func _add_aura(parent: Node3D, color: Color, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius * 0.82
	t.outer_radius = radius
	ring.mesh = t
	var mat := _mat(color, 0.55)
	mat.albedo_color.a = 0.55
	ring.material_override = mat
	ring.position = Vector3(0, 0.08, 0)
	ring.rotation.x = PI * 0.5
	parent.add_child(ring)

static func _build_knight_fallback(root: Node3D, primary: Color, accent: Color, scale: Vector3) -> void:
	root.add_child(_capsule(0.38, 1.05, primary, Vector3(0, 0.72, 0), scale))
	root.add_child(_box(Vector3(0.55, 0.65, 0.12), accent, Vector3(0.38, 0.95, 0), Vector3(0, 0, -18)))
	root.add_child(_box(Vector3(0.12, 0.55, 0.35), Color(0.75, 0.78, 0.85), Vector3(-0.42, 0.88, 0.05)))

static func _build_wizard(root: Node3D, primary: Color, accent: Color, scale: Vector3) -> void:
	root.add_child(_capsule(0.3, 1.15, primary, Vector3(0, 0.78, 0), scale))
	root.add_child(_cone(0.22, 0.42, accent, Vector3(0, 1.42, 0)))
	root.add_child(_box(Vector3(0.08, 1.05, 0.08), Color(0.45, 0.32, 0.18), Vector3(0.32, 0.55, 0), Vector3(0, 0, 12)))
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.14
	orb_mesh.height = 0.28
	root.add_child(_part(orb_mesh, accent.lightened(0.35), Vector3(-0.35, 1.05, 0.2)))

static func _build_elf(root: Node3D, primary: Color, accent: Color, scale: Vector3) -> void:
	root.add_child(_capsule(0.28, 1.2, primary, Vector3(0, 0.82, 0), scale))
	root.add_child(_cone(0.08, 0.22, accent, Vector3(-0.18, 1.48, 0), Vector3(0, 0, -25)))
	root.add_child(_cone(0.08, 0.22, accent, Vector3(0.18, 1.48, 0), Vector3(0, 0, 25)))
	var bow_mesh := TorusMesh.new()
	bow_mesh.inner_radius = 0.22
	bow_mesh.outer_radius = 0.28
	root.add_child(_part(bow_mesh, Color(0.42, 0.28, 0.12), Vector3(0.42, 0.95, 0), Vector3(0, 90, 0)))
	root.add_child(_box(Vector3(0.18, 0.28, 0.12), accent, Vector3(-0.28, 0.82, -0.12)))

static func _build_dwarf(root: Node3D, primary: Color, accent: Color, scale: Vector3) -> void:
	var squat := scale * Vector3(1.18, 0.78, 1.12)
	root.add_child(_capsule(0.42, 0.82, primary, Vector3(0, 0.58, 0), squat))
	root.add_child(_box(Vector3(0.35, 0.18, 0.22), Color(0.55, 0.38, 0.25), Vector3(0, 0.92, 0.12)))
	root.add_child(_box(Vector3(0.22, 0.42, 0.18), accent, Vector3(0.48, 0.48, 0), Vector3(0, 0, -35)))
	root.add_child(_box(Vector3(0.14, 0.38, 0.14), Color(0.72, 0.72, 0.78), Vector3(-0.45, 0.42, 0)))

static func _build_summoner(root: Node3D, primary: Color, accent: Color, scale: Vector3) -> void:
	root.add_child(_capsule(0.32, 1.05, primary, Vector3(0, 0.72, 0), scale))
	root.add_child(_box(Vector3(0.62, 0.9, 0.38), accent.darkened(0.15), Vector3(0, 0.72, 0)))
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.18
	core_mesh.height = 0.36
	root.add_child(_part(core_mesh, accent.lightened(0.4), Vector3(0, 1.25, 0.35)))
	root.add_child(_cone(0.12, 0.35, Color(0.2, 0.12, 0.35), Vector3(0.38, 0.62, 0.1), Vector3(0, 0, -20)))

static func _build_dragon(root: Node3D, primary: Color, accent: Color, scale: Vector3) -> void:
	var big := scale * Vector3(1.15, 1.08, 1.2)
	root.add_child(_capsule(0.45, 1.0, primary, Vector3(0, 0.75, 0), big))
	root.add_child(_box(Vector3(0.05, 0.55, 0.65), accent, Vector3(0, 0.95, -0.35), Vector3(25, 0, 0)))
	root.add_child(_box(Vector3(0.05, 0.55, 0.65), accent, Vector3(0, 0.95, -0.35), Vector3(-25, 0, 0)))
	root.add_child(_cone(0.1, 0.28, accent.lightened(0.15), Vector3(-0.2, 1.35, 0.08), Vector3(0, 0, -18)))
	root.add_child(_cone(0.1, 0.28, accent.lightened(0.15), Vector3(0.2, 1.35, 0.08), Vector3(0, 0, 18)))
	root.add_child(_box(Vector3(0.12, 0.12, 0.55), primary.darkened(0.1), Vector3(0, 0.45, -0.55)))

static func _build_beast(root: Node3D, primary: Color, accent: Color, scale: Vector3) -> void:
	var low := scale * Vector3(1.05, 0.88, 1.15)
	root.add_child(_capsule(0.4, 0.92, primary, Vector3(0, 0.62, 0), low))
	root.add_child(_cone(0.09, 0.2, accent, Vector3(-0.16, 1.05, 0.08), Vector3(0, 0, -22)))
	root.add_child(_cone(0.09, 0.2, accent, Vector3(0.16, 1.05, 0.08), Vector3(0, 0, 22)))
	root.add_child(_box(Vector3(0.2, 0.1, 0.28), Color(0.35, 0.28, 0.22), Vector3(0, 0.38, 0.42)))
	root.add_child(_box(Vector3(0.14, 0.22, 0.14), accent.darkened(0.2), Vector3(-0.32, 0.28, 0.18)))
	root.add_child(_box(Vector3(0.14, 0.22, 0.14), accent.darkened(0.2), Vector3(0.32, 0.28, 0.18)))