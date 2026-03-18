extends Node2D

const PlayerScript := preload("res://scripts/player.gd")

@export var world_speed: float = 300.0

@onready var procedural_city: ProceduralCity = $ProceduralCity
@onready var player: PlayerScript = $Player
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	if not player.player_hit.is_connected(_on_player_hit):
		player.player_hit.connect(_on_player_hit)


func _physics_process(delta: float) -> void:
	procedural_city.update_city(delta, world_speed)


func _on_player_hit() -> void:
	_shake_camera()


func _shake_camera() -> void:
	var origin := camera.offset
	var tween := create_tween()
	tween.tween_property(camera, "offset", origin + Vector2(10, -6), 0.05)
	tween.tween_property(camera, "offset", origin + Vector2(-6, 4), 0.06)
	tween.tween_property(camera, "offset", origin, 0.08)
