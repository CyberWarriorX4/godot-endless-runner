extends CharacterBody2D
class_name Player

const SWIPE_THRESHOLD := 90.0
const SETTINGS_PATH := "user://settings.cfg"

@export var gravity: float = 2100.0
@export var jump_velocity: float = -760.0
@export var slide_duration: float = 0.48
@export var climb_height_min := 40.0
@export var climb_height_max := 140.0
@export var climb_speed := 520.0

@onready var player_shape: CollisionShape2D = $CollisionShape2D
@onready var sensor: Area2D = $Sensor
@onready var front_ray: RayCast2D = $FrontRay

@onready var jump_dust: GPUParticles2D = $Effects/JumpDust
@onready var slide_dust: GPUParticles2D = $Effects/SlideDust
@onready var hit_particles: GPUParticles2D = $Effects/HitParticles

var _is_sliding := false
var _is_climbing := false
var _slide_time_left := 0.0
var _climb_target_y := 0.0
var _base_shape_size: Vector2

var control_mode: String = "touch"

var _touch_active := false
var _last_touch_position := Vector2.ZERO

signal player_hit
signal powerup_collected(item_id: String)
signal run_coin_collected(amount: int)

var _ghost_mode_active := false
var _default_collision_mask := 0
const OBSTACLE_COLLISION_MASK := 1 << 1


func _ready() -> void:
	_load_settings()
	_base_shape_size = (player_shape.shape as RectangleShape2D).size
	_default_collision_mask = collision_mask | OBSTACLE_COLLISION_MASK
	collision_mask = _default_collision_mask

	if not sensor.area_entered.is_connected(_on_hit):
		sensor.area_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	if _is_climbing:
		_process_climb(delta)
		return

	_handle_input()
	_check_auto_climb()
	_apply_gravity(delta)
	_update_slide(delta)
	move_and_slide()


# =========================
# INPUT SYSTEM
# =========================

func _input(event: InputEvent) -> void:
	if control_mode != "touch":
		return

	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			_touch_active = true
			_last_touch_position = touch_event.position
		else:
			if _touch_active:
				_jump()
			_touch_active = false

	elif event is InputEventScreenDrag and _touch_active:
		var drag_event := event as InputEventScreenDrag
		var swipe := drag_event.position - _last_touch_position

		if swipe.y > SWIPE_THRESHOLD:
			_touch_active = false
			_slide()
		elif swipe.y < -SWIPE_THRESHOLD:
			_touch_active = false
			_jump()


func _handle_input() -> void:
	if control_mode == "keyboard":
		if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up"):
			_jump()

		if Input.is_action_just_pressed("ui_down"):
			_slide()
	elif control_mode == "mouse":
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_jump()

		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_slide()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		control_mode = _normalize_control_mode(str(config.get_value("gameplay", "control_method", "touch")))


func _normalize_control_mode(mode: String) -> String:
	match mode:
		"tap", "swipe":
			return "touch"
		"touch", "keyboard", "mouse":
			return mode
		_:
			return "touch"


# =========================
# MOVEMENT
# =========================

func _jump() -> void:
	if _is_climbing:
		return

	if is_on_floor():
		velocity.y = jump_velocity
		_play_jump_fx()


func _slide() -> void:
	if _is_climbing or not is_on_floor() or _is_sliding:
		return

	_is_sliding = true
	_slide_time_left = slide_duration

	var shape := player_shape.shape as RectangleShape2D
	shape.size = Vector2(_base_shape_size.x, _base_shape_size.y * 0.58)
	player_shape.position.y = _base_shape_size.y * 0.18

	_play_slide_fx()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta


func _check_auto_climb() -> void:
	if _is_climbing or _is_sliding:
		return

	if not is_on_floor():
		return

	front_ray.force_raycast_update()
	if not front_ray.is_colliding():
		return

	var collider := front_ray.get_collider()
	if collider == null or not collider is CollisionObject2D:
		return

	var obstacle_top := _get_collider_top(collider as CollisionObject2D)
	if is_nan(obstacle_top):
		return

	var height_diff := _get_player_feet_y() - obstacle_top
	if height_diff > climb_height_min and height_diff < climb_height_max:
		_start_climb(obstacle_top - _get_player_half_height())


