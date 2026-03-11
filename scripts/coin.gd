extends Area2D

signal collected(value: int)

@export var value: int = 1
@export var scroll_speed: float = 280.0
@export var bob_amplitude: float = 10.0
@export var bob_frequency: float = 4.0
@export var rotation_speed: float = 2.4
@export var destroy_x: float = -120.0

var _base_y: float = 0.0
var _time: float = 0.0

func _ready() -> void:
	add_to_group("coins")
	_base_y = global_position.y
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_time += delta
	global_position.x -= scroll_speed * delta
	global_position.y = _base_y + sin(_time * bob_frequency) * bob_amplitude
	rotation += rotation_speed * delta

	if global_position.x <= destroy_x:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return

	emit_signal("collected", value)
	queue_free()

func set_scroll_speed(speed: float) -> void:
	scroll_speed = speed
