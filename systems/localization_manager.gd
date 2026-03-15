class_name LocalizationManager
extends RefCounted

const SUPPORTED_LOCALES: PackedStringArray = TranslationManager.SUPPORTED_LOCALES


static func load_translations() -> void:
	TranslationManager.load_translations()


static func get_saved_language(default_language: String = "en") -> String:
	return TranslationManager.get_saved_language(default_language)


static func apply_saved_language(default_language: String = "en") -> void:
	TranslationManager.apply_saved_language(default_language)


static func save_language(language: String) -> void:
	TranslationManager.save_language(language)


static func set_language(locale: String) -> void:
	TranslationManager.set_language(locale)
