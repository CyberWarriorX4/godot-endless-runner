extends CharacterBody2D

## Endless-runner player controller for Godot 4.x.
## Features:
## - Auto-running on X axis
## - Tap/press jump
## - Swipe-down (or keyboard down) dodge
## - Physics-based movement with gravity + move_and_slide

signal jumped
signal dodged(duration: float)
signal dodge_ended

@export_category("Movement")
@export var run_speed: float = 280.0
@export var jump_velocity: float = -540.0
@export var gravity_scale: float = 1.0
@export var terminal_velocity: float = 1800.0

@export_category("Dodge")
@export var dodge_duration: float = 0.45
@export var dodge_scale_y: float = 0.55
@export var dodge_fall_multiplier: float = 1.6
@export var dodge_requires_floor: bool = true
@export var collision_shape_path: NodePath

@export_category("Appearance")
@export var sprite_path: NodePath

@export_category("Touch Input")
@export var tap_max_movement: float = 32.0
@export var swipe_min_distance: float = 90.0

var _is_dodging: bool = false
var _is_game_active: bool = true
var _dodge_timer: float = 0.0
var _touch_active: bool = false
var _touch_start_position: Vector2 = Vector2.ZERO
var _touch_last_position: Vector2 = Vector2.ZERO
var _tap_cancelled_by_swipe: bool = false

var _default_shape_scale: Vector2 = Vector2.ONE
@onready var _collision_shape: CollisionShape2D = (
	get_node_or_null(collision_shape_path) as CollisionShape2D
)
@onready var _sprite: CanvasItem = get_node_or_null(sprite_path) as CanvasItem

func _ready() -> void:
	add_to_group("player")
	if _collision_shape:
		_default_shape_scale = _collision_shape.scale

func _physics_process(delta: float) -> void:
	if not _is_game_active:
		return

	_apply_gravity(delta)
	_handle_actions()
	_update_dodge(delta)

	velocity.x = run_speed
	move_and_slide()

func _input(event: InputEvent) -> void:
	if not _is_game_active:
		return

	if event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event)

func set_game_active(is_active: bool) -> void:
	_is_game_active = is_active
	if not _is_game_active:
		velocity = Vector2.ZERO
		_end_dodge()

func apply_skin_color(skin_color: Color) -> void:
	if _sprite:
		_sprite.modulate = skin_color

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		var gravity := ProjectSettings.get_setting("physics/2d/default_gravity") as float
		var gravity_multiplier := gravity_scale
		if _is_dodging:
			gravity_multiplier *= dodge_fall_multiplier
		velocity.y = min(velocity.y + gravity * gravity_multiplier * delta, terminal_velocity)
	elif velocity.y > 0.0:
		velocity.y = 0.0

func _handle_actions() -> void:
	var jump_pressed := Input.is_action_just_pressed("ui_accept") \
		or Input.is_action_just_pressed("ui_up") \
		or Input.is_action_just_pressed("ui_select")

	if jump_pressed:
		_attempt_jump()

	var dodge_pressed := Input.is_action_just_pressed("ui_down")
	if dodge_pressed:
		_attempt_dodge()

func _attempt_jump() -> void:
	if not is_on_floor():
		return

	_end_dodge()
	velocity.y = jump_velocity
	emit_signal("jumped")

func _attempt_dodge() -> void:
	if _is_dodging:
		return
	if dodge_requires_floor and not is_on_floor():
		return

	_is_dodging = true
	_dodge_timer = dodge_duration
	_apply_dodge_collision_scale(true)
	emit_signal("dodged", dodge_duration)

func _update_dodge(delta: float) -> void:
	if not _is_dodging:
		return

	_dodge_timer -= delta
	if _dodge_timer <= 0.0:
		_end_dodge()

func _end_dodge() -> void:
	if not _is_dodging:
		return

	_is_dodging = false
	_dodge_timer = 0.0
	_apply_dodge_collision_scale(false)
	emit_signal("dodge_ended")

func _apply_dodge_collision_scale(enable_dodge: bool) -> void:
	if not _collision_shape:
		return

	if enable_dodge:
		_collision_shape.scale = Vector2(_default_shape_scale.x, _default_shape_scale.y * dodge_scale_y)
	else:
		_collision_shape.scale = _default_shape_scale

func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touch_active = true
		_touch_start_position = event.position
		_touch_last_position = event.position
		_tap_cancelled_by_swipe = false
		return

	if not _touch_active:
		return

	var touch_distance := event.position.distance_to(_touch_start_position)
	var is_tap := (not _tap_cancelled_by_swipe) and touch_distance <= tap_max_movement
	if is_tap:
		_attempt_jump()

	_touch_active = false

func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	if not _touch_active:
		return

	_touch_last_position = event.position
	var drag_delta := _touch_last_position - _touch_start_position

	if drag_delta.y >= swipe_min_distance and absf(drag_delta.y) > absf(drag_delta.x):
		_tap_cancelled_by_swipe = true
		_attempt_dodge()
		_touch_active = false
