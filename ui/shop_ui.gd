extends Control
class_name ShopLegacyPanel

signal back_requested

@onready var return_button: Button = $CenterPanel/MarginContainer/VBoxContainer/ReturnButton

func _ready() -> void:
	if not return_button.pressed.is_connected(_on_return_pressed):
		return_button.pressed.connect(_on_return_pressed)

func _on_return_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_button_click()
	back_requested.emit()
