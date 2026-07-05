extends CanvasLayer

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")
const GateController = preload("res://scripts/gates/gate_controller.gd")

signal gate_choice_picked(index: int)
signal gate_continue_pressed
signal locale_toggle_requested

var hud_label: Label
var toast_label: Label
var gate_panel: PanelContainer
var gate_title: Label
var gate_prompt: Label
var gate_prompt_sub: Label
var gate_choices: VBoxContainer
var gate_feedback: Label
var gate_continue: Button
var locale_button: Button
var companion_row: HBoxContainer
var skill_bar: HBoxContainer
var dialog_panel: PanelContainer
var dialog_title: Label
var dialog_body: Label
var dialog_next: Button
var _skill_slot_panels: Array[PanelContainer] = []
var _dialog_lines: PackedStringArray = []
var _dialog_index := 0
var _dialog_npc: Node = null

var _gate_controller: Node
var _companion_hint_shown := false

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_gate_controller = GateController.new()
	add_child(_gate_controller)
	_gate_controller.gate_opened.connect(_on_gate_opened)
	_gate_controller.answer_submitted.connect(_on_answer_submitted)
	_build_hud()
	_build_gate_panel()
	_build_skill_bar()
	_build_dialog_panel()
	_build_companion_row()
	LocaleManager.locale_changed.connect(_refresh_hud)
	CharacterManager.class_changed.connect(func(_c): _refresh_hud())
	GameState.stars_changed.connect(func(_s): _refresh_hud())
	GameState.unlock_changed.connect(func(_u): _refresh_companion_row())
	GameState.band_changed.connect(func(_b): _refresh_companion_row())
	CompanionManager.ability_unlocked.connect(func(_a): _refresh_companion_row())
	SkillManager.bar_changed.connect(_refresh_skill_bar)
	SkillManager.active_slot_changed.connect(func(_s): _refresh_skill_bar())
	SkillManager.skill_learned.connect(_on_skill_learned)
	_refresh_hud()
	_refresh_companion_row()
	_refresh_skill_bar()

func get_gate_controller() -> Node:
	return _gate_controller

func show_toast(ko: String, en: String) -> void:
	toast_label.text = ko if LocaleManager.is_korean() else en
	var t := get_tree().create_timer(2.5)
	t.timeout.connect(func(): toast_label.text = "")

func show_dialog(npc: Node) -> void:
	if npc == null or not npc.has_method("get_dialog_lines"):
		return
	_dialog_npc = npc
	_dialog_lines = npc.get_dialog_lines()
	_dialog_index = 0
	dialog_panel.visible = true
	dialog_title.text = npc.get_display_name() if npc.has_method("get_display_name") else "NPC"
	_advance_dialog_line()

func close_dialog() -> void:
	dialog_panel.visible = false
	_dialog_npc = null
	_dialog_lines = []
	_dialog_index = 0

func _advance_dialog_line() -> void:
	if _dialog_index >= _dialog_lines.size():
		close_dialog()
		return
	dialog_body.text = _dialog_lines[_dialog_index]
	_dialog_index += 1
	dialog_next.text = "Next" if not LocaleManager.is_korean() else "다음"
	if _dialog_index >= _dialog_lines.size():
		dialog_next.text = "Close" if not LocaleManager.is_korean() else "닫기"

func open_gate(gate: LessonGate) -> void:
	_companion_hint_shown = false
	_gate_controller.open(gate)
	get_tree().paused = true

func close_gate() -> void:
	_gate_controller.close()
	gate_panel.visible = false
	get_tree().paused = false

func _build_hud() -> void:
	hud_label = Label.new()
	hud_label.position = Vector2(16, 12)
	hud_label.add_theme_font_size_override("font_size", 24)
	add_child(hud_label)
	toast_label = Label.new()
	toast_label.position = Vector2(16, 44)
	toast_label.add_theme_font_size_override("font_size", 20)
	toast_label.modulate = Color(0.4, 0.85, 0.55)
	add_child(toast_label)
	locale_button = Button.new()
	locale_button.text = "KO/EN"
	locale_button.position = Vector2(1180, 12)
	locale_button.pressed.connect(func():
		LocaleManager.toggle_locale()
		locale_toggle_requested.emit()
		_refresh_hud()
	)
	add_child(locale_button)
	var help_btn := Button.new()
	help_btn.text = "?"
	help_btn.position = Vector2(1110, 12)
	help_btn.tooltip_text = "F1–F5 skills · Right-click use · Shift+F1–F5 change skill in slot"
	help_btn.pressed.connect(_show_help)
	add_child(help_btn)

