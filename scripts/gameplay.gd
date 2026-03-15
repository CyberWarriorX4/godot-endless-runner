extends Node2D

const SWIPE_THRESHOLD := 90.0

@export var world_speed: float = 300.0
@export var gravity: float = 2100.0
@export var jump_velocity: float = -760.0
@export var obstacle_spawn_interval: float = 1.9
@export var obstacle_min_gap: float = 320.0
@export var obstacle_max_gap: float = 620.0

@onready var parallax_background: ParallaxBackground = $ParallaxBackground
@onready var environment: Node2D = $Environment
@onready var obstacles_root: Node2D = $Environment/Obstacles
@onready var player: CharacterBody2D = $Player
@onready var player_shape: CollisionShape2D = $Player/CollisionShape2D
@onready var player_sensor: Area2D = $Player/Sensor
@onready var effects_root: Node2D = $Effects
@onready var jump_dust: GPUParticles2D = $Effects/JumpDust
@onready var slide_dust: GPUParticles2D = $Effects/SlideDust
@onready var hit_particles: GPUParticles2D = $Effects/HitParticles
@onready var camera: Camera2D = $Camera2D

var _spawn_timer: float = 0.0
var _is_sliding: bool = false
var _slide_time_left: float = 0.0
var _slide_duration: float = 0.48
var _base_player_shape_size: Vector2
var _last_touch_position: Vector2 = Vector2.ZERO
var _touch_active: bool = false


func _ready() -> void:
	_base_player_shape_size = (player_shape.shape as RectangleShape2D).size
	_randomize_seed()
	_spawn_initial_obstacles()
	if not player_sensor.area_entered.is_connected(_on_player_sensor_area_entered):
		player_sensor.area_entered.connect(_on_player_sensor_area_entered)


func _physics_process(delta: float) -> void:
	_scroll_world(delta)
	_handle_player_input()
	_apply_player_physics(delta)
	_update_slide_state(delta)
	_update_obstacle_spawning(delta)
	_cleanup_obstacles()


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


func _scroll_world(delta: float) -> void:
	parallax_background.scroll_offset.x += world_speed * delta
	for child in obstacles_root.get_children():
		if child is Node2D:
			(child as Node2D).position.x -= world_speed * delta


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


func _update_obstacle_spawning(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return

	_spawn_mechanical_obstacle()
	_spawn_timer = obstacle_spawn_interval + randf_range(-0.45, 0.35)


func _spawn_initial_obstacles() -> void:
	for i in 3:
		_spawn_mechanical_obstacle(900.0 + i * 340.0)
	_spawn_timer = obstacle_spawn_interval


func _spawn_mechanical_obstacle(x_position: float = -1.0) -> void:
	var obstacle_type := randi() % 4
	var spawn_x := x_position
	if spawn_x < 0.0:
		spawn_x = camera.position.x + randf_range(obstacle_min_gap, obstacle_max_gap)

	var obstacle := Node2D.new()
	obstacle.position = Vector2(spawn_x, 598)
	obstacle.add_to_group("runner_obstacle")
	obstacles_root.add_child(obstacle)

	match obstacle_type:
		0:
			_build_laser_gate(obstacle)
		1:
			_build_concrete_pillar(obstacle)
		2:
			_build_guard_bot(obstacle)
		_:
			_build_auto_door(obstacle)


func _build_laser_gate(root: Node2D) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2.ZERO
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(120, 20)
	shape.shape = rect
	body.add_child(shape)

	var visual := ColorRect.new()
	visual.color = Color(1.0, 0.15, 0.2, 0.58)
	visual.size = Vector2(120, 8)
	visual.position = Vector2(-60, -4)
	root.add_child(visual)
	root.add_child(body)

	_add_hit_area(root, Vector2(120, 20), Vector2.ZERO)


func _build_concrete_pillar(root: Node2D) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60, 130)
	shape.shape = rect
	shape.position = Vector2(0, -55)
	body.add_child(shape)

	var visual := ColorRect.new()
	visual.color = Color(0.13, 0.13, 0.16, 1.0)
	visual.size = Vector2(60, 130)
	visual.position = Vector2(-30, -120)
	root.add_child(visual)
	root.add_child(body)

	_add_hit_area(root, Vector2(60, 130), Vector2(0, -55))


func _build_guard_bot(root: Node2D) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(78, 70)
	shape.shape = rect
	shape.position = Vector2(0, -25)
	body.add_child(shape)

	var visual := Polygon2D.new()
	visual.color = Color(0.07, 0.07, 0.09, 1.0)
	visual.polygon = PackedVector2Array([
		Vector2(-40, -60),
		Vector2(40, -60),
		Vector2(30, 10),
		Vector2(-30, 10)
	])
	root.add_child(visual)

	var eye := ColorRect.new()
	eye.color = Color(0.95, 0.22, 0.22, 0.8)
	eye.size = Vector2(24, 5)
	eye.position = Vector2(-12, -36)
	root.add_child(eye)
	root.add_child(body)

	_add_hit_area(root, Vector2(78, 70), Vector2(0, -25))


func _build_auto_door(root: Node2D) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(90, 120)
	shape.shape = rect
	shape.position = Vector2(0, -60)
	body.add_child(shape)

	var visual := ColorRect.new()
	visual.color = Color(0.08, 0.1, 0.13, 1.0)
	visual.size = Vector2(90, 120)
	visual.position = Vector2(-45, -120)
	root.add_child(visual)

	var strip := ColorRect.new()
	strip.color = Color(0.34, 0.89, 0.96, 0.45)
	strip.size = Vector2(12, 120)
	strip.position = Vector2(-6, -120)
	root.add_child(strip)
	root.add_child(body)

	_add_hit_area(root, Vector2(90, 120), Vector2(0, -60))


func _add_hit_area(root: Node2D, area_size: Vector2, area_position: Vector2) -> void:
	var area := Area2D.new()
	area.collision_layer = 4
	area.collision_mask = 0
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = area_size
	collision.shape = rect
	collision.position = area_position
	area.add_child(collision)
	root.add_child(area)


func _cleanup_obstacles() -> void:
	for child in obstacles_root.get_children():
		if child is Node2D and (child as Node2D).global_position.x < camera.global_position.x - 700.0:
			child.queue_free()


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


func _randomize_seed() -> void:
	seed(Time.get_unix_time_from_system())
