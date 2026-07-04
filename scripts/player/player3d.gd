extends CharacterBody3D

const SPEED := 4.5
const KNIGHT := "res://assets/kaykit/KayKit-Character-Pack-Adventures-1.0-main/addons/kaykit_character_pack_adventures/Characters/gltf/Knight.glb"

var model: Node3D
var anim: AnimationPlayer

func _ready() -> void:
	add_to_group("player")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.2
	cs.shape = cap
	cs.position.y = 0.7
	add_child(cs)
	if ResourceLoader.exists(KNIGHT):
		var scene: PackedScene = load(KNIGHT)
		model = scene.instantiate()
		model.scale = Vector3(0.5, 0.5, 0.5)
		add_child(model)
		anim = model.find_child("AnimationPlayer", true, false)
	else:
		model = MeshInstance3D.new()
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.35
		mesh.height = 1.0
		model.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.75, 0.95)
		model.material_override = mat
		model.position.y = 0.7
		add_child(model)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 7.0, 6.0)
	cam.rotation_degrees = Vector3(-48, 0, 0)
	cam.current = true
	add_child(cam)

func _play(name_: String) -> void:
	if anim != null and anim.has_animation(name_) and anim.current_animation != name_:
		anim.play(name_, 0.15)

func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = dir.x * SPEED
	velocity.z = dir.y * SPEED
	velocity.y = 0.0
	move_and_slide()
	if dir.length() > 0.05:
		if model:
			model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.y), 0.2)
		_play("Walking_A" if anim != null and anim.has_animation("Walking_A") else "Walk")
	else:
		_play("Idle")