class_name LocalizationManager
extends RefCounted

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_SETTINGS := "settings"
const LANGUAGE_KEY := "language"

const TRANSLATION_FILES: PackedStringArray = [
	"res://localization/en.tres",
	"res://localization/id.tres",
	"res://localization/hi.tres",
	"res://localization/zh.tres",
	"res://localization/fil.tres",
	"res://localization/th.tres",
	"res://localization/ja.tres",
	"res://localization/ko.tres",
	"res://localization/pt_BR.tres"
]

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

static var _translations_loaded: bool = false


static func load_translations() -> void:
	if _translations_loaded:
		return

	for translation_path in TRANSLATION_FILES:
		var translation_resource := load(translation_path) as Translation
		if translation_resource != null:
			TranslationServer.add_translation(translation_resource)

	_translations_loaded = true


static func get_saved_language(default_language: String = "en") -> String:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return default_language

	var language: String = str(config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, default_language))
	if SUPPORTED_LOCALES.has(language):
		return language

	return default_language


static func apply_saved_language(default_language: String = "en") -> void:
	var language: String = get_saved_language(default_language)
	TranslationServer.set_locale(language)


static func save_language(language: String) -> void:
	if not SUPPORTED_LOCALES.has(language):
		return

	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, language)
	config.save(SETTINGS_PATH)
