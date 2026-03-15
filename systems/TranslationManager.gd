extends Node

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION_SETTINGS: String = "settings"
const LANGUAGE_KEY: String = "language"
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

var translations: Dictionary = {}


func _ready() -> void:
	load_translations()
	apply_saved_language(DEFAULT_LOCALE)


func load_translations() -> void:
	if not translations.is_empty():
		return

	for locale: String in SUPPORTED_LOCALES:
		var path: String = "res://localization/%s.tres" % locale
		if not ResourceLoader.exists(path):
			continue

		var resource: Resource = load(path)
		if resource is Translation:
			translations[locale] = resource
			TranslationServer.add_translation(resource)


func get_saved_language(default_language: String = DEFAULT_LOCALE) -> String:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return default_language

	var language: String = str(config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, default_language))
	if SUPPORTED_LOCALES.has(language):
		return language

	return default_language


func apply_saved_language(default_language: String = DEFAULT_LOCALE) -> void:
	set_locale(get_saved_language(default_language))


func save_language(language: String) -> void:
	if not SUPPORTED_LOCALES.has(language):
		return

	var config: ConfigFile = ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, language)
	config.save(SETTINGS_PATH)


func set_locale(locale: String) -> void:
	if translations.is_empty():
		load_translations()

	var final_locale: String = locale if translations.has(locale) else DEFAULT_LOCALE
	TranslationServer.set_locale(final_locale)
	save_language(final_locale)


func set_language(locale: String) -> void:
	set_locale(locale)


func get_translation(lang: String, key: String) -> String:
	if translations.is_empty():
		load_translations()

	if translations.has(lang):
		var translation: Translation = translations[lang]
		var text: String = translation.get_message(key)
		if text != "":
			return text

	if translations.has(DEFAULT_LOCALE):
		var fallback_translation: Translation = translations[DEFAULT_LOCALE]
		var fallback: String = fallback_translation.get_message(key)
		if fallback != "":
			return fallback

	return key
