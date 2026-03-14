extends Node
class_name GameManager

signal score_changed(score: int)
signal game_over(final_score: int, coins: int)
signal run_started
signal run_speed_changed(speed: float)

@export var score_rate: float = 10.0

@onready var player: RunnerPlayer = $"../Player"
@onready var difficulty_manager: DifficultyManager = $"../DifficultyManager"
@onready var spawn_manager: SpawnManager = $"../SpawnManager"
@onready var hud: RunnerHUD = $"../HUD"

var _score: int = 0
var _active: bool = false
var _base_player_speed: float = 0.0

func _ready() -> void:
	if player != null:
		_base_player_speed = player.forward_speed
		player.crashed.connect(_on_player_crashed)
		player.coin_collected.connect(_on_coin_collected)
		player.jumped.connect(_on_player_jumped)
		player.obstacle_hit.connect(_on_player_obstacle_hit)
	if AudioManager != null:
		AudioManager.stop_menu_music()
	if difficulty_manager != null:
		difficulty_manager.difficulty_updated.connect(_on_difficulty_updated)
	if hud != null:
		hud.retry_requested.connect(start_run)
		hud.rewarded_ad_requested.connect(_on_rewarded_ad_requested)
	if AdSystem != null and not AdSystem.rewarded_ad_finished.is_connected(_on_rewarded_ad_finished):
		AdSystem.rewarded_ad_finished.connect(_on_rewarded_ad_finished)
	if ShopSystem != null and player != null:
		ShopSystem.skin_selected.connect(_on_skin_selected)
	_apply_selected_skin()
	start_run()

func _process(delta: float) -> void:
	if not _active:
		return
	if player == null or difficulty_manager == null or spawn_manager == null:
		return

	difficulty_manager.tick(delta)
	spawn_manager.update_spawning(player.global_position.x, difficulty_manager.multiplier)
	_score += int(score_rate * difficulty_manager.multiplier * delta * 10.0)
	score_changed.emit(_score)
	if hud != null:
		hud.update_score(_score)

func start_run() -> void:
	if player == null or difficulty_manager == null or spawn_manager == null:
		_active = false
		return

	_score = 0
	_active = true
	difficulty_manager.reset()
	_apply_run_speed(difficulty_manager.multiplier)
	MonetizationManager.reset_run()
	spawn_manager.reset(player.global_position.x)
	if hud != null:
		hud.show_gameplay()
		hud.update_score(_score)
		hud.update_coins(MonetizationManager.run_coins)
		hud.update_lifetime_coins(MonetizationManager.lifetime_coins)
	_apply_selected_skin()
	run_started.emit()

func _on_coin_collected(value: int) -> void:
	if AudioManager != null:
		AudioManager.play_coin_collect()
	MonetizationManager.add_coin(value)
	if hud != null:
		hud.update_coins(MonetizationManager.run_coins)
		hud.update_lifetime_coins(MonetizationManager.lifetime_coins)

func _on_player_crashed() -> void:
	if not _active:
		return
	if AudioManager != null:
		AudioManager.play_game_over()
	_active = false
	if hud != null:
		hud.show_game_over(_score, MonetizationManager.run_coins)
	LeaderboardSystem.submit_score("Runner", _score)
	game_over.emit(_score, MonetizationManager.run_coins)

func _on_rewarded_ad_requested() -> void:
	if not AdSystem.request_rewarded_ad(&"game_over") and hud != null:
		hud.show_ad_status("Ad is already running")

func _on_rewarded_ad_finished(context: StringName, rewarded: bool) -> void:
	if context != &"game_over":
		return
	if rewarded:
		MonetizationManager.add_coin(AdSystem.reward_amount)
		if hud != null:
			hud.update_coins(MonetizationManager.run_coins)
			hud.update_lifetime_coins(MonetizationManager.lifetime_coins)
			hud.show_ad_status("Reward received: +%d coins" % AdSystem.reward_amount)
		return
	if hud != null:
		hud.show_ad_status("No reward granted")

func _on_skin_selected(_skin_id: String) -> void:
	_apply_selected_skin()

func _apply_selected_skin() -> void:
	if player == null:
		return
	var selected_skin: String = ShopSystem.get_selected_skin()
	player.apply_skin_color(ShopSystem.get_skin_color(selected_skin))

func _on_difficulty_updated(multiplier: float) -> void:
	_apply_run_speed(multiplier)

func _apply_run_speed(multiplier: float) -> void:
	if player == null:
		return
	player.forward_speed = _base_player_speed * multiplier
	run_speed_changed.emit(player.forward_speed)

func _on_player_jumped() -> void:
	if AudioManager != null:
		AudioManager.play_jump()

func _on_player_obstacle_hit() -> void:
	if AudioManager != null:
		AudioManager.play_hit_obstacle()
