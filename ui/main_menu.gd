extends Control

@onready var panel_holder: Control = $PanelHolder
@onready var home_panel: Control = $PanelHolder/Home
@onready var shop_panel: Control = $PanelHolder/Shop
@onready var leaderboard_panel: Control = $PanelHolder/Leaderboard
@onready var settings_panel: Control = $PanelHolder/Settings
@onready var transition_rect: ColorRect = $TransitionRect
@onready var animator: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	$PanelHolder/Home/MarginContainer/VBoxContainer/PlayButton.pressed.connect(_on_play_pressed)
	$PanelHolder/Home/MarginContainer/VBoxContainer/ShopButton.pressed.connect(func() -> void: _switch_to(shop_panel))
	$PanelHolder/Home/MarginContainer/VBoxContainer/LeaderboardButton.pressed.connect(func() -> void: _switch_to(leaderboard_panel))
	$PanelHolder/Home/MarginContainer/VBoxContainer/SettingsButton.pressed.connect(func() -> void: _switch_to(settings_panel))
	$PanelHolder/Home/MarginContainer/VBoxContainer/ExitButton.pressed.connect(_on_exit_pressed)

	$PanelHolder/Shop/MarginContainer/VBoxContainer/BackButton.pressed.connect(func() -> void: _switch_to(home_panel))
	$PanelHolder/Leaderboard/MarginContainer/VBoxContainer/BackButton.pressed.connect(func() -> void: _switch_to(home_panel))
	$PanelHolder/Settings/MarginContainer/VBoxContainer/BackButton.pressed.connect(func() -> void: _switch_to(home_panel))

	_switch_to(home_panel, false)

func _switch_to(target: Control, animated: bool = true) -> void:
	for child in panel_holder.get_children():
		if child is Control:
			child.visible = false
	target.visible = true
	if animated:
		animator.stop()
		animator.play("menu_switch")

func _on_play_pressed() -> void:
	animator.stop()
	animator.play("start_game")
	await animator.animation_finished
	get_tree().change_scene_to_file("res://systems/game.tscn")

func _on_exit_pressed() -> void:
	get_tree().quit()
