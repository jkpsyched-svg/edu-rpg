extends Node3D

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GameUI = preload("res://scripts/ui/game_ui.gd")
const RegionHelpers = preload("res://scripts/regions/region_helpers.gd")

const PRACTICE_GATES := {
	"math_k1_shape_circle_008": {"pos": Vector3(-5, 0, -3), "label": "🔵 Crystal Quiz", "color": Color(0.45, 0.72, 0.98)},
	"lit_k1_color_blue_006": {"pos": Vector3(5, 0, -2), "label": "💎 Color Gem", "color": Color(0.55, 0.65, 0.95)},
	"sci_k1_living_dog_010": {"pos": Vector3(0, 0, 5), "label": "🦇 Cave Life", "color": Color(0.62, 0.55, 0.88)},
}

var ui: CanvasLayer
var player: CharacterBody3D
var _busy := false
var _gate_defs: Array = []

func _ready() -> void:
	GameState.current_region = "crystal_cavern"
	SaveManager.load_game()
	RegionHelpers.setup_sky_light(self, Color(0.22, 0.18, 0.38))
	RegionHelpers.bake_navmesh(self, Vector3(44, 0.5, 44))
	_build_cavern()
	ui = GameUI.new()
	add_child(ui)
	ui.get_gate_controller().gate_closed.connect(func(): _busy = false)
	ui.gate_continue_pressed.connect(func(): pass)
	_build_gate_defs()
	_spawn_gates()
	_spawn_npcs()
	_spawn_player()
	ui.show_toast(
		"클릭 또는 E = NPC 대화 · 수정 동굴 탐험!",
		"Click or E = talk to NPCs · Explore Crystal Cavern!",
	)

func _build_cavern() -> void:
	RegionHelpers.add_box(self, Vector3(0, -0.25, 0), Vector3(44, 0.5, 44), Color(0.35, 0.32, 0.48), true)
	for i in 8:
		var ang := i * TAU / 8.0
		var r := 14.0 + (i % 3) * 2.0
		RegionHelpers.add_box(self, Vector3(cos(ang) * r, 2.5, sin(ang) * r), Vector3(2.5, 5, 2.5), Color(0.48, 0.42, 0.72), true)
	for i in 12:
		var px := randf_range(-16, 16)
		var pz := randf_range(-16, 16)
		RegionHelpers.add_box(self, Vector3(px, 0.4, pz), Vector3(0.5, 0.8, 0.5), Color(0.65, 0.55, 0.95), false)
	RegionHelpers.add_click_portal(self, Vector3(0, 0.5, 18), "sunlit_harbor", "⬇️ Harbor", Color(0.55, 0.78, 0.92))
	RegionHelpers.add_click_portal(self, Vector3(-16, 0.5, 0), "whisper_woods", "🌲 Woods", Color(0.42, 0.72, 0.48))
	RegionHelpers.add_click_portal(self, Vector3(16, 0.5, 0), "ember_fortress", "🔥 Fortress", Color(0.92, 0.45, 0.28))

func _build_gate_defs() -> void:
	_gate_defs.clear()
	for gate_id in PRACTICE_GATES.keys():
		var layout: Dictionary = PRACTICE_GATES[gate_id]
		_gate_defs.append({
			"id": gate_id,
			"pos": layout["pos"],
			"label": layout["label"],
			"mesh_color": layout["color"],
		})

func _spawn_player() -> void:
	var scene: PackedScene = load("res://scenes/player/Player3D.tscn")
	player = scene.instantiate()
	player.position = Vector3(0, 0, -6)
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
	RegionHelpers.spawn_trouble(self, Vector3(6, 0, 3), "👾 Crystal Bug")
	RegionHelpers.spawn_trouble(self, Vector3(-4, 0, -5), "👾 Shard Gremlin")
	RegionHelpers.spawn_dialog_npc(
		self, Vector3(-2, 0, 2), "Miner", "광부", "⛏️",
		PackedStringArray(["These crystals hold math secrets!", "Click the glowing gates to learn.", "Use F1–F5 skills on gremlins!"]),
		PackedStringArray(["수정에 수학 비밀이 있어요!", "빛나는 게이트를 클릭해 배워요.", "F1–F5 스킬로 그렘린을 물리치세요!"])
	)
	RegionHelpers.spawn_dialog_npc(
		self, Vector3(3, 0, -4), "Sage", "현자", "🔮",
		PackedStringArray(["Welcome, %s!" % CharacterManager.label_for("", "en"), "Right-click casts your active skill.", "Press E near me to talk anytime."]),
		PackedStringArray(["환영해요, %s!" % CharacterManager.label_for("", "ko"), "우클릭으로 스킬을 씁니다.", "가까이 와서 E를 눌러 대화하세요."])
	)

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
	if ui == null:
		return
	var gate: LessonGate = CurriculumManager.get_gate(gate_id)
	if gate == null:
		ui.show_toast("게이트 데이터가 없어요.", "Gate data missing.")
		return
	_busy = true
	ui.open_gate(gate)