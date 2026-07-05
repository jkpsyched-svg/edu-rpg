extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const RegionHelpers = preload("res://scripts/regions/region_helpers.gd")
const KAYKIT := "res://assets/kaykit/shipped/"

const GATE_LAYOUT := {
	"math_k1_bridge_001": {"pos": Vector3(-6, 0, -4), "label": "🌉 Bridge Spirit", "color": Color(0.55, 0.82, 0.95)},
	"econ_k1_market_001": {"pos": Vector3(6, 0, 2), "label": "🏪 Market", "color": Color(0.98, 0.82, 0.55)},
	"lit_k1_owl_001": {"pos": Vector3(-2, 0, 6), "label": "🦉 Library Owl", "color": Color(0.75, 0.65, 0.95)},
	"math_k1_count_apple_002": {"pos": Vector3(8, 0, -4), "label": "🍎 Apple Cart", "color": Color(0.95, 0.55, 0.45)},
	"math_k1_add_star_003": {"pos": Vector3(-8, 0, 2), "label": "⭐ Star Dock", "color": Color(0.95, 0.9, 0.45)},
	"econ_k1_need_want_004": {"pos": Vector3(3, 0, -6), "label": "🏠 Needs Shop", "color": Color(0.88, 0.72, 0.55)},
	"econ_k1_save_005": {"pos": Vector3(-4, 0, -8), "label": "💰 Piggy Pier", "color": Color(0.75, 0.85, 0.55)},
	"lit_k1_color_blue_006": {"pos": Vector3(9, 0, 4), "label": "🎨 Color Sign", "color": Color(0.45, 0.65, 0.95)},
	"lit_k1_hello_007": {"pos": Vector3(-9, 0, -2), "label": "👋 Greeting Post", "color": Color(0.85, 0.75, 0.95)},
	"math_k1_shape_circle_008": {"pos": Vector3(2, 0, 8), "label": "🔵 Shape Pier", "color": Color(0.55, 0.75, 0.95)},
	"math_k1_compare_big_009": {"pos": Vector3(-6, 0, 8), "label": "🐘 Compare Dock", "color": Color(0.72, 0.72, 0.82)},
	"sci_k1_living_dog_010": {"pos": Vector3(6, 0, -8), "label": "🐕 Living Wharf", "color": Color(0.65, 0.82, 0.65)},
	"feel_k1_happy_011": {"pos": Vector3(-10, 0, 6), "label": "😊 Feeling Buoy", "color": Color(0.98, 0.82, 0.55)},
	"pattern_k1_ab_012": {"pos": Vector3(10, 0, -2), "label": "🎨 Pattern Pier", "color": Color(0.92, 0.65, 0.75)},
	"ai_k1_robot_help_013": {"pos": Vector3(0, 0, -10), "label": "🤖 Tinker Pier", "color": Color(0.7, 0.75, 0.85)},
	"math_e2_place_001": {"pos": Vector3(-1, 0, 10), "label": "🔢 Place Pier", "color": Color(0.7, 0.8, 0.9)},
}

var ui: CanvasLayer
var player: CharacterBody3D
var bridge_body: StaticBody3D
var bridge_mesh: MeshInstance3D
var portal_mesh: MeshInstance3D
var museum_portal_mesh: MeshInstance3D
var _busy := false
var _gate_defs: Array = []

func _ready() -> void:
	GameState.current_region = "sunlit_harbor"
	SaveManager.load_game()
	RegionHelpers.setup_sky_light(self, Color(0.55, 0.78, 0.92))
	RegionHelpers.bake_navmesh(self)
	_build_ground()
	_build_harbor_set()
	_build_gate_defs()
	ui = GameUI.new()
	add_child(ui)
	ui.get_gate_controller().gate_closed.connect(_on_gate_closed)
	ui.gate_continue_pressed.connect(_on_gate_reward_applied)
	_spawn_gates()
	_spawn_npcs()
	_spawn_player()
	GameState.unlock_changed.connect(_on_unlock_changed)
	_apply_bridge_state()
	_apply_portal_state()
	_apply_museum_portal_state()
	ui.show_toast(
		"F1–F5 스킬 · 우클릭 사용 · Shift+F1–F5 스킬 바꾸기 · 클릭 대화/공격 · WASD 이동",
		"F1–F5 skills · Right-click use · Shift+F1–F5 swap skill · Click talk/fight · WASD move",
	)