func _get_collider_top(collider: CollisionObject2D) -> float:
	for child in collider.get_children():
		if child is CollisionShape2D:
			var collision_shape := child as CollisionShape2D
			if collision_shape.shape is RectangleShape2D:
				var rectangle := collision_shape.shape as RectangleShape2D
				return collision_shape.global_position.y - rectangle.size.y * 0.5

	return NAN


func _get_player_half_height() -> float:
	var shape := player_shape.shape as RectangleShape2D
	return shape.size.y * 0.5


func _get_player_feet_y() -> float:
	return global_position.y + _get_player_half_height()


func _start_climb(target_y: float) -> void:
	_is_climbing = true
	_climb_target_y = target_y
	velocity = Vector2.ZERO


func _process_climb(delta: float) -> void:
	var direction: float = signf(_climb_target_y - global_position.y)
	velocity = Vector2.ZERO
	velocity.y = direction * climb_speed

	move_and_slide()

	if absf(global_position.y - _climb_target_y) < maxf(6.0, climb_speed * delta):
		global_position.y = _climb_target_y
		_finish_climb()


func _finish_climb() -> void:
	_is_climbing = false
	velocity = Vector2.ZERO


func _update_slide(delta: float) -> void:
	if not _is_sliding:
		return

	_slide_time_left -= delta

	if _slide_time_left <= 0.0:
		_reset_slide()


func _reset_slide() -> void:
	_is_sliding = false

	var shape := player_shape.shape as RectangleShape2D
	shape.size = _base_shape_size
	player_shape.position = Vector2.ZERO


# =========================
# EFFECTS
# =========================

func _play_jump_fx() -> void:
	jump_dust.global_position = global_position + Vector2(0, 40)
	jump_dust.restart()


func _play_slide_fx() -> void:
	slide_dust.global_position = global_position + Vector2(0, 42)
	slide_dust.restart()


func _play_hit_fx() -> void:
	hit_particles.global_position = global_position + Vector2(10, -18)
	hit_particles.restart()


# =========================
# HIT / COLLISION
# =========================

func _on_hit(_area: Area2D) -> void:
	if _area != null and bool(_area.get_meta("is_powerup", false)):
		var item_id := str(_area.get_meta("item_id", ""))
		if not item_id.is_empty():
			powerup_collected.emit(item_id)
		_area.call_deferred("queue_free")
		return
	if _area != null and bool(_area.get_meta("is_run_coin", false)):
		var run_coin_amount := maxi(1, int(_area.get_meta("run_coin_amount", 1)))
		run_coin_collected.emit(run_coin_amount)
		_area.call_deferred("queue_free")
		return

	if _ghost_mode_active:
		return
	_play_hit_fx()
	emit_signal("player_hit")


func set_ghost_mode(active: bool) -> void:
	_ghost_mode_active = active
	if active:
		# Keep trigger collection active while phasing through world obstacles only.
		collision_mask = _default_collision_mask & ~OBSTACLE_COLLISION_MASK
		velocity.y = maxf(velocity.y, 120.0)
		front_ray.enabled = false
	else:
		collision_mask = _default_collision_mask
		front_ray.enabled = true


func reset_after_revive(revive_position: Vector2 = Vector2.INF) -> void:
	_reset_slide()
	set_ghost_mode(false)
	velocity = Vector2.ZERO
	if is_finite(revive_position.x) and is_finite(revive_position.y):
		global_position = revive_position
	else:
		global_position.y = 560.0
	sensor.set_deferred("monitoring", false)
	var timer := get_tree().create_timer(0.75)
	await timer.timeout
	sensor.set_deferred("monitoring", true)
