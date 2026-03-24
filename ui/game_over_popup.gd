extends Control
class_name GameOverPopup

signal revive_requested
signal retry_requested
signal leaderboard_requested
signal menu_requested

@onready var panel: PanelContainer = $PanelContainer
@onready var title_label: Label = $PanelContainer/MarginContainer/VBoxContainer/TitleLabel
@onready var reward_label: Label = $PanelContainer/MarginContainer/VBoxContainer/RewardLabel
@onready var revive_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ReviveButton
@onready var retry_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonRow/RetryButton
@onready var leaderboard_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonRow/LeaderboardButton
@onready var menu_button: Button = $PanelContainer/MarginContainer/VBoxContainer/ButtonRow/MenuButton


func _ready() -> void:
	if not revive_button.pressed.is_connected(_on_revive_pressed):
		revive_button.pressed.connect(_on_revive_pressed)
	if not retry_button.pressed.is_connected(_on_retry_pressed):
		retry_button.pressed.connect(_on_retry_pressed)
	if not leaderboard_button.pressed.is_connected(_on_leaderboard_pressed):
		leaderboard_button.pressed.connect(_on_leaderboard_pressed)
	if not menu_button.pressed.is_connected(_on_menu_pressed):
		menu_button.pressed.connect(_on_menu_pressed)
	hide_popup()


func show_popup(run_coin_collected: int, reward_preview_text: String, revive_price: int, can_revive: bool) -> void:
	title_label.text = "Run Failed"
	reward_label.text = "Run coin collected: %d\n%s" % [run_coin_collected, reward_preview_text]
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
