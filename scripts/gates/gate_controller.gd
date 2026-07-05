extends Node

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

## Three-layer gate FSM: ATTEMPT -> SCAFFOLD -> EXPLANATION -> RETRY (on wrong)
## Correct path: REWARD -> WORLD_CHANGE

enum GatePhase { IDLE, ATTEMPT, SCAFFOLD, EXPLANATION, REWARD }

signal gate_opened(gate: LessonGate)
signal gate_closed
signal phase_changed(phase: GatePhase)
signal answer_submitted(correct: bool)

var gate: LessonGate
var phase: GatePhase = GatePhase.IDLE
var _wrong_count: int = 0

func open(gate_data: LessonGate) -> void:
	gate = gate_data
	_wrong_count = 0
	_set_phase(GatePhase.ATTEMPT)
	gate_opened.emit(gate)

func close() -> void:
	gate = null
	_set_phase(GatePhase.IDLE)
	gate_closed.emit()

func submit_answer(choice_index: int) -> Dictionary:
	if gate == null or phase == GatePhase.IDLE or phase == GatePhase.REWARD:
		return {"handled": false}
	var correct := choice_index == gate.correct_index()
	answer_submitted.emit(correct)
	if correct:
		_grant_reward()
		return {"handled": true, "correct": true, "phase": "reward"}
	_wrong_count += 1
	if phase == GatePhase.ATTEMPT:
		_set_phase(GatePhase.SCAFFOLD)
		AudioManager.play_hint_sfx()
		return {
			"handled": true,
			"correct": false,
			"phase": "scaffold",
			"message_ko": gate.hint_ko,
			"message_en": gate.hint_en,
			"scaffold": gate.scaffold_type,
		}
	if phase == GatePhase.SCAFFOLD:
		_set_phase(GatePhase.EXPLANATION)
		AudioManager.play_gate_voice(gate)
		return {
			"handled": true,
			"correct": false,
			"phase": "explanation",
			"message_ko": gate.explanation_ko,
			"message_en": gate.explanation_en,
		}
	_set_phase(GatePhase.ATTEMPT)
	return {
		"handled": true,
		"correct": false,
		"phase": "retry",
		"message_ko": "다시 도전해 볼까요?",
		"message_en": "Let's try again!",
	}

func _grant_reward() -> void:
	_set_phase(GatePhase.REWARD)
	AudioManager.play_correct_sfx()
	QuestManager.on_gate_completed(gate)
	SkillManager.on_gate_completed(gate.id)
	GameState.add_stars(5)

func _set_phase(new_phase: GatePhase) -> void:
	phase = new_phase
	phase_changed.emit(phase)