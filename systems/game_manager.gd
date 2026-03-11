extends Node

signal score_changed(score: int)
signal coin_collected(value: int)
signal game_over(final_score: int)
signal game_resumed

@export var coin_spawner_path: NodePath
@export var player_path: NodePath
@export var background_path: NodePath
@export var monetization_manager_path: NodePath

@export_category("Difficulty")
@export var difficulty_step_seconds: float = 20.0
@export var speed_step: float = 30.0
@export var spawn_rate_step: float = 0.15
@export_range(0.2, 8.0, 0.05) var max_spawn_rate_multiplier: float = 4.0

@export_category("Game Flow")
@export var game_over_y: float = 860.0

var score: int = 0
var _difficulty_level: int = 0
var _difficulty_elapsed: float = 0.0
var _base_player_speed: float = 0.0
var _base_background_speed: float = 0.0
var _is_game_active: bool = true
var _revive_used_this_run: bool = false
var _player_start_position: Vector2 = Vector2.ZERO

@onready var _coin_spawner: Node = get_node_or_null(coin_spawner_path)
@onready var _player: CharacterBody2D = get_node_or_null(player_path) as CharacterBody2D
@onready var _background: Node = get_node_or_null(background_path)
@onready var _monetization_manager: Node = get_node_or_null(monetization_manager_path)

func _ready() -> void:
	if _coin_spawner and _coin_spawner.has_signal("coin_spawned"):
		_coin_spawner.coin_spawned.connect(_on_coin_spawned)

	if _player:
		_base_player_speed = _player.run_speed
		_player_start_position = _player.global_position

	if _background and _background.has_method("get_scroll_speed"):
		_base_background_speed = _background.get_scroll_speed()

	if _monetization_manager and _monetization_manager.has_signal("rewarded_ad_finished"):
		_monetization_manager.rewarded_ad_finished.connect(_on_rewarded_ad_finished)
	if _monetization_manager and _monetization_manager.has_signal("skins_updated"):
		_monetization_manager.skins_updated.connect(_on_skins_updated)

	_apply_difficulty(0)
	if _monetization_manager and _monetization_manager.has_method("get_selected_skin_color") and _player and _player.has_method("apply_skin_color"):
		_player.apply_skin_color(_monetization_manager.get_selected_skin_color())
	emit_signal("score_changed", score)

func _process(delta: float) -> void:
	if not _is_game_active:
		return

	if difficulty_step_seconds > 0.0:
		_difficulty_elapsed += delta
		var next_level := int(floor(_difficulty_elapsed / difficulty_step_seconds))
		if next_level > _difficulty_level:
			_apply_difficulty(next_level)

	if _player and _player.global_position.y >= game_over_y:
		_end_run()

func _on_coin_spawned(coin: Area2D) -> void:
	if coin == null or not coin.has_signal("collected"):
		return

	coin.collected.connect(_on_coin_collected)
	if coin.has_method("set_scroll_speed"):
		coin.set_scroll_speed(_get_current_world_speed())

func _on_coin_collected(value: int) -> void:
	score += value
	emit_signal("score_changed", score)
	emit_signal("coin_collected", value)

	if _monetization_manager and _monetization_manager.has_method("add_currency"):
		_monetization_manager.add_currency(value)

func request_rewarded_revive() -> bool:
	if _is_game_active or _revive_used_this_run:
		return false
	if _monetization_manager == null or not _monetization_manager.has_method("show_rewarded_ad"):
		return false
	return _monetization_manager.show_rewarded_ad(&"revive")

func restart_run() -> void:
	get_tree().reload_current_scene()

func _end_run() -> void:
	if not _is_game_active:
		return

	_is_game_active = false
	_set_world_active(false)

	if _monetization_manager and _monetization_manager.has_method("submit_score"):
		_monetization_manager.submit_score(score)

	emit_signal("game_over", score)

func _resume_run() -> void:
	if _is_game_active:
		return

	_is_game_active = true
	_set_world_active(true)
	emit_signal("game_resumed")

func _set_world_active(is_active: bool) -> void:
	if _coin_spawner:
		_coin_spawner.set_process(is_active)

	if _background:
		_background.set_process(is_active)

	if _player and _player.has_method("set_game_active"):
		_player.set_game_active(is_active)

	for coin in get_tree().get_nodes_in_group("coins"):
		if coin.has_method("set_process"):
			coin.set_process(is_active)

func _on_rewarded_ad_finished(reward_type: StringName, success: bool) -> void:
	if not success or reward_type != &"revive":
		return

	_revive_used_this_run = true
	if _player:
		_player.global_position = _player_start_position
		_player.velocity = Vector2.ZERO

	_resume_run()

func _on_skins_updated(_unlocked_skins: PackedStringArray, _selected_skin_id: String) -> void:
	if _monetization_manager and _player and _monetization_manager.has_method("get_selected_skin_color") and _player.has_method("apply_skin_color"):
		_player.apply_skin_color(_monetization_manager.get_selected_skin_color())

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
