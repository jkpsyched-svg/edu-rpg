extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")

const GATE_DEFS := [
	{
		"id": "math_k1_bridge_001",
		"pos": Vector3(-6, 0, -4),
		"label": "🌉 Bridge Spirit",
		"mesh_color": Color(0.55, 0.82, 0.95),
	},
	{
		"id": "econ_k1_market_001",
		"pos": Vector3(6, 0, 2),
		"label": "🏪 Market",
		"mesh_color": Color(0.98, 0.82, 0.55),
	},
	{
		"id": "lit_k1_owl_001",
		"pos": Vector3(-2, 0, 6),
		"label": "🦉 Library Owl",
		"mesh_color": Color(0.75, 0.65, 0.95),
	},
]

var ui: CanvasLayer
var player: CharacterBody3D
var bridge_body: StaticBody3D
var bridge_mesh: MeshInstance3D
var _busy := false

func _ready() -> void:
	SaveManager.load_game()
	_setup_environment()
	_build_ground()
	_build_harbor_set()
	_spawn_player()
	_spawn_gates()
	ui = GameUI.new()
	add_child(ui)
	ui.get_gate_controller().gate_closed.connect(_on_gate_closed)
	ui.gate_continue_pressed.connect(_on_gate_reward_applied)
	GameState.unlock_changed.connect(_on_unlock_changed)
	_apply_bridge_state()
	ui.show_toast(
		"항구를 탐험해 보세요! E 키로 게이트와 대화해요.",
		"Explore the harbor! Press E near a gate to talk.",
	)

func _setup_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	add_child(sun)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.78, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 0.95)
	env.ambient_light_energy = 0.65
	env_node.environment = env
	add_child(env_node)

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m

func _box(pos: Vector3, size: Vector3, color: Color, solid: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.position = pos
	add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		sb.name = "Solid_%s" % str(pos)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.position = pos
		sb.add_child(cs)
		add_child(sb)
	return mi

func _build_ground() -> void:
	_box(Vector3(0, -0.25, 0), Vector3(40, 0.5, 40), Color(0.72, 0.88, 0.72), true)
	_box(Vector3(0, -0.6, 14), Vector3(18, 0.3, 8), Color(0.45, 0.68, 0.88), false)

func _build_harbor_set() -> void:
	_box(Vector3(-10, 1.5, -8), Vector3(4, 3, 4), Color(0.95, 0.78, 0.72), true)
	_box(Vector3(10, 1.2, -6), Vector3(5, 2.4, 3), Color(0.98, 0.9, 0.75), true)
	_box(Vector3(0, 2.5, -12), Vector3(2, 5, 2), Color(0.88, 0.82, 0.95), false)
	var bridge := _box(Vector3(0, 0.15, 10), Vector3(6, 0.3, 10), Color(0.65, 0.45, 0.28), true)
	bridge_mesh = bridge
	for child in get_children():
		if child is StaticBody3D and child.position.is_equal_approx(Vector3(0, 0.15, 10)):
			bridge_body = child
			break

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/player/Player3D.tscn")
	player = scene.instantiate()
	player.position = Vector3(0, 0, -2)
	add_child(player)

func _spawn_gates() -> void:
	for def in GATE_DEFS:
		_make_gate_trigger(def)

func _make_gate_trigger(def: Dictionary) -> void:
	var gate_id: String = def["id"]
	var pos: Vector3 = def["pos"]
	_box(pos + Vector3(0, 0.8, 0), Vector3(1.2, 1.6, 1.2), def["mesh_color"], false)
	var label := Label3D.new()
	label.text = def["label"]
	label.font_size = 64
	label.position = pos + Vector3(0, 2.0, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.004
	add_child(label)
	var area := Area3D.new()
	area.set_meta("gate_id", gate_id)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.8
	cs.shape = sh
	area.add_child(cs)
	area.position = pos + Vector3(0, 0.5, 0)
	area.body_entered.connect(func(body): _on_gate_area_entered(body, gate_id))
	add_child(area)

func _on_gate_area_entered(body: Node, gate_id: String) -> void:
	if _busy or not body.is_in_group("player"):
		return
	if GameState.is_gate_complete(gate_id):
		return
	if not Input.is_action_just_pressed("interact"):
		return
	_try_open_gate(gate_id)

func _input(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event.is_action_pressed("interact"):
		_try_nearest_gate()

func _try_nearest_gate() -> void:
	if player == null:
		return
	var best_id := ""
	var best_dist := 2.5
	for def in GATE_DEFS:
		var gate_id: String = def["id"]
		if GameState.is_gate_complete(gate_id):
			continue
		var dist: float = player.global_position.distance_to(def["pos"])
		if dist < best_dist:
			best_dist = dist
			best_id = gate_id
	if not best_id.is_empty():
		_try_open_gate(best_id)

func _try_open_gate(gate_id: String) -> void:
	var gate: LessonGate = CurriculumManager.get_gate(gate_id)
	if gate == null:
		ui.show_toast("게이트 데이터가 없어요.", "Gate data missing.")
		return
	_busy = true
	ui.open_gate(gate)

func _on_gate_closed() -> void:
	_busy = false

func _on_gate_reward_applied() -> void:
	_apply_bridge_state()

func _on_unlock_changed(unlock_id: String) -> void:
	if unlock_id == "bridge_open":
		_apply_bridge_state()

func _apply_bridge_state() -> void:
	var open := GameState.is_unlocked("bridge_open")
	if bridge_mesh:
		bridge_mesh.visible = open
		if bridge_mesh.material_override:
			bridge_mesh.material_override.albedo_color = (
				Color(0.55, 0.42, 0.28) if open else Color(0.35, 0.35, 0.4)
			)
	if bridge_body:
		bridge_body.set_collision_layer_value(1, open)
	if open:
		ui.show_toast("다리가 열렸어요!", "The bridge is open!")