func _show_help() -> void:
	show_toast(
		"F1–F5 스킬 선택 · 우클릭 스킬 사용 · Shift+F1–F5 슬롯에 스킬 바꾸기 · WASD 이동 · 클릭 대화/공격",
		"Pick class on title · F1–F5 skills · Right-click VFX attack · Click/E talk to NPCs · WASD move",
	)

func _refresh_hud() -> void:
	var band := LessonGate.age_band_to_string(GameState.age_band)
	var region := RegionRouter.display_name(GameState.current_region, LocaleManager.current_locale)
	var loc := LocaleManager.current_locale
	var cls := CharacterManager.label_for("", loc)
	var role := CharacterManager.role_for("", loc)
	hud_label.text = "%s %s (%s)  |  %s  |  ⭐ %d  |  %s" % [
		CharacterManager.icon_for(),
		cls,
		role,
		CharacterManager.build_summary("", loc),
		GameState.stars,
		region,
	]

func _build_gate_panel() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	gate_panel = PanelContainer.new()
	gate_panel.custom_minimum_size = Vector2(640, 420)
	gate_panel.visible = false
	center.add_child(gate_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	gate_panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	gate_title = Label.new()
	gate_title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(gate_title)
	gate_prompt = Label.new()
	gate_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gate_prompt.add_theme_font_size_override("font_size", 28)
	vbox.add_child(gate_prompt)
	gate_prompt_sub = Label.new()
	gate_prompt_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gate_prompt_sub.add_theme_font_size_override("font_size", 18)
	gate_prompt_sub.modulate = Color(0.75, 0.8, 0.9)
	vbox.add_child(gate_prompt_sub)
	gate_choices = VBoxContainer.new()
	gate_choices.add_theme_constant_override("separation", 8)
	vbox.add_child(gate_choices)
	gate_feedback = Label.new()
	gate_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gate_feedback.add_theme_font_size_override("font_size", 22)
	gate_feedback.modulate = Color(1.0, 0.92, 0.5)
	vbox.add_child(gate_feedback)
	gate_continue = Button.new()
	gate_continue.text = "Continue"
	gate_continue.custom_minimum_size = Vector2(0, 48)
	gate_continue.visible = false
	gate_continue.pressed.connect(_on_continue)
	vbox.add_child(gate_continue)

func _on_gate_opened(gate: LessonGate) -> void:
	gate_panel.visible = true
	gate_feedback.text = ""
	gate_continue.visible = false
	gate_title.text = gate.gate_visual if not gate.gate_visual.is_empty() else "✨ Lesson Gate"
	_populate_prompt(gate)
	_populate_choices(gate)

func _populate_prompt(gate: LessonGate) -> void:
	if LocaleManager.is_korean():
		gate_prompt.text = gate.prompt_ko
		gate_prompt_sub.text = gate.prompt_en
	else:
		gate_prompt.text = gate.prompt_en
		gate_prompt_sub.text = gate.prompt_ko

func _populate_choices(gate: LessonGate) -> void:
	for child in gate_choices.get_children():
		child.queue_free()
	for i in range(gate.choices.size()):
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 20)
		btn.custom_minimum_size = Vector2(0, 48)
		btn.text = gate.choice_text_for_locale(i, LocaleManager.current_locale)
		var idx := i
		btn.pressed.connect(func(): _pick_choice(idx))
		gate_choices.add_child(btn)

func _pick_choice(index: int) -> void:
	var result: Dictionary = _gate_controller.submit_answer(index)
	if not result.get("handled", false):
		return
	if result.get("correct", false):
		gate_feedback.text = "🎉 " + (
			"맞았어요! 세상이 조금 더 밝아졌어요." if LocaleManager.is_korean()
			else "Correct! The world grows a little brighter."
		)
		gate_continue.visible = true
		gate_continue.text = "Continue" if not LocaleManager.is_korean() else "계속"
		for child in gate_choices.get_children():
			child.disabled = true
	else:
		var msg_ko: String = result.get("message_ko", "")
		var msg_en: String = result.get("message_en", "")
		gate_feedback.text = msg_ko if LocaleManager.is_korean() else msg_en
		var active_gate: LessonGate = _gate_controller.gate
		if result.get("phase", "") == "scaffold" and active_gate != null and active_gate.scaffold_type == LessonGate.ScaffoldType.COUNT_OBJECTS:
			gate_feedback.text += "\n🔢 " + (
				"하나씩 세어 볼까요?" if LocaleManager.is_korean() else "Let's count together!"
			)
	gate_choice_picked.emit(index)

func _on_continue() -> void:
	close_gate()
	gate_continue_pressed.emit()

func _on_answer_submitted(correct: bool) -> void:
	if correct:
		show_toast("보상을 받았어요!", "You earned a reward!")
	_refresh_companion_row()

