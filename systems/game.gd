extends Node2D

@onready var player: RunnerPlayer = $Player
@onready var camera: Camera2D = $Camera2D

@export var camera_follow_offset_x: float = 420.0

func _process(_delta: float) -> void:
	camera.global_position.x = player.global_position.x + camera_follow_offset_x
