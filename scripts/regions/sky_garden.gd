extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const RegionHelpers = preload("res://scripts/regions/region_helpers.gd")
const AmbientNPC = preload("res://scripts/npc/ambient_npc.gd")

const GATE_DEFS := [
	{"id": "sci_k1_weather_rain_001", "pos": Vector3(-5, 0, -3), "label": "🌧️ Weather Tower", "mesh_color": Color(0.6, 0.75, 0.95)},
	{"id": "sci_k1_living_plant_002", "pos": Vector3(5, 0, -2), "label": "🌳 Garden Tree", "mesh_color": Color(0.45, 0.78, 0.45)},
	{"id": "pattern_k1_leaf_003", "pos": Vector3(-3, 0, 5), "label": "🌸 Pattern Path", "mesh_color": Color(0.92, 0.7, 0.85)},
	{"id": "read_k1_sky_004", "pos": Vector3(4, 0, 4), "label": "📖 Sky Library", "mesh_color": Color(0.75, 0.8, 0.98)},
	{"id": "enc_fog_pest_005", "pos": Vector3(0, 0, -8), "label": "🌫️ Fog Pest", "mesh_color": Color(0.8, 0.82, 0.88)},
]

const KAYKIT := "res://assets/kaykit/KayKit-Dungeon-Remastered-1.0-main/addons/kaykit_dungeon_remastered/Assets/gltf/"

var ui: CanvasLayer
var player: CharacterBody3D
var fountain_mesh: MeshInstance3D
var fog_mesh: MeshInstance3D
var _busy := false

func _ready() -> void:
	GameState.current_region = "sky_garden"
	SaveManager.load_game()
	RegionHelpers.setup_sky_light(self, Color(0.65, 0.82, 0.95))
	RegionHelpers.bake_navmesh(self)
	_build_garden()
	_spawn_player()
	_spawn_gates()
	_spawn_npcs()
	ui = GameUI.new()
	add_child(ui)
	ui.get_gate_controller().gate_closed.connect(_on_gate_closed)
	ui.gate_continue_pressed.connect(_on_gate_reward_applied)
	GameState.unlock_changed.connect(_on_unlock_changed)
	_apply_world_state()
	ui.show_toast(
		"하늘 정원에 오신 것을 환영해요! E로 게이트와 대화하세요.",
		"Welcome to Sky Garden! Press E near gates to learn.",
	)

func _build_garden() -> void:
	RegionHelpers.add_box(self, Vector3(0, -0.25, 0), Vector3(36, 0.5, 36), Color(0.55, 0.82, 0.55), true)
	RegionHelpers.add_box(self, Vector3(0, 0.1, 0), Vector3(14, 0.15, 14), Color(0.72, 0.9, 0.72), false)
	fountain_mesh = RegionHelpers.add_box(self, Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), Color(0.5, 0.75, 0.95), false)
	fog_mesh = RegionHelpers.add_box(self, Vector3(0, 1.2, -8), Vector3(4, 2.5, 2), Color(0.85, 0.88, 0.92), false)
	RegionHelpers.add_prop_glb(self, KAYKIT + "barrel_small.gltf.glb", Vector3(7, 0, 3), Vector3(0.8, 0.8, 0.8))
	RegionHelpers.add_prop_glb(self, KAYKIT + "banner_green.gltf.glb", Vector3(-7, 0, 2), Vector3(0.9, 0.9, 0.9))
	var portal := RegionHelpers.add_box(self, Vector3(0, 0.5, 14), Vector3(2, 3, 0.4), Color(0.55, 0.78, 0.92), false)
	var pl := Label3D.new()
	pl.text = "⬇️ Harbor"
	pl.font_size = 56
	pl.position = Vector3(0, 2.2, 14)
	pl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pl.pixel_size = 0.004
	add_child(pl)
	var area := Area3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.5, 3, 2)
	cs.shape = sh
	area.position = Vector3(0, 1, 14)
	area.add_child(cs)
	area.body_entered.connect(func(body: Node):
		if body.is_in_group("player") and Input.is_action_just_pressed("interact"):
			_go_harbor()
	)
	add_child(area)

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/player/Player3D.tscn")
	player = scene.instantiate()
	player.position = Vector3(0, 0, 6)
	add_child(player)

func _spawn_gates() -> void:
	for def in GATE_DEFS:
		RegionHelpers.add_gate_trigger(self, def["id"], def["pos"], def["label"], def["mesh_color"], _try_open_gate)

func _spawn_npcs() -> void:
	var guide := AmbientNPC.new()
	guide.label_text = "🧚 Guide"
	guide.patrol_points = [Vector3(-4, 0, 0), Vector3(4, 0, 0), Vector3(4, 0, 6), Vector3(-4, 0, 6)]
	guide.position = Vector3(-4, 0, 0)
	add_child(guide)
	var keeper := AmbientNPC.new()
	keeper.label_text = "🌱 Keeper"
	keeper.patrol_points = [Vector3(6, 0, -4), Vector3(2, 0, -6)]
	keeper.position = Vector3(6, 0, -4)
	add_child(keeper)

func _input(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event.is_action_pressed("interact"):
		if player and player.global_position.z > 12:
			_go_harbor()
			return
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
	_apply_world_state()

func _on_unlock_changed(unlock_id: String) -> void:
	_apply_world_state()

func _apply_world_state() -> void:
	var fountain_on := GameState.is_unlocked("garden_fountain_on")
	if fountain_mesh:
		fountain_mesh.visible = fountain_on
		if fountain_mesh.material_override:
			fountain_mesh.material_override.albedo_color = (
				Color(0.4, 0.7, 0.98) if fountain_on else Color(0.5, 0.75, 0.95)
			)
	var fog_clear := GameState.is_unlocked("fog_cleared")
	if fog_mesh:
		fog_mesh.visible = not fog_clear

func _go_harbor() -> void:
	GameState.current_region = "sunlit_harbor"
	SaveManager.save_game()
	get_tree().change_scene_to_file(RegionRouter.scene_for("sunlit_harbor"))