func _build_dialog_panel() -> void:
	dialog_panel = PanelContainer.new()
	dialog_panel.position = Vector2(220, 460)
	dialog_panel.custom_minimum_size = Vector2(840, 110)
	dialog_panel.visible = false
	add_child(dialog_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	dialog_panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)
	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_col)
	dialog_title = Label.new()
	dialog_title.add_theme_font_size_override("font_size", 18)
	text_col.add_child(dialog_title)
	dialog_body = Label.new()
	dialog_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_body.add_theme_font_size_override("font_size", 22)
	text_col.add_child(dialog_body)
	dialog_next = Button.new()
	dialog_next.custom_minimum_size = Vector2(90, 48)
	dialog_next.pressed.connect(_advance_dialog_line)
	row.add_child(dialog_next)

func _build_skill_bar() -> void:
	skill_bar = HBoxContainer.new()
	skill_bar.position = Vector2(340, 588)
	skill_bar.add_theme_constant_override("separation", 8)
	add_child(skill_bar)
	_skill_slot_panels.clear()
	for i in SkillManager.SLOT_COUNT:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(112, 64)
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_bottom", 4)
		panel.add_child(margin)
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		margin.add_child(vbox)
		var key_lbl := Label.new()
		key_lbl.name = "Key"
		key_lbl.add_theme_font_size_override("font_size", 12)
		key_lbl.text = "F%d" % (i + 1)
		vbox.add_child(key_lbl)
		var icon_lbl := Label.new()
		icon_lbl.name = "Icon"
		icon_lbl.add_theme_font_size_override("font_size", 22)
		icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(icon_lbl)
		var name_lbl := Label.new()
		name_lbl.name = "SkillName"
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		vbox.add_child(name_lbl)
		skill_bar.add_child(panel)
		_skill_slot_panels.append(panel)

func _refresh_skill_bar() -> void:
	if skill_bar == null:
		return
	for i in _skill_slot_panels.size():
		var panel := _skill_slot_panels[i]
		var skill_id: String = SkillManager.bar[i] if i < SkillManager.bar.size() else ""
		var icon_lbl: Label = panel.find_child("Icon", true, false)
		var name_lbl: Label = panel.find_child("SkillName", true, false)
		if icon_lbl:
			icon_lbl.text = SkillManager.icon_for(skill_id) if not skill_id.is_empty() else "·"
		if name_lbl:
			name_lbl.text = SkillManager.label_for(skill_id)
		if i == SkillManager.active_slot:
			panel.modulate = Color(1.0, 1.0, 0.75)
		else:
			panel.modulate = Color(0.82, 0.86, 0.92)

func _on_skill_learned(skill_id: String) -> void:
	var en := "Learned: %s! (Shift+F1–F5 to assign)" % SkillManager.label_for(skill_id, "en")
	var ko := "배움: %s! (Shift+F1–F5로 슬롯에 넣기)" % SkillManager.label_for(skill_id, "ko")
	show_toast(ko, en)
	_refresh_skill_bar()

func _build_companion_row() -> void:
	companion_row = HBoxContainer.new()
	companion_row.position = Vector2(16, 668)
	companion_row.add_theme_constant_override("separation", 8)
	add_child(companion_row)

func _refresh_companion_row() -> void:
	if companion_row == null:
		return
	for child in companion_row.get_children():
		child.queue_free()
	for ability_id in CompanionManager.get_available_abilities():
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 16)
		btn.text = CompanionManager.label_for(ability_id, LocaleManager.current_locale)
		btn.pressed.connect(func(): _use_companion(ability_id))
		companion_row.add_child(btn)

func _use_companion(ability_id: String) -> void:
	if not gate_panel.visible:
		show_toast("게이트를 열 때 사용해요.", "Use while a lesson gate is open.")
		return
	if CompanionManager.use_ability(ability_id, self):
		_refresh_companion_row()

func apply_companion_effect(effect: String) -> void:
	var active_gate: LessonGate = _gate_controller.gate
	if active_gate == null:
		return
	match effect:
		"show_hint_early":
			gate_feedback.text = active_gate.hint_ko if LocaleManager.is_korean() else active_gate.hint_en
			_companion_hint_shown = true
		"slow_pace":
			var prefix_ko := "천천히 생각해 봐요. "
			var prefix_en := "Take your time. "
			if LocaleManager.is_korean():
				gate_feedback.text = prefix_ko + active_gate.explanation_ko
			else:
				gate_feedback.text = prefix_en + active_gate.explanation_en
			AudioManager.play_gate_voice(active_gate)
		"play_explanation":
			if LocaleManager.is_korean():
				gate_feedback.text = active_gate.explanation_ko
			else:
				gate_feedback.text = active_gate.explanation_en
			AudioManager.play_gate_voice(active_gate)