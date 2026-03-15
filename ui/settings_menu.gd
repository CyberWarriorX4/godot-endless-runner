extends CanvasLayer

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION_AUDIO: String = "audio"
const SECTION_GAMEPLAY: String = "gameplay"
const SECTION_SETTINGS: String = "settings"
const LANGUAGE_KEY: String = "language"

const LANGUAGE_NAMES: PackedStringArray = [
	"English",
	"Bahasa Indonesia",
	"हिन्दी",
	"中文",
	"Filipino",
	"ไทย",
	"日本語",
	"한국어",
	"Português (Brasil)"
]

@onready var translation_manager: TranslationManager = preload("res://systems/TranslationManager.gd").new()

@onready var settings_title: Label = get_node_or_null("Panel/VBoxContainer/SettingsTitle")
@onready var music_label: Label = get_node_or_null("Panel/VBoxContainer/MusicLabel")
@onready var sfx_label: Label = get_node_or_null("Panel/VBoxContainer/SFXLabel")
@onready var language_label: Label = get_node_or_null("Panel/VBoxContainer/LanguageLabel")
@onready var control_label: Label = get_node_or_null("Panel/VBoxContainer/ControlLabel")

@onready var music_slider: HSlider = get_node_or_null("Panel/VBoxContainer/MusicSlider")
@onready var sfx_slider: HSlider = get_node_or_null("Panel/VBoxContainer/SFXSlider")
@onready var language_selector: OptionButton = get_node_or_null("Panel/VBoxContainer/LanguageSelector")
@onready var control_selector: OptionButton = get_node_or_null("Panel/VBoxContainer/ControlSelector")
@onready var back_button: Button = get_node_or_null("Panel/VBoxContainer/BackButton")

@onready var background_music: AudioStreamPlayer = get_node_or_null("BackgroundMusic")
@onready var button_sfx: AudioStreamPlayer = get_node_or_null("ButtonSFX")

var _config: ConfigFile = ConfigFile.new()


func _ready() -> void:
	translation_manager.load_translations()
	translation_manager.apply_saved_language()

	_setup_sliders()
	_setup_selectors()
	_load_settings()
	_connect_signals()
	_apply_translations()
	_play_background_music()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_apply_translations()


func _setup_sliders() -> void:
	if music_slider:
		music_slider.min_value = 0.0
		music_slider.max_value = 1.0
		music_slider.step = 0.01

	if sfx_slider:
		sfx_slider.min_value = 0.0
		sfx_slider.max_value = 1.0
		sfx_slider.step = 0.01


func _setup_selectors() -> void:
	if language_selector:
		language_selector.clear()
		for language_name: String in LANGUAGE_NAMES:
			language_selector.add_item(language_name)

	if control_selector:
		control_selector.clear()
		control_selector.add_item(translation_manager.get_translation("control_tap"))
		control_selector.add_item(translation_manager.get_translation("control_swipe"))
		control_selector.add_item(translation_manager.get_translation("control_keyboard"))


func _connect_signals() -> void:
	if music_slider and not music_slider.value_changed.is_connected(_on_music_slider_value_changed):
		music_slider.value_changed.connect(_on_music_slider_value_changed)
	if sfx_slider and not sfx_slider.value_changed.is_connected(_on_sfx_slider_value_changed):
		sfx_slider.value_changed.connect(_on_sfx_slider_value_changed)
	if language_selector and not language_selector.item_selected.is_connected(_on_language_selected):
		language_selector.item_selected.connect(_on_language_selected)
	if control_selector and not control_selector.item_selected.is_connected(_on_control_selector_item_selected):
		control_selector.item_selected.connect(_on_control_selector_item_selected)
	if back_button and not back_button.pressed.is_connected(_on_back_button_pressed):
		back_button.pressed.connect(_on_back_button_pressed)


