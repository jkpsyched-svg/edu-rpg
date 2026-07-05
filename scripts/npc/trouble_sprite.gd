extends Area3D

## Symbolic "trouble" target — click or Shift-attack to clear.

signal defeated

@export var label_text := "👾 Trouble"

var hp := 3
var _mesh: MeshInstance3D
var _label: Label3D

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("interactable")
	set_meta("interact_kind", "enemy")
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.1
	cs.shape = sh
	add_child(cs)
	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	_mesh.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.45, 0.55)
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.15, 0.2)
	_mesh.material_override = mat
	_mesh.position.y = 0.55
	add_child(_mesh)
	_label = Label3D.new()
	_label.text = label_text
	_label.font_size = 48
	_label.position = Vector3(0, 1.5, 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.004
	add_child(_label)

func take_hit(damage: int = 1) -> bool:
	if hp <= 0:
		return false
	hp -= damage
	_mesh.scale = Vector3(1.15, 0.85, 1.15)
	var t := get_tree().create_timer(0.12)
	t.timeout.connect(func(): _mesh.scale = Vector3.ONE)
	if hp <= 0:
		defeated.emit()
		queue_free()
		return true
	return false