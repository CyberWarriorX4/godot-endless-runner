extends Control
class_name GameOverPopup

signal revive_requested
signal retry_requested
signal leaderboard_requested
signal menu_requested

@onready var panel: PanelContainer = $PanelContainer
@onready var backdrop: ColorRect = $Backdrop
@onready var title_label: Label = $PanelContainer/MarginContainer/VBoxContainer/TitleLabel
@onready var score_value_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StatsHighlight/StatsMargin/StatsGrid/ScoreValue
@onready var run_coin_value_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StatsHighlight/StatsMargin/StatsGrid/RunCoinValue
@onready var wallet_value_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StatsHighlight/StatsMargin/StatsGrid/WalletValue
@onready var revive_value_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StatsHighlight/StatsMargin/StatsGrid/ReviveValue
@onready var duration_value_label: Label = $PanelContainer/MarginContainer/VBoxContainer/StatsHighlight/StatsMargin/StatsGrid/DurationValue
@onready var revive_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ReviveButton
@onready var retry_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonRow/RetryButton
@onready var leaderboard_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonRow/LeaderboardButton
@onready var menu_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonRow/MenuButton

var _button_tweens: Dictionary = {}


func _ready() -> void:
	if not revive_button.pressed.is_connected(_on_revive_pressed):
		revive_button.pressed.connect(_on_revive_pressed)
	if not retry_button.pressed.is_connected(_on_retry_pressed):
		retry_button.pressed.connect(_on_retry_pressed)
	if not leaderboard_button.pressed.is_connected(_on_leaderboard_pressed):
		leaderboard_button.pressed.connect(_on_leaderboard_pressed)
	if not menu_button.pressed.is_connected(_on_menu_pressed):
		menu_button.pressed.connect(_on_menu_pressed)

	_apply_cyber_style()
	_setup_button_feedback(revive_button)
	_setup_button_feedback(retry_button)
	_setup_button_feedback(leaderboard_button)
	_setup_button_feedback(menu_button)
	hide_popup()


func show_popup(stats: Dictionary, revive_price: int, can_revive: bool) -> void:
	title_label.text = "Game Over"
	score_value_label.text = str(int(stats.get("score", 0)))
	run_coin_value_label.text = str(int(stats.get("run_coin", 0)))
	wallet_value_label.text = str(int(stats.get("wallet_coin", 0)))
	revive_value_label.text = str(int(stats.get("revive_used", 0)))
	duration_value_label.text = _format_duration_seconds(float(stats.get("run_seconds", 0.0)))
	revive_button.text = "Revive (%d coin)" % revive_price
	revive_button.disabled = not can_revive
	visible = true


func hide_popup() -> void:
	visible = false


func _on_revive_pressed() -> void:
	revive_requested.emit()


func _on_retry_pressed() -> void:
	retry_requested.emit()


func _on_leaderboard_pressed() -> void:
	leaderboard_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()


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


func _on_button_hovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 1.04, Color(1.0, 0.96, 0.76, 1.0))


func _on_button_unhovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE, Color.WHITE)


func _on_button_pressed_visual(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 0.95, Color(0.84, 0.84, 0.84, 1.0), 0.06)


func _on_button_released_visual(button: Button) -> void:
	if _is_pointer_over_button(button):
		_animate_button(button, Vector2.ONE * 1.04, Color(1.0, 0.96, 0.76, 1.0))
	else:
		_animate_button(button, Vector2.ONE, Color.WHITE)


func _is_pointer_over_button(button: Button) -> bool:
	if button == null or not is_instance_valid(button) or not button.is_inside_tree():
		return false

	var viewport := button.get_viewport()
	if viewport == null:
		return false

	return button.get_global_rect().has_point(viewport.get_mouse_position())


func _format_duration_seconds(total_seconds: float) -> String:
	var rounded_seconds := maxi(0, int(round(total_seconds)))
	var minutes := int(rounded_seconds / 60)
	var seconds := rounded_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func _apply_cyber_style() -> void:
	backdrop.color = Color(0.01, 0.04, 0.09, 0.76)
	title_label.add_theme_color_override("font_color", Color(0.36, 0.95, 1.0, 1.0))
	title_label.add_theme_color_override("font_outline_color", Color(0.08, 0.26, 0.34, 1.0))
	title_label.add_theme_constant_override("outline_size", 4)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.05, 0.08, 0.14, 0.95)
	panel_style.corner_radius_top_left = 20
	panel_style.corner_radius_top_right = 20
	panel_style.corner_radius_bottom_right = 20
	panel_style.corner_radius_bottom_left = 20
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.36, 0.95, 1.0, 0.9)
	panel_style.shadow_size = 18
	panel_style.shadow_color = Color(0.07, 0.66, 0.96, 0.26)
	panel.add_theme_stylebox_override("panel", panel_style)
