extends Node2D

const SWIPE_THRESHOLD := 90.0

@export var world_speed: float = 300.0
@export var gravity: float = 2100.0
@export var jump_velocity: float = -760.0

@onready var procedural_city: ProceduralCity = get_node_or_null("ProceduralCity") as ProceduralCity
@onready var player: CharacterBody2D = $Player
@onready var player_shape: CollisionShape2D = $Player/CollisionShape2D
@onready var player_sensor: Area2D = $Player/Sensor
@onready var jump_dust: GPUParticles2D = $Effects/JumpDust
@onready var slide_dust: GPUParticles2D = $Effects/SlideDust
@onready var hit_particles: GPUParticles2D = $Effects/HitParticles
@onready var camera: Camera2D = $Camera2D

var _is_sliding: bool = false
var _slide_time_left: float = 0.0
var _slide_duration: float = 0.48
var _base_player_shape_size: Vector2
var _last_touch_position: Vector2 = Vector2.ZERO
var _touch_active: bool = false


func _ready() -> void:
	_base_player_shape_size = (player_shape.shape as RectangleShape2D).size
	if procedural_city == null:
		push_error("ProceduralCity node is missing its script or could not be loaded.")
	if not player_sensor.area_entered.is_connected(_on_player_sensor_area_entered):
		player_sensor.area_entered.connect(_on_player_sensor_area_entered)


func _physics_process(delta: float) -> void:
	if procedural_city != null:
		procedural_city.update_city(delta, world_speed)
	_handle_player_input()
	_apply_player_physics(delta)
	_update_slide_state(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			_touch_active = true
			_last_touch_position = touch_event.position
		else:
			if _touch_active:
				_trigger_jump()
			_touch_active = false
	elif event is InputEventScreenDrag and _touch_active:
		var drag_event := event as InputEventScreenDrag
		var swipe_delta := drag_event.position - _last_touch_position
		if swipe_delta.y >= SWIPE_THRESHOLD:
			_touch_active = false
			_trigger_slide()
		elif swipe_delta.y <= -SWIPE_THRESHOLD:
			_touch_active = false
			_trigger_jump()


func _handle_player_input() -> void:
	if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up"):
		_trigger_jump()

	if Input.is_action_just_pressed("ui_down"):
		_trigger_slide()


func _trigger_jump() -> void:
	if player.is_on_floor():
		player.velocity.y = jump_velocity
		play_jump_effect()


func _trigger_slide() -> void:
	if not player.is_on_floor() or _is_sliding:
		return

	_is_sliding = true
	_slide_time_left = _slide_duration
	var shape := player_shape.shape as RectangleShape2D
	shape.size = Vector2(_base_player_shape_size.x, _base_player_shape_size.y * 0.58)
	player_shape.position.y = _base_player_shape_size.y * 0.18
	play_slide_effect()


func _apply_player_physics(delta: float) -> void:
	if not player.is_on_floor():
		player.velocity.y += gravity * delta
	player.move_and_slide()


func _update_slide_state(delta: float) -> void:
	if not _is_sliding:
		return

	_slide_time_left -= delta
	if _slide_time_left > 0.0:
		return

	_is_sliding = false
	var shape := player_shape.shape as RectangleShape2D
	shape.size = _base_player_shape_size
	player_shape.position = Vector2.ZERO


func _on_player_sensor_area_entered(_area: Area2D) -> void:
	play_hit_effect()
	_shake_camera()


func play_jump_effect() -> void:
	jump_dust.global_position = player.global_position + Vector2(0, 40)
	jump_dust.restart()


func play_slide_effect() -> void:
	slide_dust.global_position = player.global_position + Vector2(0, 42)
	slide_dust.restart()


func play_hit_effect() -> void:
	hit_particles.global_position = player.global_position + Vector2(10, -18)
	hit_particles.restart()


func _shake_camera() -> void:
	var origin := camera.offset
	var tween := create_tween()
	tween.tween_property(camera, "offset", origin + Vector2(10, -6), 0.05)
	tween.tween_property(camera, "offset", origin + Vector2(-6, 4), 0.06)
	tween.tween_property(camera, "offset", origin, 0.08)
