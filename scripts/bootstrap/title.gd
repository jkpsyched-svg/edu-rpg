extends Control

const LessonGate = preload("res://scripts/resources/lesson_gate.gd")

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.45, 0.72, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var center := CenterContainer.new()
	center.custom_minimum_size = Vector2(1280, 820)
	scroll.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 760)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	var title := Label.new()
	title.text = "Edu RPG — Learning Adventure"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)
	var sub := Label.new()
	sub.text = "Pick class · Pick region · Learn & fight!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	vbox.add_child(sub)
	vbox.add_child(_section("Character Class"))
	var class_grid := GridContainer.new()
	class_grid.columns = 4
	class_grid.add_theme_constant_override("h_separation", 6)
	class_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(class_grid)
	for class_id in CharacterManager.CLASS_IDS:
		class_grid.add_child(_class_button(class_id))
	vbox.add_child(_class_detail_panel())
	vbox.add_child(_section("Age Band"))
	vbox.add_child(_band_button("Foundations (Pre-K–1)", LessonGate.AgeBand.FOUNDATIONS))
	vbox.add_child(_band_button("Explorers (Grades 2–3)", LessonGate.AgeBand.EXPLORERS))
	vbox.add_child(_band_button("Adventurers (Grades 4–5)", LessonGate.AgeBand.ADVENTURERS))
	vbox.add_child(_section("Regions"))
	for region_id in RegionRouter.all_region_ids():
		vbox.add_child(_region_button(region_id))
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
	help.text = "7 classes · F1–F5 skills · Right-click magic · Click/E talk · WASD move"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 14)
	vbox.add_child(help)

func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	return l

func _class_detail_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "ClassDetail"
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)
	var title_lbl := Label.new()
	title_lbl.name = "ClassTitle"
	title_lbl.add_theme_font_size_override("font_size", 17)
	vbox.add_child(title_lbl)
	var role_lbl := Label.new()
	role_lbl.name = "ClassRole"
	role_lbl.add_theme_font_size_override("font_size", 14)
	role_lbl.modulate = Color(0.75, 0.85, 1.0)
	vbox.add_child(role_lbl)
	var tag_lbl := Label.new()
	tag_lbl.name = "ClassTagline"
	tag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(tag_lbl)
	var stats_lbl := Label.new()
	stats_lbl.name = "ClassStats"
	stats_lbl.add_theme_font_size_override("font_size", 13)
	stats_lbl.modulate = Color(0.9, 0.85, 0.55)
	vbox.add_child(stats_lbl)
	var refresh := func():
		var loc := LocaleManager.current_locale
		title_lbl.text = "%s %s" % [CharacterManager.icon_for(), CharacterManager.label_for("", loc)]
		role_lbl.text = CharacterManager.role_for("", loc)
		tag_lbl.text = CharacterManager.tagline_for("", loc)
		stats_lbl.text = CharacterManager.build_summary("", loc)
	refresh.call()
	CharacterManager.class_changed.connect(func(_id): refresh.call())
	LocaleManager.locale_changed.connect(func(_l): refresh.call())
	return panel

func _class_button(class_id: String) -> Button:
	var btn := Button.new()
	btn.text = "%s %s" % [CharacterManager.icon_for(class_id), CharacterManager.label_for(class_id, LocaleManager.current_locale)]
	btn.add_theme_font_size_override("font_size", 14)
	btn.tooltip_text = CharacterManager.tagline_for(class_id, "en")
	btn.pressed.connect(func():
		CharacterManager.set_class(class_id)
		btn.text = "%s %s ✓" % [CharacterManager.icon_for(class_id), CharacterManager.label_for(class_id, LocaleManager.current_locale)]
	)
	return btn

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
	btn.text = RegionRouter.display_name(region_id, LocaleManager.current_locale)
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