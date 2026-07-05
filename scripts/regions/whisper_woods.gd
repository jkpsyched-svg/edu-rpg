extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const RegionHelpers = preload("res://scripts/regions/region_helpers.gd")

const PRACTICE_GATES := {
	"lit_k1_owl_001": {"pos": Vector3(-4, 0, -4), "label": "🦉 Owl Tree", "color": Color(0.42, 0.68, 0.42)},
	"feel_k1_happy_011": {"pos": Vector3(5, 0, 2), "label": "😊 Feeling Grove", "color": Color(0.55, 0.82, 0.55)},
	"pattern_k1_ab_012": {"pos": Vector3(0, 0, 6), "label": "🍃 Pattern Path", "color": Color(0.48, 0.75, 0.45)},
}

var ui: CanvasLayer
var player: CharacterBody3D
var _busy := false
var _gate_defs: Array = []

func _ready() -> void:
	GameState.current_region = "whisper_woods"
	SaveManager.load_game()
	RegionHelpers.setup_sky_light(self, Color(0.48, 0.72, 0.52))
	RegionHelpers.bake_navmesh(self, Vector3(46, 0.5, 46))
	_build_woods()
	ui = GameUI.new()
	add_child(ui)
	ui.get_gate_controller().gate_closed.connect(func(): _busy = false)
	_build_gate_defs()
	_spawn_gates()
	_spawn_npcs()
	_spawn_player()
	ui.show_toast("숲 NPC에게 클릭/E로 말 걸기!", "Click or E to talk in the woods!")

func _build_woods() -> void:
	RegionHelpers.add_box(self, Vector3(0, -0.25, 0), Vector3(46, 0.5, 46), Color(0.38, 0.58, 0.35), true)
	RegionHelpers.add_box(self, Vector3(0, -0.15, 0), Vector3(12, 0.2, 12), Color(0.52, 0.42, 0.28), false)
	for i in 20:
		var x := randf_range(-18, 18)
		var z := randf_range(-18, 18)
		var h := randf_range(2.5, 5.5)
		RegionHelpers.add_box(self, Vector3(x, h * 0.5, z), Vector3(0.8, h, 0.8), Color(0.32, 0.48, 0.28), i % 4 == 0)
	RegionHelpers.add_click_portal(self, Vector3(0, 0.5, 19), "sky_garden", "☁️ Sky Garden", Color(0.55, 0.85, 0.95))
	RegionHelpers.add_click_portal(self, Vector3(-18, 0.5, 0), "crystal_cavern", "💎 Cavern", Color(0.55, 0.5, 0.88))
	RegionHelpers.add_click_portal(self, Vector3(18, 0.5, -6), "sunlit_harbor", "⚓ Harbor", Color(0.55, 0.78, 0.92))

func _build_gate_defs() -> void:
	_gate_defs.clear()
	for gate_id in PRACTICE_GATES.keys():
		var layout: Dictionary = PRACTICE_GATES[gate_id]
		_gate_defs.append({"id": gate_id, "pos": layout["pos"], "label": layout["label"], "mesh_color": layout["color"]})

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/player/Player3D.tscn")
	player = scene.instantiate()
	player.position = Vector3(0, 0, -8)
	add_child(player)
	RegionHelpers.wire_player(player, _try_open_gate, _on_portal_travel,
		func(en, _ko): ui.show_toast(_ko, en), func(npc): ui.show_dialog(npc))

func _spawn_gates() -> void:
	for def in _gate_defs:
		RegionHelpers.add_gate_trigger(self, def["id"], def["pos"], def["label"], def["mesh_color"], _try_open_gate)

func _spawn_npcs() -> void:
	RegionHelpers.spawn_trouble(self, Vector3(-6, 0, 4), "🌿 Vine Pest")
	RegionHelpers.spawn_trouble(self, Vector3(7, 0, -3), "👾 Moss Gremlin")
	RegionHelpers.spawn_dialog_npc(self, Vector3(2, 0, 1), "Ranger", "숲지기", "🌲",
		PackedStringArray(["The woods whisper lessons...", "Elves love arrows — try the Elf class!", "Shift+F1–F5 swaps skills in each slot."]),
		PackedStringArray(["숲이 수업을 속삭여요...", "엘프는 활 스킬이 좋아요!", "Shift+F1–F5로 슬롯 스킬을 바꿔요."]))
	RegionHelpers.spawn_dialog_npc(self, Vector3(-3, 0, -2), "Fairy", "요정", "🧚",
		PackedStringArray(["Hello little hero!", "Complete gates to earn stars.", "Fight pests with magic and skills!"]),
		PackedStringArray(["안녕, 작은 영웅!", "게이트를 깨면 별을 받아요.", "스킬로 해충을 물리치세요!"]))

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