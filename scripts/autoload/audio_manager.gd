extends Node

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "Master"
	add_child(_sfx_player)

func play_gate_voice(gate: LessonGate) -> void:
	var path := gate.voice_for_locale(LocaleManager.current_locale)
	var res_path: String = path if path.begins_with("res://") else "res://" + path
	if path.is_empty() or not ResourceLoader.exists(res_path):
		_speak_tts(gate.explanation_for_locale(LocaleManager.current_locale))
		return
	var stream: AudioStream = load(res_path)
	if stream:
		_sfx_player.stream = stream
		_sfx_player.play()

func play_correct_sfx() -> void:
	_beep(660.0, 0.12)

func play_hint_sfx() -> void:
	_beep(440.0, 0.08)

func _speak_tts(text: String) -> void:
	if text.is_empty():
		return
	var locale := "ko-KR" if LocaleManager.is_korean() else "en-US"
	DisplayServer.tts_speak(text, locale)

func _beep(freq: float, duration: float) -> void:
	var sample := AudioStreamGenerator.new()
	sample.mix_rate = 22050.0
	var player := AudioStreamPlayer.new()
	player.stream = sample
	add_child(player)
	player.play()
	var playback: AudioStreamGeneratorPlayback = player.get_stream_playback()
	var frames := int(sample.mix_rate * duration)
	for f in range(frames):
		var t := float(f) / sample.mix_rate
		playback.push_frame(Vector2(sin(t * freq * TAU), sin(t * freq * TAU)) * 0.15)
	await get_tree().create_timer(duration + 0.05).timeout
	player.queue_free()