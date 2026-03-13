extends Node2D
class_name SpawnManager

signal obstacle_spawned(obstacle: Node2D)
signal coin_spawned(coin: Node2D)

@export var obstacle_scene: PackedScene
@export var coin_scene: PackedScene
@export var spawn_distance_ahead: float = 1200.0
@export var lane_spacing: float = 140.0
@export var min_spawn_gap: float = 280.0
@export var max_spawn_gap: float = 460.0

var _next_spawn_x: float = 0.0

func reset(start_x: float) -> void:
	_next_spawn_x = start_x + spawn_distance_ahead
	for child in get_children():
		child.queue_free()

func update_spawning(player_x: float, difficulty_multiplier: float) -> void:
	while _next_spawn_x < player_x + spawn_distance_ahead:
		_spawn_pattern(difficulty_multiplier)
		_next_spawn_x += randf_range(min_spawn_gap, max_spawn_gap) / difficulty_multiplier

func _spawn_pattern(difficulty_multiplier: float) -> void:
	var lane: int = randi_range(-1, 1)
	if obstacle_scene:
		var obstacle: Node2D = obstacle_scene.instantiate() as Node2D
		obstacle.position = Vector2(_next_spawn_x, 520.0 + lane * lane_spacing)
		add_child(obstacle)
		emit_signal("obstacle_spawned", obstacle)

	if coin_scene and randf() < minf(0.8, 0.4 + (difficulty_multiplier * 0.1)):
		var coin_lane: int = clampi(lane + (1 if randf() > 0.5 else -1), -1, 1)
		var coin: Node2D = coin_scene.instantiate() as Node2D
		coin.position = Vector2(_next_spawn_x + 130.0, 520.0 + coin_lane * lane_spacing - 90.0)
		add_child(coin)
		emit_signal("coin_spawned", coin)
