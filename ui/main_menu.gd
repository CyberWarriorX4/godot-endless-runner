extends Control

signal play_pressed
signal shop_pressed
signal leaderboard_pressed
signal settings_pressed

@onready var play_button: Button = %PlayButton
@onready var shop_button: Button = %ShopButton
@onready var leaderboard_button: Button = %LeaderboardButton
@onready var settings_button: Button = %SettingsButton

func _ready() -> void:
	play_button.pressed.connect(func() -> void: play_pressed.emit())
	shop_button.pressed.connect(func() -> void: shop_pressed.emit())
	leaderboard_button.pressed.connect(func() -> void: leaderboard_pressed.emit())
	settings_button.pressed.connect(func() -> void: settings_pressed.emit())
