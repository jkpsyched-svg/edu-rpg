extends Node

signal locale_changed(locale: String)

var current_locale: String = "en"

func _ready() -> void:
	_apply_locale(current_locale)

func set_locale(locale: String) -> void:
	if locale != "ko" and locale != "en":
		push_warning("LocaleManager: unsupported locale " + locale)
		return
	current_locale = locale
	_apply_locale(locale)
	locale_changed.emit(locale)

func toggle_locale() -> void:
	set_locale("en" if current_locale == "ko" else "ko")

func tr_ui(key: String) -> String:
	return TranslationServer.translate(key)

func is_korean() -> bool:
	return current_locale == "ko"

func _apply_locale(locale: String) -> void:
	TranslationServer.set_locale(locale)