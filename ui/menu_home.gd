extends Control
class_name MenuHomeUI

signal play_requested
signal shop_requested
signal leaderboard_requested
signal settings_requested
signal exit_requested

@onready var play_button: Button = %PlayButton
@onready var shop_button: Button = %ShopButton
@onready var leaderboard_button: Button = %LeaderboardButton
@onready var settings_button: Button = %SettingsButton
@onready var exit_button: Button = %ExitButton

func _ready() -> void:
	play_button.pressed.connect(func() -> void: _emit_with_click(play_requested))
	shop_button.pressed.connect(func() -> void: _emit_with_click(shop_requested))
	leaderboard_button.pressed.connect(func() -> void: _emit_with_click(leaderboard_requested))
	settings_button.pressed.connect(func() -> void: _emit_with_click(settings_requested))
	exit_button.pressed.connect(func() -> void: _emit_with_click(exit_requested))

func _emit_with_click(target_signal: Signal) -> void:
	if AudioManager != null:
		AudioManager.play_button_click()
	target_signal.emit()
