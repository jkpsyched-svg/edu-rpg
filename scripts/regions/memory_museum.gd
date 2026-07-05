extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const RegionHelpers = preload("res://scripts/regions/region_helpers.gd")
const KAYKIT := "res://assets/kaykit/shipped/"

const GATE_LAYOUT := {
	"hist_k1_order_001": {"pos": Vector3(-6, 0, -4), "label": "🕰️ Time Mural", "color": Color(0.92, 0.82, 0.65)},
	"geo_k1_map_002": {"pos": Vector3(6, 0, -3), "label": "🗺️ Map Corner", "color": Color(0.55, 0.72, 0.92)},
	"hist_k1_helper_003": {"pos": Vector3(-3, 0, 5), "label": "🏛️ Museum Guide", "color": Color(0.88, 0.78, 0.62)},
	"read_k1_story_004": {"pos": Vector3(4, 0, 4), "label": "📚 Story Arch", "color": Color(0.78, 0.7, 0.95)},
	"math_k1_timeline_005": {"pos": Vector3(0, 0, -8), "label": "🔢 Number Lane", "color": Color(0.75, 0.85, 0.75)},
	"math_e2_place_001": {"pos": Vector3(-8, 0, 0), "label": "🔢 Place Value", "color": Color(0.7, 0.8, 0.9)},
	"econ_e2_trade_004": {"pos": Vector3(8, 0, 1), "label": "🚢 Trade Hall", "color": Color(0.95, 0.8, 0.55)},
	"time_e2_clock_005": {"pos": Vector3(-5, 0, -8), "label": "🕐 Clock Gallery", "color": Color(0.85, 0.75, 0.55)},
	"ai_e2_data_006": {"pos": Vector3(5, 0, -8), "label": "🤖 Data Wing", "color": Color(0.72, 0.78, 0.88)},
	"math_a4_fraction_001": {"pos": Vector3(-7, 0, 6), "label": "🍕 Fraction Frame", "color": Color(0.95, 0.7, 0.55)},
	"read_a4_infer_002": {"pos": Vector3(7, 0, 6), "label": "🌧️ Inference Mural", "color": Color(0.6, 0.75, 0.95)},
	"hist_a4_timeline_003": {"pos": Vector3(0, 0, 8), "label": "📜 Timeline Wall", "color": Color(0.9, 0.82, 0.6)},
	"econ_a4_budget_004": {"pos": Vector3(9, 0, -6), "label": "💳 Budget Desk", "color": Color(0.55, 0.85, 0.65)},
	"ai_a4_bias_006": {"pos": Vector3(-9, 0, -6), "label": "🔍 Bias Lab", "color": Color(0.8, 0.75, 0.9)},
}

var ui: CanvasLayer
var player: CharacterBody3D
var lights_mesh: MeshInstance3D
var mural_mesh: MeshInstance3D
var exhibit_mesh: MeshInstance3D
var _busy := false
var _gate_defs: Array = []

func _ready() -> void:
	GameState.current_region = "memory_museum"
	SaveManager.load_game()
	RegionHelpers.setup_sky_light(self, Color(0.72, 0.68, 0.82))
	RegionHelpers.bake_navmesh(self)
	_build_museum()
	_build_gate_defs()
	ui = GameUI.new()
	add_child(ui)
	_spawn_gates()
	_spawn_npcs()
	_spawn_player()
	ui.get_gate_controller().gate_closed.connect(_on_gate_closed)
	ui.gate_continue_pressed.connect(_on_gate_reward_applied)
	GameState.unlock_changed.connect(_on_unlock_changed)
	_apply_world_state()
	ui.show_toast(
		"F1–F5 스킬 · 우클릭 사용 · Shift+F1–F5 스킬 바꾸기 · 클릭 대화/공격 · WASD 이동",
		"F1–F5 skills · Right-click use · Shift+F1–F5 swap skill · Click talk/fight · WASD move",
	)

func _build_gate_defs() -> void:
	_gate_defs.clear()
	for gate in CurriculumManager.get_gates_for_region("memory_museum", GameState.age_band):
		var layout: Dictionary = GATE_LAYOUT.get(gate.id, {})
		if layout.is_empty():
			continue
		_gate_defs.append({
			"id": gate.id,
			"pos": layout["pos"],
			"label": layout.get("label", gate.gate_visual),
			"mesh_color": layout.get("color", Color(0.85, 0.8, 0.75)),
		})

