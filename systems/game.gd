extends Node2D

@onready var player: RunnerPlayer = $Player
@onready var camera: Camera2D = $Camera2D
@onready var parallax_background: ParallaxBackground = $ParallaxBackground

@export var camera_follow_offset_x: float = 420.0
@export var parallax_scroll_factor: float = 0.35

func _process(_delta: float) -> void:
	camera.global_position.x = player.global_position.x + camera_follow_offset_x
	parallax_background.scroll_offset.x = camera.global_position.x * parallax_scroll_factor
