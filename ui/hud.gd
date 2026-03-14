extends CanvasLayer
class_name RunnerHUD

signal retry_requested
signal rewarded_ad_requested

@onready var score_label: Label = get_node_or_null("MarginContainer/VBoxContainer/ScoreLabel") as Label
@onready var coins_label: Label = get_node_or_null("MarginContainer/VBoxContainer/CoinsLabel") as Label
@onready var lifetime_coins_label: Label = get_node_or_null("MarginContainer/VBoxContainer/LifetimeCoinsLabel") as Label
@onready var game_over_panel: PanelContainer = get_node_or_null("GameOverPanel") as PanelContainer
@onready var final_score_label: Label = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/FinalScore") as Label
@onready var final_coins_label: Label = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/FinalCoins") as Label
@onready var ad_status_label: Label = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/AdStatus") as Label
@onready var rewarded_ad_button: Button = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/RewardedAdButton") as Button
@onready var retry_button: Button = get_node_or_null("GameOverPanel/MarginContainer/VBoxContainer/RetryButton") as Button

func _ready() -> void:
	if retry_button != null:
		retry_button.pressed.connect(_on_retry_pressed)
	if rewarded_ad_button != null:
		rewarded_ad_button.pressed.connect(func() -> void:
			if AudioManager != null:
				AudioManager.play_button_click()
			rewarded_ad_requested.emit()
		)
	show_gameplay()
	update_score(0)
	update_coins(0)
	update_lifetime_coins(MonetizationManager.lifetime_coins)

func update_score(value: int) -> void:
	if score_label != null:
		score_label.text = "Score: %d" % value

func update_coins(value: int) -> void:
	if coins_label != null:
		coins_label.text = "Run Coins: %d" % value

func update_lifetime_coins(value: int) -> void:
	if lifetime_coins_label != null:
		lifetime_coins_label.text = "Wallet: %d" % value

func show_gameplay() -> void:
	if game_over_panel != null:
		game_over_panel.visible = false

func show_game_over(score: int, coins: int) -> void:
	if final_score_label != null:
		final_score_label.text = "Final Score: %d" % score
	if final_coins_label != null:
		final_coins_label.text = "Coins Collected: %d" % coins
	show_ad_status("Watch ad for +%d bonus coins" % AdSystem.reward_amount)
	if game_over_panel != null:
		game_over_panel.visible = true

func show_ad_status(message: String) -> void:
	if ad_status_label != null:
		ad_status_label.text = message

func _on_retry_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_button_click()
	retry_requested.emit()