func _build_gate_defs() -> void:
	_gate_defs.clear()
	for gate in CurriculumManager.get_gates_for_region("sunlit_harbor", GameState.age_band):
		var layout: Dictionary = GATE_LAYOUT.get(gate.id, {})
		if layout.is_empty():
			continue
		_gate_defs.append({
			"id": gate.id,
			"pos": layout["pos"],
			"label": layout.get("label", gate.gate_visual),
			"mesh_color": layout.get("color", Color(0.8, 0.8, 0.9)),
		})

func _build_ground() -> void:
	RegionHelpers.add_box(self, Vector3(0, -0.25, 0), Vector3(40, 0.5, 40), Color(0.72, 0.88, 0.72), true)
	RegionHelpers.add_box(self, Vector3(0, -0.6, 14), Vector3(18, 0.3, 8), Color(0.45, 0.68, 0.88), false)

func _build_harbor_set() -> void:
	RegionHelpers.add_box(self, Vector3(-10, 1.5, -8), Vector3(4, 3, 4), Color(0.95, 0.78, 0.72), true)
	RegionHelpers.add_box(self, Vector3(10, 1.2, -6), Vector3(5, 2.4, 3), Color(0.98, 0.9, 0.75), true)
	RegionHelpers.add_box(self, Vector3(0, 2.5, -12), Vector3(2, 5, 2), Color(0.88, 0.82, 0.95), false)
	RegionHelpers.add_prop_glb(self, KAYKIT + "barrel_large.gltf.glb", Vector3(-8, 0, -6), Vector3(0.85, 0.85, 0.85))
	RegionHelpers.add_prop_glb(self, KAYKIT + "banner_blue.gltf.glb", Vector3(8, 0, 0), Vector3(0.9, 0.9, 0.9))
	var bridge := RegionHelpers.add_box(self, Vector3(0, 0.15, 10), Vector3(6, 0.3, 10), Color(0.35, 0.35, 0.4), true)
	bridge_mesh = bridge
	for child in get_children():
		if child is StaticBody3D and child.position.is_equal_approx(Vector3(0, 0.15, 10)):
			bridge_body = child
			break
	portal_mesh = RegionHelpers.add_box(self, Vector3(0, 1.0, 12), Vector3(2.5, 3, 0.5), Color(0.55, 0.85, 0.95), false)
	_add_portal_click(Vector3(0, 1.0, 12), "sky_garden")
	var pl := Label3D.new()
	pl.text = "☁️ Sky Garden"
	pl.font_size = 56
	pl.position = Vector3(0, 2.8, 12)
	pl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pl.pixel_size = 0.004
	pl.name = "PortalLabel"
	add_child(pl)
	museum_portal_mesh = RegionHelpers.add_box(self, Vector3(12, 1.0, 8), Vector3(2.5, 3, 0.5), Color(0.92, 0.82, 0.65), false)
	_add_portal_click(Vector3(12, 1.0, 8), "memory_museum")
	var mpl := Label3D.new()
	mpl.text = "🏛️ Memory Museum"
	mpl.font_size = 48
	mpl.position = Vector3(12, 2.8, 8)
	mpl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mpl.pixel_size = 0.004
	mpl.name = "MuseumPortalLabel"
	add_child(mpl)
	RegionHelpers.add_click_portal(self, Vector3(-12, 0.5, 0), "crystal_cavern", "💎 Cavern", Color(0.55, 0.5, 0.88))
	RegionHelpers.add_click_portal(self, Vector3(12, 0.5, 0), "whisper_woods", "🌲 Woods", Color(0.42, 0.72, 0.48))
	RegionHelpers.add_click_portal(self, Vector3(0, 0.5, -14), "ember_fortress", "🔥 Fortress", Color(0.92, 0.45, 0.28))

func _add_portal_click(pos: Vector3, region_id: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.set_meta("region", region_id)
	body.collision_layer = 8
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3, 3, 1.2)
	cs.shape = sh
	body.add_child(cs)
	add_child(body)

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/player/Player3D.tscn")
	player = scene.instantiate()
	player.position = Vector3(0, 0, -2)
	add_child(player)
	RegionHelpers.wire_player(
		player, _try_open_gate, _on_portal_travel,
		func(en, _ko): ui.show_toast(_ko, en),
		func(npc): ui.show_dialog(npc)
	)

