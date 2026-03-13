extends CanvasLayer
class_name RunnerHUD

signal retry_requested

@onready var score_label: Label = get_node_or_null("MarginContainer/VBoxContainer/ScoreLabel") as Label
@onready var coins_label: Label = get_node_or_null("MarginContainer/VBoxContainer/CoinsLabel") as Label
@onready var game_over_panel: PanelContainer = get_node_or_null("GameOverPanel") as PanelContainer
@onready var final_score_label: Label = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/FinalScore") as Label
@onready var final_coins_label: Label = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/FinalCoins") as Label
@onready var retry_button: Button = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/RetryButton") as Button

func _ready() -> void:
	if retry_button != null:
		retry_button.pressed.connect(_on_retry_pressed)
	show_gameplay()
	update_score(0)
	update_coins(0)

func update_score(value: int) -> void:
	if score_label != null:
		score_label.text = "Score: %d" % value

func update_coins(value: int) -> void:
	if coins_label != null:
		coins_label.text = "Coins: %d" % value

func show_gameplay() -> void:
	if game_over_panel != null:
		game_over_panel.visible = false

func show_game_over(score: int, coins: int) -> void:
	if final_score_label != null:
		final_score_label.text = "Final Score: %d" % score
	if final_coins_label != null:
		final_coins_label.text = "Coins Collected: %d" % coins
	if game_over_panel != null:
		game_over_panel.visible = true

func _on_retry_pressed() -> void:
	emit_signal("retry_requested")
