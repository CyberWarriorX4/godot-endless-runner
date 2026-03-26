extends Control

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
const SHOP_SCENE := preload("res://ui/shop.tscn")
const PLAYER_NAME_PROMPT_SCENE := "res://ui/player_name_prompt.tscn"
const BACKGROUND_MUSIC_RESTART_DELAY_SECONDS := 60.0

@onready var title_label: Label = get_node_or_null("CanvasLayer/VBoxContainer/TitleLabel")
@onready var play_button: Button = get_node_or_null("CanvasLayer/VBoxContainer/PlayButton")
@onready var shop_button: Button = get_node_or_null("CanvasLayer/VBoxContainer/ShopButton")
@onready var leaderboard_button: Button = get_node_or_null("CanvasLayer/VBoxContainer/LeaderboardButton")
@onready var settings_button: Button = get_node_or_null("CanvasLayer/VBoxContainer/SettingsButton")
@onready var exit_button: Button = get_node_or_null("CanvasLayer/VBoxContainer/ExitButton")

@onready var shop_panel: PanelContainer = get_node_or_null("CanvasLayer/ShopPanel")
@onready var shop_content: MarginContainer = get_node_or_null("CanvasLayer/ShopPanel/ShopContent")

@onready var background_music: AudioStreamPlayer = get_node_or_null("BackgroundMusic")
@onready var background_music_restart_timer: Timer = get_node_or_null("BackgroundMusicRestartTimer")
@onready var button_sfx: AudioStreamPlayer = get_node_or_null("ButtonSFX")

var _button_tweens: Dictionary = {}
var _config := ConfigFile.new()
var _shop_view: Control


func _ready() -> void:
	_embed_shop_view()
	_apply_translations()

	_connect_if_present(play_button, _on_play_pressed)
	_connect_if_present(shop_button, _on_shop_pressed)
	_connect_if_present(leaderboard_button, _on_leaderboard_pressed)
	_connect_if_present(settings_button, _on_settings_pressed)
	_connect_if_present(exit_button, _on_exit_pressed)

	_setup_button_feedback_if_present(play_button)
	_setup_button_feedback_if_present(shop_button)
	_setup_button_feedback_if_present(leaderboard_button)
	_setup_button_feedback_if_present(settings_button)
	_setup_button_feedback_if_present(exit_button)

	if shop_panel:
		shop_panel.visible = false

	_setup_background_music_loop_if_present()
	_load_audio_settings()
	_play_background_music()
	_redirect_to_name_prompt_if_needed()


func _redirect_to_name_prompt_if_needed() -> void:
	if PlayerProfile.has_player_name():
		return
	call_deferred("_open_name_prompt")


func _open_name_prompt() -> void:
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(PLAYER_NAME_PROMPT_SCENE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_apply_translations()


func _embed_shop_view() -> void:
	if not shop_content:
		return

	for child in shop_content.get_children():
		child.queue_free()

	_shop_view = SHOP_SCENE.instantiate() as Control
	if _shop_view:
		shop_content.add_child(_shop_view)


func _connect_if_present(button: Button, callback: Callable) -> void:
	if button and not button.pressed.is_connected(callback):
		button.pressed.connect(callback)


func _setup_button_feedback_if_present(button: Button) -> void:
	if button:
		_setup_button_feedback(button)


func _apply_translations() -> void:
	if title_label:
		title_label.text = tr("menu_title")
	if play_button:
		play_button.text = tr("play")
	if shop_button:
		shop_button.text = tr("shop")
	if leaderboard_button:
		leaderboard_button.text = tr("leaderboard")
	if settings_button:
		settings_button.text = tr("settings")
	if exit_button:
		exit_button.text = tr("exit")


func _load_audio_settings() -> void:
	var result := _config.load(SETTINGS_PATH)
	if result != OK:
		return

	var music_volume: float = float(_config.get_value(SECTION_AUDIO, "music_volume", 0.7))
	var sfx_volume: float = float(_config.get_value(SECTION_AUDIO, "sfx_volume", 0.8))

	if background_music:
		background_music.volume_db = linear_to_db(max(clampf(music_volume, 0.0, 1.0), 0.001))
	if button_sfx:
		button_sfx.volume_db = linear_to_db(max(clampf(sfx_volume, 0.0, 1.0), 0.001))


func _play_background_music() -> void:
	if background_music and not background_music.playing and background_music.stream != null:
		if background_music_restart_timer:
			background_music_restart_timer.stop()
		background_music.play()


func _setup_background_music_loop_if_present() -> void:
	if background_music and not background_music.finished.is_connected(_on_background_music_finished):
		background_music.finished.connect(_on_background_music_finished)

	if background_music_restart_timer:
		background_music_restart_timer.wait_time = BACKGROUND_MUSIC_RESTART_DELAY_SECONDS
		background_music_restart_timer.one_shot = true
		if not background_music_restart_timer.timeout.is_connected(_on_background_music_restart_timeout):
			background_music_restart_timer.timeout.connect(_on_background_music_restart_timeout)


func _on_background_music_finished() -> void:
	if background_music_restart_timer:
		background_music_restart_timer.start(BACKGROUND_MUSIC_RESTART_DELAY_SECONDS)


func _on_background_music_restart_timeout() -> void:
	_play_background_music()


func _setup_button_feedback(button: Button) -> void:
	if not button.mouse_entered.is_connected(_on_button_hovered.bind(button)):
		button.mouse_entered.connect(_on_button_hovered.bind(button))
	if not button.mouse_exited.is_connected(_on_button_unhovered.bind(button)):
		button.mouse_exited.connect(_on_button_unhovered.bind(button))
	if not button.button_down.is_connected(_on_button_pressed_visual.bind(button)):
		button.button_down.connect(_on_button_pressed_visual.bind(button))
	if not button.button_up.is_connected(_on_button_released_visual.bind(button)):
		button.button_up.connect(_on_button_released_visual.bind(button))


func _animate_button(button: Button, target_scale: Vector2, target_color: Color, duration: float = 0.12) -> void:
	if _button_tweens.has(button) and is_instance_valid(_button_tweens[button]):
		_button_tweens[button].kill()

	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, duration)
	tween.parallel().tween_property(button, "modulate", target_color, duration)
	_button_tweens[button] = tween


func _play_button_sfx() -> void:
	if button_sfx and button_sfx.stream != null:
		button_sfx.play()


func _on_button_hovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 1.05, Color(1.0, 0.95, 0.8, 1.0))


func _on_button_unhovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE, Color.WHITE)


func _on_button_pressed_visual(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 0.95, Color(0.85, 0.85, 0.85, 1.0), 0.06)


func _on_button_released_visual(button: Button) -> void:
	if _is_pointer_over_button(button):
		_animate_button(button, Vector2.ONE * 1.05, Color(1.0, 0.95, 0.8, 1.0))
	else:
		_animate_button(button, Vector2.ONE, Color.WHITE)


func _is_pointer_over_button(button: Button) -> bool:
	if button == null or not is_instance_valid(button) or not button.is_inside_tree():
		return false

	var viewport := button.get_viewport()
	if viewport == null:
		return false

	return button.get_global_rect().has_point(viewport.get_mouse_position())


func _on_play_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://gameplay.tscn")


func _on_shop_pressed() -> void:
	_play_button_sfx()
	if shop_panel:
		shop_panel.visible = true


func _on_leaderboard_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://ui/leaderboard.tscn")


func _on_settings_pressed() -> void:
	_play_button_sfx()
	get_tree().change_scene_to_file("res://ui/settings_menu.tscn")


func _on_exit_pressed() -> void:
	_play_button_sfx()
	get_tree().quit()
