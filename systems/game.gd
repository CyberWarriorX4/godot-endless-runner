extends Node2D

@onready var player: RunnerPlayer = $Player
@onready var camera: Camera2D = $Camera2D

func _process(_delta: float) -> void:
	camera.global_position.x = player.global_position.x + 420.0
	$ParallaxBackground.scroll_offset.x = player.global_position.x * 0.35
