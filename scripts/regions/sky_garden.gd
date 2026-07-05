extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const RegionHelpers = preload("res://scripts/regions/region_helpers.gd")
const KAYKIT := "res://assets/kaykit/shipped/"

const GATE_LAYOUT := {
	"sci_k1_weather_rain_001": {"pos": Vector3(-5, 0, -3), "label": "🌧️ Weather Tower", "color": Color(0.6, 0.75, 0.95)},
	"sci_k1_living_plant_002": {"pos": Vector3(5, 0, -2), "label": "🌳 Garden Tree", "color": Color(0.45, 0.78, 0.45)},
	"pattern_k1_leaf_003": {"pos": Vector3(-3, 0, 5), "label": "🌸 Pattern Path", "color": Color(0.92, 0.7, 0.85)},
	"read_k1_sky_004": {"pos": Vector3(4, 0, 4), "label": "📖 Sky Library", "color": Color(0.75, 0.8, 0.98)},
	"enc_fog_pest_005": {"pos": Vector3(0, 0, -8), "label": "🌫️ Fog Pest", "color": Color(0.8, 0.82, 0.88)},
	"read_e2_sentence_002": {"pos": Vector3(-6, 0, 3), "label": "📖 Sky Reader", "color": Color(0.72, 0.78, 0.98)},
	"sci_e2_habitat_003": {"pos": Vector3(6, 0, 5), "label": "🐟 Habitat Hill", "color": Color(0.5, 0.78, 0.72)},
	"sci_a4_energy_005": {"pos": Vector3(0, 0, 6), "label": "☀️ Energy Terrace", "color": Color(0.98, 0.85, 0.45)},
}

var ui: CanvasLayer
var player: CharacterBody3D
var fountain_mesh: MeshInstance3D
var fog_mesh: MeshInstance3D
var museum_portal_mesh: MeshInstance3D
var _busy := false
var _gate_defs: Array = []

func _ready() -> void:
	GameState.current_region = "sky_garden"
	SaveManager.load_game()
	RegionHelpers.setup_sky_light(self, Color(0.65, 0.82, 0.95))
	RegionHelpers.bake_navmesh(self)
	_build_garden()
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
	_apply_museum_portal_state()
	ui.show_toast(
		"F1–F5 스킬 · 우클릭 사용 · Shift+F1–F5 스킬 바꾸기 · 클릭 대화/공격 · WASD 이동",
		"F1–F5 skills · Right-click use · Shift+F1–F5 swap skill · Click talk/fight · WASD move",
	)

func _build_gate_defs() -> void:
	_gate_defs.clear()
	for gate in CurriculumManager.get_gates_for_region("sky_garden", GameState.age_band):
		var layout: Dictionary = GATE_LAYOUT.get(gate.id, {})
		if layout.is_empty():
			continue
		_gate_defs.append({
			"id": gate.id,
			"pos": layout["pos"],
			"label": layout.get("label", gate.gate_visual),
			"mesh_color": layout.get("color", Color(0.75, 0.85, 0.75)),
		})

func _build_garden() -> void:
	RegionHelpers.add_box(self, Vector3(0, -0.25, 0), Vector3(36, 0.5, 36), Color(0.55, 0.82, 0.55), true)
	RegionHelpers.add_box(self, Vector3(0, 0.1, 0), Vector3(14, 0.15, 14), Color(0.72, 0.9, 0.72), false)
	fountain_mesh = RegionHelpers.add_box(self, Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), Color(0.5, 0.75, 0.95), false)
	fog_mesh = RegionHelpers.add_box(self, Vector3(0, 1.2, -8), Vector3(4, 2.5, 2), Color(0.85, 0.88, 0.92), false)
	RegionHelpers.add_prop_glb(self, KAYKIT + "barrel_small.gltf.glb", Vector3(7, 0, 3), Vector3(0.8, 0.8, 0.8))
	RegionHelpers.add_prop_glb(self, KAYKIT + "banner_green.gltf.glb", Vector3(-7, 0, 2), Vector3(0.9, 0.9, 0.9))
	RegionHelpers.add_click_portal(self, Vector3(0, 0.5, 14), "sunlit_harbor", "⬇️ Harbor", Color(0.55, 0.78, 0.92))
	museum_portal_mesh = RegionHelpers.add_box(self, Vector3(0, 0.5, -14), Vector3(2.5, 3, 0.5), Color(0.92, 0.82, 0.65), false)
	_add_portal_click(Vector3(0, 0.5, -14), "memory_museum")
	var mpl := Label3D.new()
	mpl.text = "🏛️ Memory Museum"
	mpl.font_size = 48
	mpl.position = Vector3(0, 2.2, -14)
	mpl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mpl.pixel_size = 0.004
	mpl.name = "MuseumPortalLabel"
	add_child(mpl)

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
	player.position = Vector3(0, 0, 6)
	add_child(player)
	RegionHelpers.wire_player(player, _try_open_gate, _on_portal_travel,
		func(en, _ko): ui.show_toast(_ko, en), func(npc): ui.show_dialog(npc))

func _spawn_gates() -> void:
	for def in _gate_defs:
		RegionHelpers.add_gate_trigger(self, def["id"], def["pos"], def["label"], def["mesh_color"], _try_open_gate)

func _spawn_npcs() -> void:
	RegionHelpers.spawn_trouble(self, Vector3(0, 0, -6), "🌫️ Fog Pest")
	RegionHelpers.spawn_dialog_npc(self, Vector3(-4, 0, 0), "Sky Guide", "하늘 안내자", "🧚",
		PackedStringArray(["Clouds hide lesson gates.", "Wizard and Elf skills look great here!", "Click me or press E to talk."]),
		PackedStringArray(["구름 뒤에 수업 게이트가 있어요.", "마법사·엘프 스킬이 잘 어울려요!", "클릭하거나 E로 대화하세요."]))
	RegionHelpers.spawn_dialog_npc(self, Vector3(6, 0, -4), "Garden Keeper", "정원 지기", "🌱",
		PackedStringArray(["Clear fog pests with skills!", "Summoners can call spirits to help.", "Explore new maps from the harbor portals."]),
		PackedStringArray(["스킬로 안개 해충을 없애세요!", "서모너는 정령을 소환해요.", "항구 포탈로 새 맵을 탐험하세요."]))

func _on_portal_travel(region_id: String) -> void:
	if region_id == "sunlit_harbor":
		_go_harbor()
	elif region_id == "memory_museum" and _museum_portal_active():
		_go_memory_museum()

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
	_apply_museum_portal_state()

func _on_unlock_changed(unlock_id: String) -> void:
	_apply_world_state()
	_apply_museum_portal_state()

func _museum_portal_active() -> bool:
	return GameState.is_unlocked("fog_cleared")

func _apply_museum_portal_state() -> void:
	var open := _museum_portal_active()
	if museum_portal_mesh:
		museum_portal_mesh.visible = open
	var lbl := get_node_or_null("MuseumPortalLabel")
	if lbl:
		lbl.visible = open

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

func _go_memory_museum() -> void:
	GameState.current_region = "memory_museum"
	SaveManager.save_game()
	get_tree().change_scene_to_file(RegionRouter.scene_for("memory_museum"))