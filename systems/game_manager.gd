extends Node
class_name GameManager

signal score_changed(score: int)
signal game_over(final_score: int, coins: int)
signal run_started

@export var score_rate: float = 10.0

@onready var player: RunnerPlayer = $"../Player"
@onready var difficulty_manager: DifficultyManager = $"../DifficultyManager"
@onready var spawn_manager: SpawnManager = $"../SpawnManager"
@onready var monetization_manager: MonetizationManager = $"../MonetizationManager"
@onready var hud: RunnerHUD = $"../HUD"

var _score: int = 0
var _active: bool = false

func _ready() -> void:
	if player != null:
		player.crashed.connect(_on_player_crashed)
		player.coin_collected.connect(_on_coin_collected)
	if hud != null:
		hud.retry_requested.connect(start_run)
	start_run()

func _process(delta: float) -> void:
	if not _active:
		return
	if player == null or difficulty_manager == null or spawn_manager == null:
		return

	difficulty_manager.tick(delta)
	spawn_manager.update_spawning(player.global_position.x, difficulty_manager.multiplier)
	_score += int(score_rate * difficulty_manager.multiplier * delta * 10.0)
	emit_signal("score_changed", _score)
	if hud != null:
		hud.update_score(_score)

func start_run() -> void:
	if player == null or difficulty_manager == null or spawn_manager == null or monetization_manager == null:
		_active = false
		return

	_score = 0
	_active = true
	difficulty_manager.reset()
	monetization_manager.reset_run()
	spawn_manager.reset(player.global_position.x)
	if hud != null:
		hud.show_gameplay()
		hud.update_score(_score)
		hud.update_coins(monetization_manager.run_coins)
	emit_signal("run_started")

func _on_coin_collected(value: int) -> void:
	if monetization_manager == null:
		return
	monetization_manager.add_coin(value)
	if hud != null:
		hud.update_coins(monetization_manager.run_coins)

func _on_player_crashed() -> void:
	if not _active:
		return
	_active = false
	if hud != null and monetization_manager != null:
		hud.show_game_over(_score, monetization_manager.run_coins)
	emit_signal("game_over", _score, monetization_manager.run_coins if monetization_manager != null else 0)
