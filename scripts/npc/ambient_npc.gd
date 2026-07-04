extends CharacterBody3D

@export var patrol_points: Array[Vector3] = []
@export var move_speed := 1.8
@export var label_text := "🧑‍🏫"

var _agent: NavigationAgent3D
var _target_index := 0
var _label: Label3D

func _ready() -> void:
	add_to_group("ambient_npc")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.25
	cap.height = 1.0
	cs.shape = cap
	cs.position.y = 0.6
	add_child(cs)
	var body_mesh := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.25
	cm.height = 0.9
	body_mesh.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.75, 0.55)
	body_mesh.material_override = mat
	body_mesh.position.y = 0.55
	add_child(body_mesh)
	_label = Label3D.new()
	_label.text = label_text
	_label.font_size = 48
	_label.position = Vector3(0, 1.6, 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.003
	add_child(_label)
	_agent = NavigationAgent3D.new()
	_agent.path_desired_distance = 0.4
	_agent.target_desired_distance = 0.4
	_agent.avoidance_enabled = true
	add_child(_agent)
	await get_tree().physics_frame
	if patrol_points.size() > 0:
		_agent.target_position = patrol_points[0]

func _physics_process(delta: float) -> void:
	if patrol_points.is_empty():
		return
	if _agent.is_navigation_finished():
		_target_index = (_target_index + 1) % patrol_points.size()
		_agent.target_position = patrol_points[_target_index]
	var next_pos := _agent.get_next_path_position()
	var dir := global_position.direction_to(next_pos)
	if dir.length() > 0.01:
		velocity = dir * move_speed
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
	else:
		velocity = Vector3.ZERO
	move_and_slide()