func _load_settings() -> void:
	var load_result: int = _config.load(SETTINGS_PATH)
	if load_result != OK:
		_set_default_settings()

	var music_value: float = float(_config.get_value(SECTION_AUDIO, "music_volume", 0.7))
	var sfx_value: float = float(_config.get_value(SECTION_AUDIO, "sfx_volume", 0.8))
	var language: String = str(_config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, TranslationManager.DEFAULT_LOCALE))
	var control: String = str(_config.get_value(SECTION_GAMEPLAY, "control_method", "tap"))

	if music_slider:
		music_slider.value = clampf(music_value, 0.0, 1.0)
	if sfx_slider:
		sfx_slider.value = clampf(sfx_value, 0.0, 1.0)
	_set_language_by_locale(language)
	_set_control_by_id(control)

	_apply_music_volume(clampf(music_value, 0.0, 1.0))
	_apply_sfx_volume(clampf(sfx_value, 0.0, 1.0))


func _set_default_settings() -> void:
	_config.set_value(SECTION_AUDIO, "music_volume", 0.7)
	_config.set_value(SECTION_AUDIO, "sfx_volume", 0.8)
	_config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, TranslationManager.DEFAULT_LOCALE)
	_config.set_value(SECTION_GAMEPLAY, "control_method", "tap")
	_config.save(SETTINGS_PATH)


func _set_control_by_id(control_id: String) -> void:
	if not control_selector:
		return

	var control_ids: PackedStringArray = ["tap", "swipe", "keyboard"]
	var index: int = control_ids.find(control_id)
	if index == -1:
		index = 0
	control_selector.select(index)


func _set_language_by_locale(locale: String) -> void:
	if not language_selector:
		return

	var index: int = TranslationManager.SUPPORTED_LOCALES.find(locale)
	if index == -1:
		index = 0
	language_selector.select(index)


func _apply_translations() -> void:
	if settings_title:
		settings_title.text = translation_manager.get_translation("settings")
	if music_label:
		music_label.text = translation_manager.get_translation("music_volume")
	if sfx_label:
		sfx_label.text = translation_manager.get_translation("sfx_volume")
	if language_label:
		language_label.text = translation_manager.get_translation("language")
	if control_label:
		control_label.text = translation_manager.get_translation("control")
	if back_button:
		back_button.text = translation_manager.get_translation("back")

	if control_selector:
		var selected_control: int = control_selector.selected
		control_selector.set_item_text(0, translation_manager.get_translation("control_tap"))
		control_selector.set_item_text(1, translation_manager.get_translation("control_swipe"))
		control_selector.set_item_text(2, translation_manager.get_translation("control_keyboard"))
		if selected_control >= 0:
			control_selector.select(selected_control)


func _apply_music_volume(value: float) -> void:
	if background_music:
		background_music.volume_db = linear_to_db(max(value, 0.001))


func _apply_sfx_volume(value: float) -> void:
	if button_sfx:
		button_sfx.volume_db = linear_to_db(max(value, 0.001))


func _play_background_music() -> void:
	if background_music and not background_music.playing and background_music.stream != null:
		background_music.play()


func _save_settings() -> void:
	_config.save(SETTINGS_PATH)


func _on_music_slider_value_changed(value: float) -> void:
	_apply_music_volume(value)
	_config.set_value(SECTION_AUDIO, "music_volume", value)
	_save_settings()


func _on_sfx_slider_value_changed(value: float) -> void:
	_apply_sfx_volume(value)
	_config.set_value(SECTION_AUDIO, "sfx_volume", value)
	_save_settings()


func _on_language_selected(index: int) -> void:
	if index < 0 or index >= TranslationManager.SUPPORTED_LOCALES.size():
		return

	var locale: String = TranslationManager.SUPPORTED_LOCALES[index]
	translation_manager.set_locale(locale)
	_play_button_sfx()


func _on_control_selector_item_selected(index: int) -> void:
	var control_ids: PackedStringArray = ["tap", "swipe", "keyboard"]
	if index < 0 or index >= control_ids.size():
		return

	_config.set_value(SECTION_GAMEPLAY, "control_method", control_ids[index])
	_save_settings()
	_play_button_sfx()


func _on_back_button_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _play_button_sfx() -> void:
	if button_sfx and button_sfx.stream != null:
		button_sfx.play()
