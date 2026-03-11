extends Node

signal score_changed(score: int)

@export var coin_spawner_path: NodePath
@export var player_path: NodePath
@export var background_path: NodePath

@export_category("Difficulty")
@export var difficulty_step_seconds: float = 20.0
@export var speed_step: float = 30.0
@export var spawn_rate_step: float = 0.15
@export_range(0.2, 8.0, 0.05) var max_spawn_rate_multiplier: float = 4.0

var score: int = 0
var _difficulty_level: int = 0
var _difficulty_elapsed: float = 0.0
var _base_player_speed: float = 0.0
var _base_background_speed: float = 0.0

@onready var _coin_spawner: Node = get_node_or_null(coin_spawner_path)
@onready var _player: CharacterBody2D = get_node_or_null(player_path) as CharacterBody2D
@onready var _background: Node = get_node_or_null(background_path)

func _ready() -> void:
	if _coin_spawner and _coin_spawner.has_signal("coin_spawned"):
		_coin_spawner.coin_spawned.connect(_on_coin_spawned)

	if _player:
		_base_player_speed = _player.run_speed

	if _background and _background.has_method("get_scroll_speed"):
		_base_background_speed = _background.get_scroll_speed()

	_apply_difficulty(0)
	emit_signal("score_changed", score)

func _process(delta: float) -> void:
	if difficulty_step_seconds <= 0.0:
		return

	_difficulty_elapsed += delta
	var next_level := int(floor(_difficulty_elapsed / difficulty_step_seconds))
	if next_level > _difficulty_level:
		_apply_difficulty(next_level)

func _on_coin_spawned(coin: Area2D) -> void:
	if coin == null or not coin.has_signal("collected"):
		return

	coin.collected.connect(_on_coin_collected)
	if coin.has_method("set_scroll_speed"):
		coin.set_scroll_speed(_get_current_world_speed())

func _on_coin_collected(value: int) -> void:
	score += value
	emit_signal("score_changed", score)

func _apply_difficulty(level: int) -> void:
	_difficulty_level = max(level, 0)

	var world_speed := _get_current_world_speed()
	if _player:
		_player.run_speed = world_speed

	if _background and _background.has_method("set_scroll_speed"):
		_background.set_scroll_speed(_base_background_speed + speed_step * _difficulty_level)

	if _coin_spawner and _coin_spawner.has_method("set_spawn_rate_multiplier"):
		var spawn_rate_multiplier := minf(1.0 + spawn_rate_step * _difficulty_level, max_spawn_rate_multiplier)
		_coin_spawner.set_spawn_rate_multiplier(spawn_rate_multiplier)

	for coin in get_tree().get_nodes_in_group("coins"):
		if coin.has_method("set_scroll_speed"):
			coin.set_scroll_speed(world_speed)

func _get_current_world_speed() -> float:
	return _base_player_speed + speed_step * _difficulty_level
