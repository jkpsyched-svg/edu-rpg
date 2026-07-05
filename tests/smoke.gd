extends Node

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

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
	if CompanionManager == null:
		errors.append("CompanionManager autoload missing")
	if RegionRouter == null:
		errors.append("RegionRouter autoload missing")
	if SkillManager == null:
		errors.append("SkillManager autoload missing")
	elif SkillManager.learned.size() < 5:
		errors.append("SkillManager should start with 5 class skills")
	if CharacterManager == null:
		errors.append("CharacterManager autoload missing")
	for region_id in ["crystal_cavern", "whisper_woods", "ember_fortress"]:
		if not RegionRouter.scene_for(region_id).ends_with(".tscn"):
			errors.append("RegionRouter missing scene for " + region_id)

func _check_gates(errors: Array[String]) -> void:
	CurriculumManager.load_all_banks(true)
	var gates := CurriculumManager.get_all_gates()
	if gates.size() < 35:
		errors.append("Expected at least 35 lesson gates, got %d" % gates.size())
	if CurriculumManager.get_gates_for_region("sunlit_harbor").size() < 14:
		errors.append("Harbor foundations gate count too low")
	if CurriculumManager.get_gates_for_region("sky_garden").size() < 5:
		errors.append("Sky Garden foundations gate count too low")
	if CurriculumManager.get_gates_for_region("memory_museum").size() < 5:
		errors.append("Memory Museum foundations gate count too low")
	if CurriculumManager.get_gates_for_region("memory_museum", LessonGate.AgeBand.EXPLORERS).size() < 3:
		errors.append("Memory Museum explorers gate count too low")
	if CurriculumManager.get_gates_for_region("memory_museum", LessonGate.AgeBand.ADVENTURERS).size() < 5:
		errors.append("Memory Museum adventurers gate count too low")
	if not RegionRouter.scene_for("memory_museum").ends_with("MemoryMuseum.tscn"):
		errors.append("RegionRouter missing memory_museum scene")
	for gate in gates:
		if gate.hint_ko.is_empty() or gate.hint_en.is_empty():
			errors.append("Gate %s missing hint" % gate.id)
		if gate.explanation_ko.is_empty() or gate.explanation_en.is_empty():
			errors.append("Gate %s missing explanation" % gate.id)
		if gate.correct_index() < 0:
			errors.append("Gate %s has no correct choice" % gate.id)
		for voice_path in [gate.voice_ko, gate.voice_en]:
			if voice_path.is_empty():
				errors.append("Gate %s missing voice path" % gate.id)
			else:
				var res_path: String = voice_path if voice_path.begins_with("res://") else "res://" + voice_path
				if not ResourceLoader.exists(res_path):
					errors.append("Gate %s missing TTS: %s" % [gate.id, res_path])

func _check_scenes(errors: Array[String]) -> void:
	for path in [
		"res://scenes/bootstrap/Title.tscn",
		"res://scenes/regions/SunlitHarbor.tscn",
		"res://scenes/regions/SkyGarden.tscn",
		"res://scenes/regions/MemoryMuseum.tscn",
		"res://scenes/regions/CrystalCavern.tscn",
		"res://scenes/regions/WhisperWoods.tscn",
		"res://scenes/regions/EmberFortress.tscn",
		"res://scenes/player/Player3D.tscn",
	]:
		if not ResourceLoader.exists(path):
			errors.append("Missing scene: " + path)
			continue
		var packed: PackedScene = load(path)
		if packed == null:
			errors.append("Failed to load scene: " + path)