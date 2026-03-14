extends Control

signal close_requested

@onready var close_button: Button = %CloseButton

func _ready() -> void:
	close_button.pressed.connect(func() -> void: close_requested.emit())
