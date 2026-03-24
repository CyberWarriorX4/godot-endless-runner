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
var _run_coin_collected: int = 0
var _revive_count := 0
var _is_game_over := false
var _pending_reward_claimed := false
var _latest_rank_bonus: int = 0
var _latest_rank: int = -1
var _latest_run_coin_rank_bonus: int = 0
var _latest_run_coin_rank: int = -1
var _slowmo_time_left := 0.0
var _magnet_time_left := 0.0
var _ghost_time_left := 0.0
var _shield_charges := 0
var _fall_recovery_floor_y := 860.0
var _out_frame_top_y := -180.0


func _ready() -> void:
	if not player.player_hit.is_connected(_on_player_hit):
		player.player_hit.connect(_on_player_hit)
	if not player.powerup_collected.is_connected(_on_player_powerup_collected):
		player.powerup_collected.connect(_on_player_powerup_collected)
	if not player.run_coin_collected.is_connected(_on_player_run_coin_collected):
		player.run_coin_collected.connect(_on_player_run_coin_collected)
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

	_update_powerup_timers(delta)
	_check_player_fail_bounds()
	if _magnet_time_left > 0.0:
		procedural_city.apply_run_coin_magnet(player.global_position, ShopSystem.get_magnet_radius(), ShopSystem.get_magnet_pull_strength(), delta)
	procedural_city.update_city(delta, _get_effective_world_speed())
	_score += delta * world_speed * 0.1
	_update_hud()


func _update_hud() -> void:
	score_label.text = "Score: %d" % int(floor(_score))
	var status_tokens: Array[String] = []
	if _shield_charges > 0:
		status_tokens.append("Shield x%d" % _shield_charges)
	if _slowmo_time_left > 0.0:
		status_tokens.append("SlowMo %.1fs" % _slowmo_time_left)
	if _magnet_time_left > 0.0:
		status_tokens.append("Magnet %.1fs" % _magnet_time_left)
	if _ghost_time_left > 0.0:
		status_tokens.append("Ghost %.1fs" % _ghost_time_left)
	var status_text := ""
	if not status_tokens.is_empty():
		status_text = " | %s" % ", ".join(status_tokens)
	coin_label.text = "Run Coin: %d | Wallet: %d%s" % [_run_coin_collected, CurrencyManager.get_balance(), status_text]


func _on_player_hit() -> void:
	if _is_game_over:
		return
	if _consume_shield_charge():
		return
	_is_game_over = true
	_shake_camera()
	_show_game_over_panel()


func _on_player_powerup_collected(item_id: String) -> void:
	if not ShopSystem.consume_instant_item(item_id):
		return

	match item_id:
		"shield":
			_shield_charges = mini(ShopSystem.get_shield_capacity(), _shield_charges + 1)
		"slowmo":
			_slowmo_time_left = maxf(_slowmo_time_left, ShopSystem.get_powerup_duration("slowmo"))
		"magnet":
			_magnet_time_left = maxf(_magnet_time_left, ShopSystem.get_powerup_duration("magnet"))
		"ghost":
			_ghost_time_left = maxf(_ghost_time_left, ShopSystem.get_powerup_duration("ghost"))
			player.set_ghost_mode(true)


func _on_player_run_coin_collected(amount: int) -> void:
	_run_coin_collected += maxi(1, amount)


func _check_player_fail_bounds() -> void:
	if player.global_position.y < _out_frame_top_y:
		_resolve_player_out_frame()
		return
	if player.global_position.y > _fall_recovery_floor_y:
		_resolve_player_out_frame()


func _resolve_player_out_frame() -> void:
	if _consume_shield_charge():
		procedural_city.clear_obstacles_near_player(player.global_position.x, 260.0)
		player.reset_after_revive()
		return
	_is_game_over = true
	_shake_camera()
	_show_game_over_panel()


func _consume_shield_charge() -> bool:
	if _shield_charges <= 0:
		return false
	_shield_charges -= 1
	return true


func _update_powerup_timers(delta: float) -> void:
	if _slowmo_time_left > 0.0:
		_slowmo_time_left = maxf(0.0, _slowmo_time_left - delta)
	if _magnet_time_left > 0.0:
		_magnet_time_left = maxf(0.0, _magnet_time_left - delta)
	if _ghost_time_left > 0.0:
		_ghost_time_left = maxf(0.0, _ghost_time_left - delta)
		if _ghost_time_left <= 0.0:
			player.set_ghost_mode(false)


func _get_effective_world_speed() -> float:
	if _slowmo_time_left <= 0.0:
		return world_speed
	var level_bonus := float(ShopSystem.get_upgrade_level_for_instant("slowmo") - 1) * 0.03
	return world_speed * clampf(0.72 - level_bonus, 0.5, 0.78)


func _show_game_over_panel() -> void:
	game_over_panel.visible = true
	var revive_price := ShopSystem.get_revive_price(_revive_count + 1)
	game_over_title.text = "Run Failed"
	var reward_preview_lines := [
		"Run coin collected: %d" % _run_coin_collected,
		"Run coin and shop wallet coin are different.",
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
	var leaderboard_result: Dictionary = Leaderboard.save_run_result(int(floor(_score)), _run_coin_collected, PlayerProfile.get_player_name())
	_latest_rank = int(leaderboard_result.get("score_rank", -1))
	_latest_rank_bonus = int(leaderboard_result.get("score_reward", 0))
	_latest_run_coin_rank = int(leaderboard_result.get("run_coin_rank", -1))
	_latest_run_coin_rank_bonus = int(leaderboard_result.get("run_coin_reward", 0))
	var leaderboard_total_bonus := int(leaderboard_result.get("total_reward", 0))
	CurrencyManager.add_coins(leaderboard_total_bonus)


func _shake_camera() -> void:
	var origin := camera.offset
	var tween := create_tween()
	tween.tween_property(camera, "offset", origin + Vector2(10, -6), 0.05)
	tween.tween_property(camera, "offset", origin + Vector2(-6, 4), 0.06)
	tween.tween_property(camera, "offset", origin, 0.08)
