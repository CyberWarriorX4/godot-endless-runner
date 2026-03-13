extends Node2D

@onready var player: RunnerPlayer = $Player
@onready var camera: Camera2D = $Camera2D
@onready var parallax_background: ParallaxBackground2D = $ParallaxBackground

func _process(_delta: float) -> void:
	camera.global_position.x = player.global_position.x + 420.0
	parallax_background.scroll_offset.x = player.global_position.x * 0.35
