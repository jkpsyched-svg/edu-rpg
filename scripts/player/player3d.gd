extends CharacterBody3D

const SPEED := 4.5

var model: Node3D

func _ready() -> void:
	add_to_group("player")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.2
	cs.shape = cap
	cs.position.y = 0.7
	add_child(cs)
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

func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = dir.x * SPEED
	velocity.z = dir.y * SPEED
	velocity.y = 0.0
	move_and_slide()
	if dir.length() > 0.05 and model:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.y), 0.2)