func _spawn_gates() -> void:
	for def in _gate_defs:
		RegionHelpers.add_gate_trigger(self, def["id"], def["pos"], def["label"], def["mesh_color"], _try_open_gate)

func _spawn_npcs() -> void:
	RegionHelpers.spawn_trouble(self, Vector3(4, 0, -3), "👾 Fog Bug")
	RegionHelpers.spawn_trouble(self, Vector3(-5, 0, 4), "👾 Puzzle Gremlin")
	RegionHelpers.spawn_dialog_npc(self, Vector3(5, 0, 1), "Vendor", "상인", "🧑‍🍳",
		PackedStringArray(["Welcome to Sunlit Harbor!", "Click a glowing gate to start a lesson.", "Press E near NPCs or gates to interact."]),
		PackedStringArray(["햇살 항구에 온 걸 환영해요!", "빛나는 게이트를 클릭해 수업을 시작하세요.", "NPC나 게이트 가까이에서 E를 눌러요."]))
	RegionHelpers.spawn_dialog_npc(self, Vector3(-5, 0, 5), "Teacher", "선생님", "📚",
		PackedStringArray(["Pick your class on the title screen!", "Each class has 5 unique skills on F1–F5.", "Right-click casts your active skill with VFX!"]),
		PackedStringArray(["타이틀에서 직업을 고르세요!", "직업마다 F1–F5 고유 스킬이 있어요.", "우클릭으로 화려한 스킬을 씁니다!"]))

func _on_portal_travel(region_id: String) -> void:
	if region_id == "sky_garden" and _portal_active():
		_go_sky_garden()
	elif region_id == "memory_museum" and _museum_portal_active():
		_go_memory_museum()
	elif region_id in ["crystal_cavern", "whisper_woods", "ember_fortress"]:
		GameState.current_region = region_id
		SaveManager.save_game()
		get_tree().change_scene_to_file(RegionRouter.scene_for(region_id))

func _input(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event.is_action_pressed("interact"):
		_try_nearest_gate()

func _portal_active() -> bool:
	return GameState.is_unlocked("sky_portal_open")

func _try_nearest_gate() -> void:
	if player == null:
		return
	var best_id := ""
	var best_dist := 4.5
	for def in _gate_defs:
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
	_apply_portal_state()
	_apply_museum_portal_state()

func _on_unlock_changed(_unlock_id: String) -> void:
	_apply_bridge_state()
	_apply_portal_state()
	_apply_museum_portal_state()

func _apply_bridge_state() -> void:
	var open := GameState.is_unlocked("bridge_open")
	if bridge_mesh:
		bridge_mesh.visible = true
		if bridge_mesh.material_override:
			bridge_mesh.material_override.albedo_color = (
				Color(0.55, 0.42, 0.28) if open else Color(0.35, 0.35, 0.4)
			)
	if bridge_body:
		bridge_body.set_collision_layer_value(1, open)
	if open:
		ui.show_toast("다리가 열렸어요!", "The bridge is open!")

func _apply_portal_state() -> void:
	var open := _portal_active()
	if portal_mesh:
		portal_mesh.visible = open
	var lbl := get_node_or_null("PortalLabel")
	if lbl:
		lbl.visible = open

func _museum_portal_active() -> bool:
	return GameState.is_unlocked("fog_cleared")

func _apply_museum_portal_state() -> void:
	var open := _museum_portal_active()
	if museum_portal_mesh:
		museum_portal_mesh.visible = open
	var lbl := get_node_or_null("MuseumPortalLabel")
	if lbl:
		lbl.visible = open
	if open:
		ui.show_toast("박물관 문이 열렸어요!", "The museum door is open!")

func _go_sky_garden() -> void:
	GameState.current_region = "sky_garden"
	SaveManager.save_game()
	get_tree().change_scene_to_file(RegionRouter.scene_for("sky_garden"))

func _go_memory_museum() -> void:
	GameState.current_region = "memory_museum"
	SaveManager.save_game()
	get_tree().change_scene_to_file(RegionRouter.scene_for("memory_museum"))