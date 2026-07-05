extends Control

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.45, 0.72, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 480)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	var title := Label.new()
	title.text = "Edu RPG — Learning Adventure"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)
	var sub := Label.new()
	sub.text = "Bilingual Learning Adventure  ·  English + Korean"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	vbox.add_child(sub)
	vbox.add_child(_band_button("Foundations (Pre-K–1)", LessonGate.AgeBand.FOUNDATIONS))
	vbox.add_child(_band_button("Explorers (Grades 2–3)", LessonGate.AgeBand.EXPLORERS))
	vbox.add_child(_band_button("Adventurers (Grades 4–5)", LessonGate.AgeBand.ADVENTURERS))
	vbox.add_child(_section("Regions"))
	vbox.add_child(_region_button("sunlit_harbor"))
	vbox.add_child(_region_button("sky_garden"))
	vbox.add_child(_region_button("memory_museum"))
	if SaveManager.has_save():
		var cont := Button.new()
		cont.text = "Continue Last Region"
		cont.add_theme_font_size_override("font_size", 18)
		cont.pressed.connect(_continue_last)
		vbox.add_child(cont)
	var locale_row := HBoxContainer.new()
	var ko_btn := Button.new()
	ko_btn.text = "한국어"
	ko_btn.pressed.connect(func(): LocaleManager.set_locale("ko"))
	var en_btn := Button.new()
	en_btn.text = "English"
	en_btn.pressed.connect(func(): LocaleManager.set_locale("en"))
	locale_row.add_child(ko_btn)
	locale_row.add_child(en_btn)
	vbox.add_child(locale_row)
	var help := Label.new()
	help.text = "WASD move · Click gates/enemies · Space jump · Shift attack · Q weapon · Ctrl crouch"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 14)
	vbox.add_child(help)

func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	return l

func _band_button(label: String, band: LessonGate.AgeBand) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.add_theme_font_size_override("font_size", 18)
	btn.pressed.connect(func():
		GameState.set_age_band(band)
		_start_game(GameState.current_region if GameState.current_region else "sunlit_harbor")
	)
	return btn

func _region_button(region_id: String) -> Button:
	var btn := Button.new()
	var loc := LocaleManager.current_locale
	btn.text = RegionRouter.display_name(region_id, loc)
	btn.add_theme_font_size_override("font_size", 18)
	btn.pressed.connect(func():
		GameState.current_region = region_id
		_start_game(region_id)
	)
	return btn

func _continue_last() -> void:
	SaveManager.load_game()
	_start_game(GameState.current_region)

func _start_game(region_id: String) -> void:
	GameState.current_region = region_id
	SaveManager.save_game()
	get_tree().change_scene_to_file(RegionRouter.scene_for(region_id))