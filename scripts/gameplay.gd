extends Node2D

const PlayerScript := preload("res://scripts/player.gd")
const GameOverPopupScript := preload("res://ui/game_over_popup.gd")
const GameOverPopupScene := preload("res://ui/game_over_popup.tscn")
const REVIVE_COST := 10

@export var world_speed: float = 300.0
@export var offscreen_horizontal_margin: float = 120.0
@export var offscreen_top_margin: float = 140.0
@export var offscreen_bottom_margin: float = 180.0
@export var offscreen_grace_seconds: float = 0.45

@onready var procedural_city: ProceduralCity = $ProceduralCity
@onready var player: PlayerScript = $Player
@onready var camera: Camera2D = $Camera2D
@onready var score_label: Label = $UI/HUD/MarginContainer/HBoxContainer/ScoreLabel
@onready var coin_label: Label = $UI/HUD/MarginContainer/HBoxContainer/CoinLabel
@onready var ui_layer: CanvasLayer = $UI
@onready var game_over_popup: GameOverPopupScript = get_node_or_null("UI/GameOverPanel") as GameOverPopupScript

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
var _run_time_seconds := 0.0
var _offscreen_time_seconds := 0.0


func _ready() -> void:
	if game_over_popup == null:
		var popup_instance := GameOverPopupScene.instantiate()
		if popup_instance is GameOverPopupScript:
			game_over_popup = popup_instance as GameOverPopupScript
			game_over_popup.name = "GameOverPanel"
			ui_layer.add_child(game_over_popup)
		else:
			push_error("Failed to instantiate game over popup scene.")
			return
	if not player.player_hit.is_connected(_on_player_hit):
		player.player_hit.connect(_on_player_hit)
	if not player.powerup_collected.is_connected(_on_player_powerup_collected):
		player.powerup_collected.connect(_on_player_powerup_collected)
	if not player.run_coin_collected.is_connected(_on_player_run_coin_collected):
		player.run_coin_collected.connect(_on_player_run_coin_collected)
	if not game_over_popup.revive_requested.is_connected(_on_revive_pressed):
		game_over_popup.revive_requested.connect(_on_revive_pressed)
	if not game_over_popup.retry_requested.is_connected(_on_retry_pressed):
		game_over_popup.retry_requested.connect(_on_retry_pressed)
	if not game_over_popup.menu_requested.is_connected(_on_menu_pressed):
		game_over_popup.menu_requested.connect(_on_menu_pressed)
	if not game_over_popup.leaderboard_requested.is_connected(_on_leaderboard_pressed):
		game_over_popup.leaderboard_requested.connect(_on_leaderboard_pressed)
	game_over_popup.hide_popup()
	_update_hud()


func _physics_process(delta: float) -> void:
	if _is_game_over:
		return

	_run_time_seconds += delta
	_update_powerup_timers(delta)
	_check_player_fail_bounds(delta)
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


func _check_player_fail_bounds(delta: float) -> void:
	if _is_player_out_of_fail_zone():
		_offscreen_time_seconds += delta
		if _offscreen_time_seconds >= offscreen_grace_seconds:
			_resolve_player_out_frame()
		return
	_offscreen_time_seconds = 0.0


func _is_player_out_of_fail_zone() -> bool:
	if player.global_position.y < _out_frame_top_y:
		return true
	if player.global_position.y > _fall_recovery_floor_y:
		return true

	if camera == null or get_viewport() == null:
		return false

	var viewport_size := get_viewport().get_visible_rect().size
	var half_world_size := (viewport_size * camera.zoom) * 0.5
	var min_world := camera.global_position - half_world_size
	var max_world := camera.global_position + half_world_size

	var left_limit := min_world.x - offscreen_horizontal_margin
	var right_limit := max_world.x + offscreen_horizontal_margin
	var top_limit := min_world.y - offscreen_top_margin
	var bottom_limit := max_world.y + offscreen_bottom_margin
	var player_pos := player.global_position

	return (
		player_pos.x < left_limit
		or player_pos.x > right_limit
		or player_pos.y < top_limit
		or player_pos.y > bottom_limit
	)


func _resolve_player_out_frame() -> void:
	_offscreen_time_seconds = 0.0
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
	var run_stats := {
		"score": int(floor(_score)),
		"run_coin": _run_coin_collected,
		"wallet_coin": CurrencyManager.get_balance(),
		"revive_used": _revive_count,
		"run_seconds": _run_time_seconds,
	}
	game_over_popup.show_popup(run_stats, REVIVE_COST, CurrencyManager.get_balance() >= REVIVE_COST)


func _on_revive_pressed() -> void:
	if not CurrencyManager.spend_coins(REVIVE_COST):
		_show_game_over_panel()
		return
	_revive_count += 1
	_is_game_over = false
	_offscreen_time_seconds = 0.0
	game_over_popup.hide_popup()
	var revive_position := _get_revive_position_inside_screen()
	procedural_city.clear_obstacles_near_player(revive_position.x, 260.0)
	player.reset_after_revive(revive_position)
	_update_hud()


func _get_revive_position_inside_screen() -> Vector2:
	if camera == null or get_viewport() == null:
		return Vector2(player.global_position.x, 560.0)

	var viewport_size := get_viewport().get_visible_rect().size
	var half_world_size := (viewport_size * camera.zoom) * 0.5
	var min_world := camera.global_position - half_world_size
	var max_world := camera.global_position + half_world_size

	var safe_margin_x := 100.0
	var safe_margin_y := 80.0
	var clamped_x := clampf(player.global_position.x, min_world.x + safe_margin_x, max_world.x - safe_margin_x)
	var clamped_y := clampf(player.global_position.y, min_world.y + safe_margin_y, max_world.y - safe_margin_y)
	clamped_y = minf(clamped_y, _fall_recovery_floor_y - 60.0)
	return Vector2(clamped_x, clamped_y)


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
