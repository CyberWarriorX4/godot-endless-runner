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
	play_button.pressed.connect(func() -> void: play_requested.emit())
	shop_button.pressed.connect(func() -> void: shop_requested.emit())
	leaderboard_button.pressed.connect(func() -> void: leaderboard_requested.emit())
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	exit_button.pressed.connect(func() -> void: exit_requested.emit())
