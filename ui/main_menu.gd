extends Control

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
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

@onready var title_label: Label = $CanvasLayer/VBoxContainer/TitleLabel
@onready var play_button: Button = $CanvasLayer/VBoxContainer/PlayButton
@onready var shop_button: Button = $CanvasLayer/VBoxContainer/ShopButton
@onready var leaderboard_button: Button = $CanvasLayer/VBoxContainer/LeaderboardButton
@onready var settings_button: Button = $CanvasLayer/VBoxContainer/SettingsButton
@onready var exit_button: Button = $CanvasLayer/VBoxContainer/ExitButton

@onready var shop_panel: PanelContainer = $CanvasLayer/ShopPanel
@onready var leaderboard_panel: PanelContainer = $CanvasLayer/LeaderboardPanel
@onready var shop_label: Label = $CanvasLayer/ShopPanel/ShopContent/ShopLabel
@onready var leaderboard_label: Label = $CanvasLayer/LeaderboardPanel/LeaderboardContent/LeaderboardLabel

@onready var background_music: AudioStreamPlayer = $BackgroundMusic
@onready var button_sfx: AudioStreamPlayer = $ButtonSFX

var _button_tweens: Dictionary = {}
var _config := ConfigFile.new()


func _ready() -> void:
	_register_translations()
	load_language()
	_apply_translations()

	play_button.pressed.connect(_on_play_pressed)
	shop_button.pressed.connect(_on_shop_pressed)
	leaderboard_button.pressed.connect(_on_leaderboard_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	_setup_button_feedback(play_button)
	_setup_button_feedback(shop_button)
	_setup_button_feedback(leaderboard_button)
	_setup_button_feedback(settings_button)
	_setup_button_feedback(exit_button)

	shop_panel.visible = false
	leaderboard_panel.visible = false

	_load_audio_settings()
	_play_background_music()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_apply_translations()



func _register_translations() -> void:
	for translation_path in TRANSLATION_FILES:
		var translation_resource := load(translation_path) as Translation
		if translation_resource == null:
			continue

		if TranslationServer.get_translation_object(translation_resource.locale) == null:
			TranslationServer.add_translation(translation_resource)


func load_language() -> void:
	if _config.load(SETTINGS_PATH) == OK:
		var lang: String = str(_config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, "en"))
		TranslationServer.set_locale(lang)


func _apply_translations() -> void:
	title_label.text = tr("menu_title")
	play_button.text = tr("play")
	shop_button.text = tr("shop")
	leaderboard_button.text = tr("leaderboard")
	settings_button.text = tr("settings")
	exit_button.text = tr("exit")
	shop_label.text = tr("shop_description")
	leaderboard_label.text = tr("leaderboard_description")


func _load_audio_settings() -> void:
	var result := _config.load(SETTINGS_PATH)
	if result != OK:
		return

	var music_volume: float = float(_config.get_value(SECTION_AUDIO, "music_volume", 0.7))
	var sfx_volume: float = float(_config.get_value(SECTION_AUDIO, "sfx_volume", 0.8))

	background_music.volume_db = linear_to_db(max(clampf(music_volume, 0.0, 1.0), 0.001))
	button_sfx.volume_db = linear_to_db(max(clampf(sfx_volume, 0.0, 1.0), 0.001))


func _play_background_music() -> void:
	if not background_music.playing and background_music.stream != null:
		background_music.play()


func _setup_button_feedback(button: Button) -> void:
	button.mouse_entered.connect(_on_button_hovered.bind(button))
	button.mouse_exited.connect(_on_button_unhovered.bind(button))
	button.button_down.connect(_on_button_pressed_visual.bind(button))
	button.button_up.connect(_on_button_released_visual.bind(button))


func _animate_button(button: Button, target_scale: Vector2, target_color: Color, duration: float = 0.12) -> void:
	if _button_tweens.has(button) and is_instance_valid(_button_tweens[button]):
		_button_tweens[button].kill()

	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, duration)
	tween.parallel().tween_property(button, "modulate", target_color, duration)
	_button_tweens[button] = tween


func _play_button_sfx() -> void:
	if button_sfx.stream != null:
		button_sfx.play()


func _on_button_hovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 1.05, Color(1.0, 0.95, 0.8, 1.0))


func _on_button_unhovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE, Color.WHITE)


func _on_button_pressed_visual(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 0.95, Color(0.85, 0.85, 0.85, 1.0), 0.06)


func _on_button_released_visual(button: Button) -> void:
	if button.get_global_rect().has_point(get_global_mouse_position()):
		_animate_button(button, Vector2.ONE * 1.05, Color(1.0, 0.95, 0.8, 1.0))
	else:
		_animate_button(button, Vector2.ONE, Color.WHITE)


func _on_play_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://gameplay.tscn")


func _on_shop_pressed() -> void:
	_play_button_sfx()
	shop_panel.visible = true
	leaderboard_panel.visible = false


func _on_leaderboard_pressed() -> void:
	_play_button_sfx()
	leaderboard_panel.visible = true
	shop_panel.visible = false


func _on_settings_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://ui/settings_menu.tscn")


func _on_exit_pressed() -> void:
	_play_button_sfx()
	get_tree().quit()
