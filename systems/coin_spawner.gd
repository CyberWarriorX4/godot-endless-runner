extends Node2D

signal coin_spawned(coin: Area2D)

@export var coin_scene: PackedScene
@export var spawn_interval_min: float = 0.7
@export var spawn_interval_max: float = 1.5
@export var spawn_x: float = 1360.0
@export var spawn_y_min: float = 430.0
@export var spawn_y_max: float = 620.0
@export var coin_parent_path: NodePath = NodePath("..")

var _rng := RandomNumberGenerator.new()
var _next_spawn_in: float = 0.0

func _ready() -> void:
	_rng.randomize()
	_schedule_next_spawn()

func _process(delta: float) -> void:
	if coin_scene == null:
		return

	_next_spawn_in -= delta
	if _next_spawn_in > 0.0:
		return

	_spawn_coin()
	_schedule_next_spawn()

func _schedule_next_spawn() -> void:
	_next_spawn_in = _rng.randf_range(spawn_interval_min, spawn_interval_max)

func _spawn_coin() -> void:
	var coin := coin_scene.instantiate() as Area2D
	if coin == null:
		return

	var coin_parent := get_node_or_null(coin_parent_path) as Node
	if coin_parent == null:
		coin_parent = get_parent()
	coin_parent.add_child(coin)

	coin.global_position = Vector2(spawn_x, _rng.randf_range(spawn_y_min, spawn_y_max))
	emit_signal("coin_spawned", coin)
