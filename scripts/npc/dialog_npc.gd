extends StaticBody3D

## Clickable NPC for bilingual dialog (lesson hints + flavor).

@export var npc_name_en := "Guide"
@export var npc_name_ko := "안내자"
@export var icon := "🧑‍🏫"
@export var lines_en: PackedStringArray = ["Hello, brave learner!"]
@export var lines_ko: PackedStringArray = ["안녕, 용감한 학습자!"]

var _mesh: MeshInstance3D
var _label: Label3D

func _ready() -> void:
	add_to_group("dialog_npc")
	add_to_group("interactable_npc")
	set_meta("npc_id", name)
	set_meta("interact_kind", "npc")
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.55
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_mesh = MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.35
	body.height = 1.1
	_mesh.mesh = body
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.78, 0.62)
	_mesh.material_override = mat
	_mesh.position.y = 0.65
	add_child(_mesh)
	_label = Label3D.new()
	_label.text = "%s %s" % [icon, npc_name_en if LocaleManager.current_locale == "en" else npc_name_ko]
	_label.font_size = 42
	_label.position = Vector3(0, 1.75, 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.004
	add_child(_label)
	LocaleManager.locale_changed.connect(_refresh_label)

func _refresh_label() -> void:
	_label.text = "%s %s" % [icon, npc_name_en if LocaleManager.current_locale == "en" else npc_name_ko]

func get_dialog_lines() -> PackedStringArray:
	return lines_ko if LocaleManager.is_korean() else lines_en

func get_display_name() -> String:
	return npc_name_ko if LocaleManager.is_korean() else npc_name_en