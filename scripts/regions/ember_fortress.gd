extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const RegionHelpers = preload("res://scripts/regions/region_helpers.gd")

const PRACTICE_GATES := {
	"econ_k1_save_005": {"pos": Vector3(-5, 0, -2), "label": "💰 Treasure Vault", "color": Color(0.92, 0.62, 0.32)},
	"ai_k1_robot_help_013": {"pos": Vector3(4, 0, 3), "label": "🤖 Forge Bot", "color": Color(0.75, 0.55, 0.42)},
	"math_k1_add_star_003": {"pos": Vector3(0, 0, -6), "label": "⭐ Star Forge", "color": Color(0.98, 0.75, 0.35)},
}

var ui: CanvasLayer
var player: CharacterBody3D
var _busy := false
var _gate_defs: Array = []

func _ready() -> void:
	GameState.current_region = "ember_fortress"
	SaveManager.load_game()
	RegionHelpers.setup_sky_light(self, Color(0.55, 0.32, 0.22), Vector3(-55, -25, 0))
	RegionHelpers.bake_navmesh(self, Vector3(42, 0.5, 42))
	_build_fortress()
	ui = GameUI.new()
	add_child(ui)
	ui.get_gate_controller().gate_closed.connect(func(): _busy = false)
	_build_gate_defs()
	_spawn_gates()
	_spawn_npcs()
	_spawn_player()
	ui.show_toast("불꽃 요새 — 드래곤/드워프 스킬 추천!", "Ember Fortress — Dragon/Dwarf skills shine here!")

func _build_fortress() -> void:
	RegionHelpers.add_box(self, Vector3(0, -0.25, 0), Vector3(42, 0.5, 42), Color(0.48, 0.32, 0.28), true)
	RegionHelpers.add_box(self, Vector3(0, 1.5, -12), Vector3(14, 3, 2), Color(0.55, 0.38, 0.32), true)
	RegionHelpers.add_box(self, Vector3(-10, 2, 8), Vector3(4, 4, 4), Color(0.42, 0.35, 0.38), true)
	RegionHelpers.add_box(self, Vector3(10, 2, 8), Vector3(4, 4, 4), Color(0.42, 0.35, 0.38), true)
	RegionHelpers.add_box(self, Vector3(0, 0.2, 0), Vector3(8, 0.3, 8), Color(0.95, 0.42, 0.18), false)
	for i in 6:
		var ang := i * TAU / 6.0
		RegionHelpers.add_box(self, Vector3(cos(ang) * 10, 0.5, sin(ang) * 10), Vector3(1.2, 1, 1.2), Color(0.88, 0.35, 0.15), false)
	RegionHelpers.add_click_portal(self, Vector3(0, 0.5, 17), "memory_museum", "🏛️ Museum", Color(0.92, 0.82, 0.65))
	RegionHelpers.add_click_portal(self, Vector3(-17, 0.5, 0), "crystal_cavern", "💎 Cavern", Color(0.55, 0.5, 0.88))
	RegionHelpers.add_click_portal(self, Vector3(17, 0.5, 0), "sunlit_harbor", "⚓ Harbor", Color(0.55, 0.78, 0.92))

func _build_gate_defs() -> void:
	_gate_defs.clear()
	for gate_id in PRACTICE_GATES.keys():
		var layout: Dictionary = PRACTICE_GATES[gate_id]
		_gate_defs.append({"id": gate_id, "pos": layout["pos"], "label": layout["label"], "mesh_color": layout["color"]})

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/player/Player3D.tscn")
	player = scene.instantiate()
	player.position = Vector3(0, 0, 8)
	add_child(player)
	RegionHelpers.wire_player(player, _try_open_gate, _on_portal_travel,
		func(en, _ko): ui.show_toast(_ko, en), func(npc): ui.show_dialog(npc))

func _spawn_gates() -> void:
	for def in _gate_defs:
		RegionHelpers.add_gate_trigger(self, def["id"], def["pos"], def["label"], def["mesh_color"], _try_open_gate)

func _spawn_npcs() -> void:
	RegionHelpers.spawn_trouble(self, Vector3(5, 0, -4), "🔥 Ember Wisp")
	RegionHelpers.spawn_trouble(self, Vector3(-6, 0, 2), "👾 Ash Gremlin")
	RegionHelpers.spawn_trouble(self, Vector3(0, 0, -8), "🐉 Drakeling")
	RegionHelpers.spawn_dialog_npc(self, Vector3(-2, 0, 4), "Blacksmith", "대장장이", "🔨",
		PackedStringArray(["Dwarves hammer hard here!", "Earthquake skill hits many foes.", "Dragon breath melts gremlins fast."]),
		PackedStringArray(["드워프의 망치가 강해요!", "지진 스킬은 여러 적을 맞춰요.", "드래곤 브레스로 그렘린을 녹이세요."]))
	RegionHelpers.spawn_dialog_npc(self, Vector3(4, 0, -1), "Knight Captain", "기사 단장", "⚔️",
		PackedStringArray(["Hold the line, recruit!", "Click lesson gates to train your mind.", "E key talks to NPCs when close."]),
		PackedStringArray(["버텨라, 신병!", "게이트를 클릭해 머리를 훈련하세요.", "가까이서 E로 NPC와 대화해요."]))

func _on_portal_travel(region_id: String) -> void:
	GameState.current_region = region_id
	SaveManager.save_game()
	get_tree().change_scene_to_file(RegionRouter.scene_for(region_id))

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
		ui.show_toast("게이트 없음", "Gate missing.")
		return
	_busy = true
	ui.open_gate(gate)