class_name LessonGate
extends Resource

const GateChoice = preload("res://scripts/resources/gate_choice.gd")

enum AgeBand { FOUNDATIONS, EXPLORERS, ADVENTURERS }
enum ScaffoldType { NONE, COUNT_OBJECTS, HIGHLIGHT, SLOW_PACE, WORKED_EXAMPLE }
enum RewardType { WORLD_UNLOCK, COMPANION, ITEM, STARS }

@export var id: String = ""
@export var age_band: AgeBand = AgeBand.FOUNDATIONS
@export var subject: String = ""
@export var region: String = ""
@export var prompt_ko: String = ""
@export var prompt_en: String = ""
@export var choices: Array[GateChoice] = []
@export var hint_ko: String = ""
@export var hint_en: String = ""
@export var explanation_ko: String = ""
@export var explanation_en: String = ""
@export var scaffold_type: ScaffoldType = ScaffoldType.NONE
@export var voice_ko: String = ""
@export var voice_en: String = ""
@export var reward_type: RewardType = RewardType.WORLD_UNLOCK
@export var reward_value: String = ""
@export var gate_visual: String = ""
@export var standard_refs: PackedStringArray = []

static func age_band_from_string(s: String) -> AgeBand:
	match s.to_lower():
		"foundations", "kinder":
			return AgeBand.FOUNDATIONS
		"explorers", "elementary_low":
			return AgeBand.EXPLORERS
		"adventurers", "elementary_high":
			return AgeBand.ADVENTURERS
		_:
			return AgeBand.FOUNDATIONS

static func age_band_to_string(band: AgeBand) -> String:
	match band:
		AgeBand.FOUNDATIONS:
			return "foundations"
		AgeBand.EXPLORERS:
			return "explorers"
		AgeBand.ADVENTURERS:
			return "adventurers"
		_:
			return "foundations"

static func scaffold_from_string(s: String) -> ScaffoldType:
	match s.to_lower():
		"count_objects":
			return ScaffoldType.COUNT_OBJECTS
		"highlight":
			return ScaffoldType.HIGHLIGHT
		"slow_pace":
			return ScaffoldType.SLOW_PACE
		"worked_example":
			return ScaffoldType.WORKED_EXAMPLE
		_:
			return ScaffoldType.NONE

static func reward_from_string(s: String) -> RewardType:
	match s.to_lower():
		"companion":
			return RewardType.COMPANION
		"item":
			return RewardType.ITEM
		"stars":
			return RewardType.STARS
		_:
			return RewardType.WORLD_UNLOCK

func correct_index() -> int:
	for i in range(choices.size()):
		if choices[i].correct:
			return i
	return -1

func prompt_for_locale(locale: String) -> String:
	return prompt_ko if locale == "ko" else prompt_en

func hint_for_locale(locale: String) -> String:
	return hint_ko if locale == "ko" else hint_en

func explanation_for_locale(locale: String) -> String:
	return explanation_ko if locale == "ko" else explanation_en

func choice_text_for_locale(index: int, locale: String) -> String:
	if index < 0 or index >= choices.size():
		return ""
	var c: GateChoice = choices[index]
	return c.text_ko if locale == "ko" else c.text_en

func voice_for_locale(locale: String) -> String:
	return voice_ko if locale == "ko" else voice_en