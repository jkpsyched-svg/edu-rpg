extends Node

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GateChoice = preload("res://scripts/resources/gate_choice.gd")

signal banks_loaded(count: int)

const CSV_DIRS := [
	"res://content/curriculum/foundations/",
	"res://content/curriculum/explorers/",
	"res://content/curriculum/adventurers/",
]
const GATE_RESOURCE_DIR := "res://content/lesson_gates/"

var _gates: Array[LessonGate] = []
var _by_id: Dictionary = {}
var _by_region: Dictionary = {}

func _ready() -> void:
	load_all_banks()

func load_all_banks(force := false) -> void:
	if not force and not _gates.is_empty():
		return
	_gates.clear()
	_by_id.clear()
	_by_region.clear()
	for dir_path in CSV_DIRS:
		_load_csv_dir(dir_path)
	_load_resource_dir(GATE_RESOURCE_DIR)
	banks_loaded.emit(_gates.size())

func get_gate(id: String) -> LessonGate:
	return _by_id.get(id, null)

func get_gates_for_region(region: String, band: LessonGate.AgeBand = LessonGate.AgeBand.FOUNDATIONS) -> Array[LessonGate]:
	var result: Array[LessonGate] = []
	for gate in _gates:
		if gate.region == region and gate.age_band == band:
			result.append(gate)
	return result

func get_all_gates() -> Array[LessonGate]:
	return _gates.duplicate()

func _load_csv_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".csv"):
			_load_csv(dir_path.path_join(file_name))
		file_name = dir.get_next()
	dir.list_dir_end()

func _load_csv(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_warning("CurriculumManager: missing CSV " + path)
		return
	var text := FileAccess.get_file_as_string(path)
	var rows := _parse_csv(text)
	if rows.size() < 2:
		return
	var header: PackedStringArray = PackedStringArray(rows[0])
	for i in range(1, rows.size()):
		var row: PackedStringArray = PackedStringArray(rows[i])
		if row.is_empty() or str(row[0]).strip_edges().is_empty():
			continue
		var gate := _gate_from_csv_row(header, row)
		if gate != null:
			_register_gate(gate)

func _load_resource_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var res: Resource = load(dir_path.path_join(file_name))
			if res is LessonGate:
				_register_gate(res)
		file_name = dir.get_next()
	dir.list_dir_end()

func _register_gate(gate: LessonGate) -> void:
	if _by_id.has(gate.id):
		return
	_gates.append(gate)
	_by_id[gate.id] = gate
	if not _by_region.has(gate.region):
		_by_region[gate.region] = []
	_by_region[gate.region].append(gate)

func _gate_from_csv_row(header: PackedStringArray, row: PackedStringArray) -> LessonGate:
	var map: Dictionary = {}
	for i in range(mini(header.size(), row.size())):
		map[header[i]] = row[i]
	var gate := LessonGate.new()
	gate.id = str(map.get("id", ""))
	if gate.id.is_empty():
		return null
	gate.age_band = LessonGate.age_band_from_string(str(map.get("age_band", "foundations")))
	gate.subject = str(map.get("subject", ""))
	gate.region = str(map.get("region", ""))
	gate.prompt_ko = str(map.get("prompt_ko", ""))
	gate.prompt_en = str(map.get("prompt_en", ""))
	gate.hint_ko = str(map.get("hint_ko", ""))
	gate.hint_en = str(map.get("hint_en", ""))
	gate.explanation_ko = str(map.get("explanation_ko", map.get("lesson_ko", "")))
	gate.explanation_en = str(map.get("explanation_en", map.get("lesson_en", "")))
	gate.scaffold_type = LessonGate.scaffold_from_string(str(map.get("scaffold_type", "none")))
	gate.voice_ko = str(map.get("voice_ko", ""))
	gate.voice_en = str(map.get("voice_en", ""))
	gate.reward_type = LessonGate.reward_from_string(str(map.get("reward_type", "world_unlock")))
	gate.reward_value = str(map.get("reward_value", ""))
	gate.gate_visual = str(map.get("gate_visual", ""))
	for n in range(1, 5):
		var ko_key := "choice_%d_ko" % n
		var en_key := "choice_%d_en" % n
		var correct_key := "choice_%d_correct" % n
		if not map.has(ko_key):
			continue
		var ko := str(map[ko_key])
		if ko.is_empty():
			continue
		var choice := GateChoice.new()
		choice.text_ko = ko
		choice.text_en = str(map.get(en_key, ko))
		choice.correct = _truthy(str(map.get(correct_key, "false")))
		gate.choices.append(choice)
	return gate

func _truthy(value: String) -> bool:
	return ["true", "1", "yes"].has(value.strip_edges().to_lower())

func _parse_csv(text: String) -> Array:
	var rows: Array = []
	var row: Array = []
	var cell := ""
	var in_quotes := false
	var i := 0
	while i < text.length():
		var ch: String = text[i]
		if in_quotes:
			if ch == "\"" and i + 1 < text.length() and text[i + 1] == "\"":
				cell += "\""
				i += 1
			elif ch == "\"":
				in_quotes = false
			else:
				cell += ch
		elif ch == "\"":
			in_quotes = true
		elif ch == ",":
			row.append(cell)
			cell = ""
		elif ch == "\n" or ch == "\r":
			if ch == "\r" and i + 1 < text.length() and text[i + 1] == "\n":
				i += 1
			row.append(cell)
			var has_content := false
			for c in row:
				if str(c).length() > 0:
					has_content = true
					break
			if has_content:
				rows.append(row)
			row = []
			cell = ""
		else:
			cell += ch
		i += 1
	if cell.length() > 0 or row.size() > 0:
		row.append(cell)
		rows.append(row)
	return rows