extends Node

const SAVE_PATH := "user://save_slot_0.json"

signal saved
signal loaded

func save_game() -> void:
	var data := {
		"version": 1,
		"game_state": GameState.to_save_dict(),
		"quests": QuestManager.to_save_dict(),
		"skills": SkillManager.to_save_dict(),
		"character": CharacterManager.to_save_dict(),
		"locale": LocaleManager.current_locale,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: cannot write " + SAVE_PATH)
		return
	file.store_string(JSON.stringify(data))
	saved.emit()

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	if data.has("game_state"):
		GameState.from_save_dict(data["game_state"])
	if data.has("quests"):
		QuestManager.from_save_dict(data["quests"])
	if data.has("character"):
		CharacterManager.from_save_dict(data["character"])
	if data.has("skills"):
		SkillManager.from_save_dict(data["skills"])
	else:
		SkillManager.apply_class(CharacterManager.current_class)
	if data.has("locale"):
		LocaleManager.set_locale(str(data["locale"]))
	loaded.emit()
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	GameState.world_unlocks.clear()
	GameState.completed_gates.clear()
	GameState.mastery.clear()
	GameState.stars = 0
	QuestManager.reset()
	SkillManager.reset()
	CharacterManager.reset()