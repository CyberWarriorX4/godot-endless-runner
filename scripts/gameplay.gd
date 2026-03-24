extends Node2D

const PlayerScript := preload("res://scripts/player.gd")

@export var world_speed: float = 300.0

@onready var procedural_city: ProceduralCity = $ProceduralCity
@onready var player: PlayerScript = $Player
@onready var camera: Camera2D = $Camera2D
@onready var score_label: Label = $UI/HUD/MarginContainer/HBoxContainer/ScoreLabel
@onready var coin_label: Label = $UI/HUD/MarginContainer/HBoxContainer/CoinLabel
@onready var game_over_panel: PanelContainer = $UI/GameOverPanel
@onready var game_over_title: Label = $UI/GameOverPanel/MarginContainer/VBoxContainer/TitleLabel
@onready var reward_label: Label = $UI/GameOverPanel/MarginContainer/VBoxContainer/RewardLabel
@onready var revive_button: Button = $UI/GameOverPanel/MarginContainer/VBoxContainer/ReviveButton
@onready var retry_button: Button = $UI/GameOverPanel/MarginContainer/VBoxContainer/ButtonRow/RetryButton
@onready var menu_button: Button = $UI/GameOverPanel/MarginContainer/VBoxContainer/ButtonRow/MenuButton
@onready var leaderboard_button: Button = $UI/GameOverPanel/MarginContainer/VBoxContainer/ButtonRow/LeaderboardButton

var _score: float = 0.0
var _run_reward: int = 0
var _revive_count := 0
var _is_game_over := false
var _pending_reward_claimed := false
var _latest_rank_bonus: int = 0
var _latest_rank: int = -1
var _latest_run_coin_rank_bonus: int = 0
var _latest_run_coin_rank: int = -1


func _ready() -> void:
	if not player.player_hit.is_connected(_on_player_hit):
		player.player_hit.connect(_on_player_hit)
	if not revive_button.pressed.is_connected(_on_revive_pressed):
		revive_button.pressed.connect(_on_revive_pressed)
	if not retry_button.pressed.is_connected(_on_retry_pressed):
		retry_button.pressed.connect(_on_retry_pressed)
	if not menu_button.pressed.is_connected(_on_menu_pressed):
		menu_button.pressed.connect(_on_menu_pressed)
	if leaderboard_button and not leaderboard_button.pressed.is_connected(_on_leaderboard_pressed):
		leaderboard_button.pressed.connect(_on_leaderboard_pressed)
	game_over_panel.visible = false
	_update_hud()


func _physics_process(delta: float) -> void:
	if _is_game_over:
		return

	procedural_city.update_city(delta, world_speed)
	_score += delta * world_speed * 0.1
	_run_reward = _calculate_run_reward()
	_update_hud()


func _calculate_run_reward() -> int:
	var base_reward := 80 + int(floor(_score / 25.0))
	return int(round(float(base_reward) * ShopSystem.get_coin_gain_multiplier()))


func _update_hud() -> void:
	score_label.text = "Score: %d" % int(floor(_score))
	coin_label.text = "Run Coin: %d | Wallet: %d" % [_run_reward, CurrencyManager.get_balance()]


func _on_player_hit() -> void:
	if _is_game_over:
		return
	_is_game_over = true
	_shake_camera()
	_show_game_over_panel()


func _show_game_over_panel() -> void:
	game_over_panel.visible = true
	var revive_price := ShopSystem.get_revive_price(_revive_count + 1)
	game_over_title.text = "Run Failed"
	var reward_preview_lines := [
		"Run reward: %d coin" % _run_reward,
		Leaderboard.format_rank_reward_summary(Leaderboard.CATEGORY_SCORE),
		Leaderboard.format_rank_reward_summary(Leaderboard.CATEGORY_RUN_COIN),
		"Revive %d cost: %d coin" % [_revive_count + 1, revive_price],
		"Not enough? Buy 1000 coin RM4.90",
	]
	reward_label.text = "\n".join(reward_preview_lines)
	revive_button.text = "Revive (%d coin)" % revive_price
	revive_button.disabled = CurrencyManager.get_balance() < revive_price


func _on_revive_pressed() -> void:
	var revive_price := ShopSystem.get_revive_price(_revive_count + 1)
	if not CurrencyManager.spend_coins(revive_price):
		_show_game_over_panel()
		return
	_revive_count += 1
	_is_game_over = false
	game_over_panel.visible = false
	procedural_city.clear_obstacles_near_player(player.global_position.x, 260.0)
	player.reset_after_revive()
	_update_hud()


func _on_retry_pressed() -> void:
	_finalize_run_reward()
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	_finalize_run_reward()
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _on_leaderboard_pressed() -> void:
	_finalize_run_reward()
	get_tree().change_scene_to_file("res://ui/leaderboard.tscn")


func _finalize_run_reward() -> void:
	if _pending_reward_claimed:
		return
	_pending_reward_claimed = true
	var leaderboard_result: Dictionary = Leaderboard.save_run_result(int(floor(_score)), _run_reward, PlayerProfile.get_player_name())
	_latest_rank = int(leaderboard_result.get("score_rank", -1))
	_latest_rank_bonus = int(leaderboard_result.get("score_reward", 0))
	_latest_run_coin_rank = int(leaderboard_result.get("run_coin_rank", -1))
	_latest_run_coin_rank_bonus = int(leaderboard_result.get("run_coin_reward", 0))
	var leaderboard_total_bonus := int(leaderboard_result.get("total_reward", 0))
	CurrencyManager.add_coins(_run_reward + leaderboard_total_bonus)


func _shake_camera() -> void:
	var origin := camera.offset
	var tween := create_tween()
	tween.tween_property(camera, "offset", origin + Vector2(10, -6), 0.05)
	tween.tween_property(camera, "offset", origin + Vector2(-6, 4), 0.06)
	tween.tween_property(camera, "offset", origin, 0.08)
