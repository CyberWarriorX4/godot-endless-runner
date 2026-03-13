extends Control
class_name LeaderboardUI

signal back_requested

@onready var return_button: Button = %ReturnButton

func _ready() -> void:
	return_button.pressed.connect(func() -> void: back_requested.emit())
