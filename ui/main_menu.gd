extends Control

@onready var play_button: Button = $CanvasLayer/VBoxContainer/PlayButton
@onready var shop_button: Button = $CanvasLayer/VBoxContainer/ShopButton
@onready var leaderboard_button: Button = $CanvasLayer/VBoxContainer/LeaderboardButton
@onready var settings_button: Button = $CanvasLayer/VBoxContainer/SettingsButton
@onready var exit_button: Button = $CanvasLayer/VBoxContainer/ExitButton

@onready var shop_panel: PanelContainer = $CanvasLayer/ShopPanel
@onready var leaderboard_panel: PanelContainer = $CanvasLayer/LeaderboardPanel
@onready var settings_panel: PanelContainer = $CanvasLayer/SettingsPanel

var _button_tweens: Dictionary = {}

func _ready() -> void:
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
	settings_panel.visible = false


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
	get_tree().change_scene_to_file("res://gameplay.tscn")


func _on_shop_pressed() -> void:
	shop_panel.visible = true
	leaderboard_panel.visible = false
	settings_panel.visible = false


func _on_leaderboard_pressed() -> void:
	leaderboard_panel.visible = true
	shop_panel.visible = false
	settings_panel.visible = false


func _on_settings_pressed() -> void:
	settings_panel.visible = true
	shop_panel.visible = false
	leaderboard_panel.visible = false


func _on_exit_pressed() -> void:
	get_tree().quit()