func _build_museum() -> void:
	RegionHelpers.add_box(self, Vector3(0, -0.25, 0), Vector3(42, 0.5, 42), Color(0.82, 0.78, 0.72), true)
	RegionHelpers.add_box(self, Vector3(0, 2, -12), Vector3(16, 4, 1), Color(0.9, 0.85, 0.75), true)
	lights_mesh = RegionHelpers.add_box(self, Vector3(0, 4, 0), Vector3(0.4, 0.4, 0.4), Color(0.35, 0.35, 0.3), false)
	mural_mesh = RegionHelpers.add_box(self, Vector3(0, 2.5, -11.5), Vector3(10, 2, 0.2), Color(0.55, 0.55, 0.6), false)
	exhibit_mesh = RegionHelpers.add_box(self, Vector3(-8, 0.5, 0), Vector3(3, 1, 3), Color(0.75, 0.65, 0.5), false)
	RegionHelpers.add_prop_glb(self, KAYKIT + "banner_shield_blue.gltf.glb", Vector3(-6, 0, -10), Vector3(0.9, 0.9, 0.9))
	RegionHelpers.add_prop_glb(self, KAYKIT + "barrel_small_stack.gltf.glb", Vector3(8, 0, -8), Vector3(0.8, 0.8, 0.8))
	_add_portal(Vector3(0, 0.5, -14), "sky_garden", "☁️ Sky Garden")
	_add_portal(Vector3(14, 0.5, 0), "ember_fortress", "🔥 Fortress")
	_add_portal(Vector3(-14, 0.5, 0), "whisper_woods", "🌲 Woods")

func _add_portal(pos: Vector3, region_id: String, label: String) -> void:
	RegionHelpers.add_click_portal(self, pos, region_id, label, Color(0.65, 0.75, 0.95))

func _spawn_player() -> void:
	player = load("res://scenes/player/Player3D.tscn").instantiate()
	player.position = Vector3(0, 0, 4)
	add_child(player)
	RegionHelpers.wire_player(player, _try_open_gate, _on_portal_travel,
		func(en, _ko): ui.show_toast(_ko, en), func(npc): ui.show_dialog(npc))

func _spawn_gates() -> void:
	for def in _gate_defs:
		RegionHelpers.add_gate_trigger(self, def["id"], def["pos"], def["label"], def["mesh_color"], _try_open_gate)

func _spawn_npcs() -> void:
	RegionHelpers.spawn_trouble(self, Vector3(3, 0, -5), "👾 Clock Gremlin")
	RegionHelpers.spawn_dialog_npc(self, Vector3(-2, 0, 2), "Curator", "큐레이터", "🏛️",
		PackedStringArray(["Welcome to the Memory Museum.", "History gates unlock wisdom.", "Click me — or press E when close — to talk!"]),
		PackedStringArray(["기억 박물관에 오신 걸 환영해요.", "역사 게이트가 지혜를 열어줘요.", "클릭하거나 가까이서 E로 대화하세요!"]))

func _on_portal_travel(region_id: String) -> void:
	_travel(region_id)

func _input(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event.is_action_pressed("interact"):
		_try_nearest_gate()

func _try_nearest_gate() -> void:
	if player == null:
		return
	var best_id := ""
	var best_dist := 4.5
	for def in _gate_defs:
		if GameState.is_gate_complete(def["id"]):
			continue
		var dist: float = player.global_position.distance_to(def["pos"])
		if dist < best_dist:
			best_dist = dist
			best_id = def["id"]
	if not best_id.is_empty():
		_try_open_gate(best_id)

func _try_open_gate(gate_id: String) -> void:
	var gate: LessonGate = CurriculumManager.get_gate(gate_id)
	if gate == null:
		return
	_busy = true
	ui.open_gate(gate)

func _on_gate_closed() -> void:
	_busy = false

func _on_gate_reward_applied() -> void:
	_apply_world_state()

func _on_unlock_changed(_id: String) -> void:
	_apply_world_state()

func _apply_world_state() -> void:
	var lights := GameState.is_unlocked("museum_lights_on") or GameState.is_unlocked("museum_open")
	if lights_mesh:
		lights_mesh.visible = lights
		if lights_mesh.material_override:
			lights_mesh.material_override.emission_enabled = lights
			lights_mesh.material_override.emission = Color(1.0, 0.9, 0.6) if lights else Color.BLACK
	var mural := GameState.is_unlocked("mural_lit")
	if mural_mesh and mural_mesh.material_override:
		mural_mesh.material_override.albedo_color = Color(0.45, 0.55, 0.85) if mural else Color(0.55, 0.55, 0.6)
	if exhibit_mesh:
		exhibit_mesh.visible = GameState.is_unlocked("exhibit_open")

func _travel(region_id: String) -> void:
	GameState.current_region = region_id
	SaveManager.save_game()
	get_tree().change_scene_to_file(RegionRouter.scene_for(region_id))