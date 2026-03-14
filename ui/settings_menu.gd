extends CanvasLayer

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
const SECTION_GAMEPLAY := "gameplay"
const SECTION_LOCALIZATION := "localization"

@onready var music_slider: HSlider = $Panel/VBoxContainer/MusicSlider
@onready var sfx_slider: HSlider = $Panel/VBoxContainer/SFXSlider
@onready var language_selector: OptionButton = $Panel/VBoxContainer/LanguageSelector
@onready var control_selector: OptionButton = $Panel/VBoxContainer/ControlSelector
@onready var back_button: Button = $Panel/VBoxContainer/BackButton

@onready var background_music: AudioStreamPlayer = $BackgroundMusic
@onready var button_sfx: AudioStreamPlayer = $ButtonSFX

var _config := ConfigFile.new()


func _ready() -> void:
	_setup_sliders()
	_setup_selectors()
	_load_settings()
	_connect_signals()
	_play_background_music()


func _setup_sliders() -> void:
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.01

	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.01


func _setup_selectors() -> void:
	language_selector.clear()
	language_selector.add_item("English")
	language_selector.add_item("Bahasa Melayu")
	language_selector.add_item("Bahasa Indonesia")

	control_selector.clear()
	control_selector.add_item("Tap")
	control_selector.add_item("Swipe")
	control_selector.add_item("Keyboard")


func _connect_signals() -> void:
	music_slider.value_changed.connect(_on_music_slider_value_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_value_changed)
	language_selector.item_selected.connect(_on_language_selector_item_selected)
	control_selector.item_selected.connect(_on_control_selector_item_selected)
	back_button.pressed.connect(_on_back_button_pressed)


func _load_settings() -> void:
	var load_result := _config.load(SETTINGS_PATH)
	if load_result != OK:
		_set_default_settings()

	var music_value: float = float(_config.get_value(SECTION_AUDIO, "music_volume", 0.7))
	var sfx_value: float = float(_config.get_value(SECTION_AUDIO, "sfx_volume", 0.8))
	var language: String = str(_config.get_value(SECTION_LOCALIZATION, "language", "English"))
	var control: String = str(_config.get_value(SECTION_GAMEPLAY, "control_method", "Tap"))

	music_slider.value = clampf(music_value, 0.0, 1.0)
	sfx_slider.value = clampf(sfx_value, 0.0, 1.0)
	_set_option_by_text(language_selector, language)
	_set_option_by_text(control_selector, control)

	_apply_music_volume(music_slider.value)
	_apply_sfx_volume(sfx_slider.value)
	_apply_language(language)


func _set_default_settings() -> void:
	_config.set_value(SECTION_AUDIO, "music_volume", 0.7)
	_config.set_value(SECTION_AUDIO, "sfx_volume", 0.8)
	_config.set_value(SECTION_LOCALIZATION, "language", "English")
	_config.set_value(SECTION_GAMEPLAY, "control_method", "Tap")
	_config.save(SETTINGS_PATH)


func _set_option_by_text(option_button: OptionButton, value: String) -> void:
	for index in range(option_button.item_count):
		if option_button.get_item_text(index) == value:
			option_button.select(index)
			return
	option_button.select(0)


func _apply_music_volume(value: float) -> void:
	background_music.volume_db = linear_to_db(max(value, 0.001))


func _apply_sfx_volume(value: float) -> void:
	button_sfx.volume_db = linear_to_db(max(value, 0.001))


func _apply_language(language: String) -> void:
	var locale_map := {
		"English": "en",
		"Bahasa Melayu": "ms",
		"Bahasa Indonesia": "id"
	}
	TranslationServer.set_locale(str(locale_map.get(language, "en")))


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
	var selected_language := language_selector.get_item_text(index)
	_apply_language(selected_language)
	_config.set_value(SECTION_LOCALIZATION, "language", selected_language)
	_save_settings()
	_play_button_sfx()


func _on_control_selector_item_selected(index: int) -> void:
	var selected_control := control_selector.get_item_text(index)
	_config.set_value(SECTION_GAMEPLAY, "control_method", selected_control)
	_save_settings()
	_play_button_sfx()


func _on_back_button_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _play_button_sfx() -> void:
	if button_sfx.stream != null:
		button_sfx.play()
