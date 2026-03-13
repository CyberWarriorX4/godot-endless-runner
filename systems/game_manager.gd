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
@onready var hud: CanvasLayer = $"../HUD"

var _score: int = 0
var _active: bool = false

func _ready() -> void:
	player.crashed.connect(_on_player_crashed)
	player.coin_collected.connect(_on_coin_collected)
	hud.retry_requested.connect(start_run)
	start_run()

func _process(delta: float) -> void:
	if not _active:
		return

	difficulty_manager.tick(delta)
	spawn_manager.update_spawning(player.global_position.x, difficulty_manager.multiplier)
	_score += int(score_rate * difficulty_manager.multiplier * delta * 10.0)
	emit_signal("score_changed", _score)
	hud.update_score(_score)

func start_run() -> void:
	_score = 0
	_active = true
	difficulty_manager.reset()
	monetization_manager.reset_run()
	spawn_manager.reset(player.global_position.x)
	hud.show_gameplay()
	hud.update_score(_score)
	hud.update_coins(monetization_manager.run_coins)
	emit_signal("run_started")

func _on_coin_collected(value: int) -> void:
	monetization_manager.add_coin(value)
	hud.update_coins(monetization_manager.run_coins)

func _on_player_crashed() -> void:
	if not _active:
		return
	_active = false
	hud.show_game_over(_score, monetization_manager.run_coins)
	emit_signal("game_over", _score, monetization_manager.run_coins)
