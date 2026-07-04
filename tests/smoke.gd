extends Node

func _ready() -> void:
	var errors: Array[String] = []
	_check_autoloads(errors)
	_check_gates(errors)
	_check_scenes(errors)
	if errors.is_empty():
		print("SMOKE OK: edu-rpg boot checks passed")
		get_tree().quit(0)
	else:
		for e in errors:
			push_error(e)
		get_tree().quit(1)

func _check_autoloads(errors: Array[String]) -> void:
	if GameState == null:
		errors.append("GameState autoload missing")
	if CurriculumManager == null:
		errors.append("CurriculumManager autoload missing")
	if SaveManager == null:
		errors.append("SaveManager autoload missing")

func _check_gates(errors: Array[String]) -> void:
	CurriculumManager.load_all_banks(true)
	var gates := CurriculumManager.get_all_gates()
	if gates.size() < 18:
		errors.append("Expected at least 18 lesson gates, got %d" % gates.size())
	if CurriculumManager.get_gates_for_region("sunlit_harbor").size() < 14:
		errors.append("Harbor region gate count too low")
	if CurriculumManager.get_gates_for_region("sky_garden").size() < 5:
		errors.append("Sky Garden region gate count too low")
	if RegionRouter == null:
		errors.append("RegionRouter autoload missing")
	for gate in gates:
		if gate.hint_ko.is_empty() or gate.hint_en.is_empty():
			errors.append("Gate %s missing hint" % gate.id)
		if gate.explanation_ko.is_empty() or gate.explanation_en.is_empty():
			errors.append("Gate %s missing explanation" % gate.id)
		if gate.correct_index() < 0:
			errors.append("Gate %s has no correct choice" % gate.id)

func _check_scenes(errors: Array[String]) -> void:
	for path in [
		"res://scenes/bootstrap/Title.tscn",
		"res://scenes/regions/SunlitHarbor.tscn",
		"res://scenes/player/Player3D.tscn",
	]:
		if not ResourceLoader.exists(path):
			errors.append("Missing scene: " + path)
			continue
		var packed: PackedScene = load(path)
		if packed == null:
			errors.append("Failed to load scene: " + path)