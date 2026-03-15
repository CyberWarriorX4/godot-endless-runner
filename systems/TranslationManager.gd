class_name TranslationManager
extends Node

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION_SETTINGS: String = "settings"
const LANGUAGE_KEY: String = "language"
const TRANSLATION_DIR: String = "res://localization"
const DEFAULT_LOCALE: String = "en"

const SUPPORTED_LOCALES: PackedStringArray = [
	"en",
	"id",
	"hi",
	"zh",
	"fil",
	"th",
	"ja",
	"ko",
	"pt_BR"
]

const REQUIRED_DEFAULT_MESSAGES: Dictionary = {
	"menu_title": "Endless Runner",
	"play": "Play",
	"shop": "Shop",
	"leaderboard": "Leaderboard",
	"settings": "Settings",
	"exit": "Exit",
	"music_volume": "Music Volume",
	"sfx_volume": "SFX Volume",
	"language": "Language",
	"control": "Control",
	"back": "Back"
}

var _translations_loaded: bool = false
var _messages_by_locale: Dictionary = {}


func _ready() -> void:
	load_translations()
	apply_saved_language(DEFAULT_LOCALE)


func load_translations() -> void:
	if _translations_loaded:
		return

	var dir: DirAccess = DirAccess.open(TRANSLATION_DIR)
	if dir:
		dir.list_dir_begin()
		var file_name: String = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var file_path: String = "%s/%s" % [TRANSLATION_DIR, file_name]
				_register_translation_file(file_path)
			file_name = dir.get_next()
		dir.list_dir_end()

	_ensure_default_locale_translation()
	_translations_loaded = true


func get_saved_language(default_language: String = DEFAULT_LOCALE) -> String:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return default_language

	var language: String = str(config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, default_language))
	if _has_locale(language):
		return language

	return default_language


func apply_saved_language(default_language: String = DEFAULT_LOCALE) -> void:
	set_locale(get_saved_language(default_language))


func save_language(language: String) -> void:
	if not _has_locale(language):
		return

	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, language)
	config.save(SETTINGS_PATH)


func set_locale(locale: String) -> void:
	if not _translations_loaded:
		load_translations()

	var final_locale: String = locale
	if not _has_locale(final_locale):
		final_locale = DEFAULT_LOCALE

	TranslationServer.set_locale(final_locale)
	save_language(final_locale)


func set_language(locale: String) -> void:
	set_locale(locale)


func get_translation(key: String) -> String:
	if not _translations_loaded:
		load_translations()

	var locale: String = TranslationServer.get_locale()
	if _messages_by_locale.has(locale):
		var locale_messages: Dictionary = _messages_by_locale[locale]
		if locale_messages.has(key):
			return str(locale_messages[key])

	if _messages_by_locale.has(DEFAULT_LOCALE):
		var fallback_messages: Dictionary = _messages_by_locale[DEFAULT_LOCALE]
		if fallback_messages.has(key):
			return str(fallback_messages[key])

	return key


func _register_translation_file(file_path: String) -> void:
	var resource: Resource = load(file_path)
	if not (resource is Translation):
		return

	var translation: Translation = resource
	var locale: String = translation.locale
	if locale == "" or not SUPPORTED_LOCALES.has(locale):
		return

	TranslationServer.add_translation(translation)

	var messages: Dictionary = {}
	for message_key: StringName in translation.get_message_list():
		messages[str(message_key)] = translation.get_message(message_key)
	_messages_by_locale[locale] = messages


func _ensure_default_locale_translation() -> void:
	if _messages_by_locale.has(DEFAULT_LOCALE):
		return

	var translation: Translation = Translation.new()
	translation.locale = DEFAULT_LOCALE

	var default_messages: Dictionary = {}
	for message_key: String in REQUIRED_DEFAULT_MESSAGES.keys():
		var message_value: String = str(REQUIRED_DEFAULT_MESSAGES[message_key])
		translation.add_message(message_key, message_value)
		default_messages[message_key] = message_value

	TranslationServer.add_translation(translation)
	_messages_by_locale[DEFAULT_LOCALE] = default_messages


func _has_locale(locale: String) -> bool:
	return _messages_by_locale.has(locale) or locale == DEFAULT_LOCALE
