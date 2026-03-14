extends CanvasLayer

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
const SECTION_GAMEPLAY := "gameplay"
const SECTION_SETTINGS := "settings"
const LANGUAGE_KEY := "language"

const LOCALES := [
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

const LANGUAGE_NAMES := [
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

@onready var settings_title: Label = $Panel/VBoxContainer/SettingsTitle
@onready var music_label: Label = $Panel/VBoxContainer/MusicLabel
@onready var sfx_label: Label = $Panel/VBoxContainer/SFXLabel
@onready var language_label: Label = $Panel/VBoxContainer/LanguageLabel
@onready var control_label: Label = $Panel/VBoxContainer/ControlLabel

@onready var music_slider: HSlider = $Panel/VBoxContainer/MusicSlider
@onready var sfx_slider: HSlider = $Panel/VBoxContainer/SFXSlider
@onready var language_selector: OptionButton = $Panel/VBoxContainer/LanguageSelector
@onready var control_selector: OptionButton = $Panel/VBoxContainer/ControlSelector
@onready var back_button: Button = $Panel/VBoxContainer/BackButton

@onready var background_music: AudioStreamPlayer = $BackgroundMusic
@onready var button_sfx: AudioStreamPlayer = $ButtonSFX

var _config := ConfigFile.new()


func _ready() -> void:
	load_language()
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
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.01

	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.01


func _setup_selectors() -> void:
	language_selector.clear()
	for name in LANGUAGE_NAMES:
		language_selector.add_item(name)

	control_selector.clear()
	control_selector.add_item(tr("control_tap"))
	control_selector.add_item(tr("control_swipe"))
	control_selector.add_item(tr("control_keyboard"))


func _connect_signals() -> void:
	music_slider.value_changed.connect(_on_music_slider_value_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_value_changed)
	language_selector.item_selected.connect(_on_language_selector_item_selected)
	control_selector.item_selected.connect(_on_control_selector_item_selected)
	back_button.pressed.connect(_on_back_button_pressed)


func load_language() -> void:
	if _config.load(SETTINGS_PATH) == OK:
		var lang: String = str(_config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, "en"))
		TranslationServer.set_locale(lang)


func _load_settings() -> void:
	var load_result := _config.load(SETTINGS_PATH)
	if load_result != OK:
		_set_default_settings()

	var music_value: float = float(_config.get_value(SECTION_AUDIO, "music_volume", 0.7))
	var sfx_value: float = float(_config.get_value(SECTION_AUDIO, "sfx_volume", 0.8))
	var language: String = str(_config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, "en"))
	var control: String = str(_config.get_value(SECTION_GAMEPLAY, "control_method", "tap"))

	music_slider.value = clampf(music_value, 0.0, 1.0)
	sfx_slider.value = clampf(sfx_value, 0.0, 1.0)
	_set_language_by_locale(language)
	_set_control_by_id(control)

	_apply_music_volume(music_slider.value)
	_apply_sfx_volume(sfx_slider.value)


func _set_default_settings() -> void:
	_config.set_value(SECTION_AUDIO, "music_volume", 0.7)
	_config.set_value(SECTION_AUDIO, "sfx_volume", 0.8)
	_config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, "en")
	_config.set_value(SECTION_GAMEPLAY, "control_method", "tap")
	_config.save(SETTINGS_PATH)


func _set_control_by_id(control_id: String) -> void:
	var control_ids := ["tap", "swipe", "keyboard"]
	var index := control_ids.find(control_id)
	if index == -1:
		index = 0
	control_selector.select(index)


func _set_language_by_locale(locale: String) -> void:
	var index := LOCALES.find(locale)
	if index == -1:
		index = 0
	language_selector.select(index)


func _apply_translations() -> void:
	settings_title.text = tr("settings")
	music_label.text = tr("music_volume")
	sfx_label.text = tr("sfx_volume")
	language_label.text = tr("language")
	control_label.text = tr("control")
	back_button.text = tr("back")

	var selected_control := control_selector.selected
	control_selector.set_item_text(0, tr("control_tap"))
	control_selector.set_item_text(1, tr("control_swipe"))
	control_selector.set_item_text(2, tr("control_keyboard"))
	if selected_control >= 0:
		control_selector.select(selected_control)


func _apply_music_volume(value: float) -> void:
	background_music.volume_db = linear_to_db(max(value, 0.001))


func _apply_sfx_volume(value: float) -> void:
	button_sfx.volume_db = linear_to_db(max(value, 0.001))


func _play_background_music() -> void:
	if not background_music.playing:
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


func _on_language_selector_item_selected(index: int) -> void:
	var locale: String = LOCALES[index]
	TranslationServer.set_locale(locale)
	_config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, locale)
	_save_settings()
	_play_button_sfx()


func _on_control_selector_item_selected(index: int) -> void:
	var control_ids := ["tap", "swipe", "keyboard"]
	_config.set_value(SECTION_GAMEPLAY, "control_method", control_ids[index])
	_save_settings()
	_play_button_sfx()


func _on_back_button_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _play_button_sfx() -> void:
	if button_sfx.stream != null:
		button_sfx.play()
