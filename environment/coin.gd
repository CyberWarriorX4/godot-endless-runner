extends Area2D
class_name RunnerCoin

@export var value: int = 1
@export var despawn_distance: float = 320.0

func _process(_delta: float) -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera and global_position.x < camera.global_position.x - despawn_distance:
		queue_free()

func collect(player: RunnerPlayer) -> void:
	player.emit_signal("coin_collected", value)
	queue_free()
