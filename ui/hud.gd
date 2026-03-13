extends CanvasLayer
class_name RunnerHUD

signal retry_requested

@onready var score_label: Label = $MarginContainer/VBoxContainer/ScoreLabel
@onready var coins_label: Label = $MarginContainer/VBoxContainer/CoinsLabel
@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var final_score_label: Label = $GameOverPanel/MarginContainer/VBoxContainer/FinalScore
@onready var final_coins_label: Label = $GameOverPanel/MarginContainer/VBoxContainer/FinalCoins

func _ready() -> void:
	$GameOverPanel/MarginContainer/VBoxContainer/RetryButton.pressed.connect(func() -> void:
		emit_signal("retry_requested")
	)

func update_score(value: int) -> void:
	score_label.text = "Score: %d" % value

func update_coins(value: int) -> void:
	coins_label.text = "Coins: %d" % value

func show_gameplay() -> void:
	game_over_panel.visible = false

func show_game_over(score: int, coins: int) -> void:
	final_score_label.text = "Final Score: %d" % score
	final_coins_label.text = "Coins Collected: %d" % coins
	game_over_panel.visible = true
