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
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var visual_root: Node2D = $Visual
@onready var head_line: Line2D = $Visual/Head
@onready var body_line: Line2D = $Visual/Body
@onready var arms_line: Line2D = $Visual/Arms
@onready var left_leg_line: Line2D = $Visual/LeftLeg
@onready var right_leg_line: Line2D = $Visual/RightLeg

var _is_sliding := false
var _is_climbing := false
var _slide_time_left := 0.0
var _climb_target_y := 0.0
var _base_shape_size: Vector2
var _run_cycle_time := 0.0
var _use_sprite_animation := false
var _vault_anim_time_left := 0.0
var _roll_anim_time_left := 0.0
var _grapple_anim_time_left := 0.0

var control_mode: String = "touch"

var _touch_active := false
var _last_touch_position := Vector2.ZERO

signal player_hit
signal powerup_collected(item_id: String)
signal run_coin_collected(amount: int)

var _ghost_mode_active := false
var _default_collision_mask := 0
const OBSTACLE_COLLISION_MASK := 1 << 1
const BASE_ANIMATIONS := ["idle", "run", "jump", "slide", "climb"]
const ANIMATION_MIN_FRAMES := {
	"idle": 1,
	"run": 2,
	"jump": 1,
	"slide": 1,
	"climb": 1
}
const FALL_ANIMATION := "fall"
const VAULT_ANIMATION := "vault"
const ROLL_ANIMATION := "roll"
const GRAPPLE_ANIMATION := "grapple"

@export var auto_run_animation := true
@export var vault_animation_duration := 0.34
@export var roll_animation_duration := 0.36
@export var grapple_animation_duration := 0.42


func _ready() -> void:
	_load_settings()
	_base_shape_size = (player_shape.shape as RectangleShape2D).size
	_default_collision_mask = collision_mask | OBSTACLE_COLLISION_MASK
	collision_mask = _default_collision_mask
	_setup_visual_mode()

	if not sensor.area_entered.is_connected(_on_hit):
		sensor.area_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_update_animation_action_timers(delta)
	if _is_climbing:
		_process_climb(delta)
		_update_visuals(delta)
		return

	_handle_input()
	_check_auto_climb()
	_apply_gravity(delta)
	_update_slide(delta)
	move_and_slide()
	_update_visuals(delta)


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


func _update_visual_pose(delta: float) -> void:
	if head_line == null or arms_line == null or body_line == null or left_leg_line == null or right_leg_line == null:
		return

	_run_cycle_time += delta * clampf(6.8 + absf(velocity.y) * 0.01, 4.5, 11.5)
	var cycle := sin(_run_cycle_time)
	var opposite_cycle := sin(_run_cycle_time + PI)

	if _is_climbing:
		visual_root.position.y = lerpf(visual_root.position.y, -8.0, 0.3)
		head_line.points = PackedVector2Array([
			Vector2(7, -34), Vector2(15, -32), Vector2(18, -24), Vector2(14, -16),
			Vector2(6, -14), Vector2(1, -19), Vector2(1, -28)
		])
		body_line.points = PackedVector2Array([Vector2(2, -10), Vector2(10, 20)])
		# Parkour climb: one arm extended to grab obstacle, one arm pushing body up.
		arms_line.points = PackedVector2Array([Vector2(1, -8), Vector2(14, -28), Vector2(22, -39), Vector2(8, -3), Vector2(15, 6)])
		left_leg_line.points = PackedVector2Array([Vector2(10, 20), Vector2(1, 34), Vector2(9, 45)])
		right_leg_line.points = PackedVector2Array([Vector2(10, 20), Vector2(20, 33), Vector2(27, 44)])
		return

	if _is_sliding:
		visual_root.position.y = lerpf(visual_root.position.y, 9.0, 0.35)
		head_line.points = PackedVector2Array([
			Vector2(9, -20), Vector2(16, -18), Vector2(18, -12), Vector2(15, -6),
			Vector2(9, -4), Vector2(4, -7), Vector2(4, -15)
		])
		# Football tackle slide silhouette.
		body_line.points = PackedVector2Array([Vector2(-2, 10), Vector2(20, 16)])
		arms_line.points = PackedVector2Array([Vector2(0, 9), Vector2(16, 15), Vector2(26, 19), Vector2(10, 8), Vector2(23, 11)])
		left_leg_line.points = PackedVector2Array([Vector2(20, 16), Vector2(34, 21), Vector2(42, 26)])
		right_leg_line.points = PackedVector2Array([Vector2(19, 16), Vector2(8, 24), Vector2(0, 29)])
		return

	visual_root.position.y = lerpf(visual_root.position.y, 0.0, 0.22)
	var airborne_lift := -6.0 if not is_on_floor() else 0.0
	var arm_swing := cycle * 7.8
	var leg_swing := cycle * 10.5
	var torso_tilt := 2.0 + cycle * 1.1

	head_line.points = PackedVector2Array([
		Vector2(7, -34 + airborne_lift), Vector2(15, -32 + airborne_lift), Vector2(18, -24 + airborne_lift),
		Vector2(14, -16 + airborne_lift), Vector2(6, -14 + airborne_lift), Vector2(1, -19 + airborne_lift),
		Vector2(1, -28 + airborne_lift)
	])
	body_line.points = PackedVector2Array([
		Vector2(1, -9 + airborne_lift),
		Vector2(9 + torso_tilt, 22 + airborne_lift)
	])
	arms_line.points = PackedVector2Array([
		Vector2(2, -2 + airborne_lift),
		Vector2(12 + arm_swing * 0.45, 8 + airborne_lift),
		Vector2(20 + arm_swing * 0.55, 15 + airborne_lift),
		Vector2(9, 3 + airborne_lift),
		Vector2(18 + opposite_cycle * 0.5, 12 + airborne_lift)
	])
	left_leg_line.points = PackedVector2Array([
		Vector2(9 + torso_tilt, 22 + airborne_lift),
		Vector2(2 + leg_swing * 0.45, 35 + airborne_lift),
		Vector2(10 + leg_swing * 0.6, 46 + airborne_lift)
	])
	right_leg_line.points = PackedVector2Array([
		Vector2(9 + torso_tilt, 22 + airborne_lift),
		Vector2(18 - leg_swing * 0.4, 35 + airborne_lift),
		Vector2(26 - leg_swing * 0.55, 46 + airborne_lift)
	])


func _setup_visual_mode() -> void:
	_use_sprite_animation = _can_use_sprite_animation()
	visual_root.visible = not _use_sprite_animation
	anim_sprite.visible = _use_sprite_animation
	if _use_sprite_animation:
		_update_animation()


func _can_use_sprite_animation() -> bool:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return false
	for animation_name in BASE_ANIMATIONS:
		if not anim_sprite.sprite_frames.has_animation(animation_name):
			return false
		var frame_count := anim_sprite.sprite_frames.get_frame_count(animation_name)
		if frame_count < int(ANIMATION_MIN_FRAMES.get(animation_name, 1)):
			push_warning("Animation '%s' has too few frames (%d)." % [animation_name, frame_count])
			return false
		var first_frame := anim_sprite.sprite_frames.get_frame_texture(animation_name, 0)
		if first_frame == null:
			push_warning("Animation '%s' is missing its first texture frame." % animation_name)
			return false
		var expected_max_width := _base_shape_size.x * 4.0
		var expected_max_height := _base_shape_size.y * 4.0
		var frame_size := first_frame.get_size()
		if frame_size.x > expected_max_width or frame_size.y > expected_max_height:
			push_warning("Animation '%s' frame size %s looks unsliced. Use Add frames from sprite sheet in SpriteFrames." % [animation_name, str(frame_size)])
			return false
		if _looks_like_unsliced_sheet(first_frame):
			push_warning("Animation '%s' first frame appears to contain multiple poses. Slice the sprite sheet into per-pose frames." % animation_name)
			return false
	return true


func _looks_like_unsliced_sheet(texture: Texture2D) -> bool:
	var image := texture.get_image()
	if image == null or image.is_empty():
		return false
	image.decompress()
	if image.get_format() == Image.FORMAT_L8 or image.get_format() == Image.FORMAT_LA8:
		# Luminance images may not preserve alpha in a reliable way for blob checks.
		return false
	var size := image.get_size()
	if size.x <= 0 or size.y <= 0:
		return false

	var visited := PackedByteArray()
	visited.resize(size.x * size.y)
	var stack: Array[Vector2i] = []
	var significant_components := 0
	var alpha_threshold := 0.1
	var min_component_pixels := maxi(10, int(size.x * size.y * 0.01))
	var directions: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

	for y in range(size.y):
		for x in range(size.x):
			var idx: int = y * size.x + x
			if visited[idx] != 0:
				continue
			visited[idx] = 1
			if image.get_pixel(x, y).a <= alpha_threshold:
				continue

			var component_pixels := 0
			stack.append(Vector2i(x, y))
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				component_pixels += 1
				for direction in directions:
					var nx: int = p.x + direction.x
					var ny: int = p.y + direction.y
					if nx < 0 or ny < 0 or nx >= size.x or ny >= size.y:
						continue
					var n_idx: int = ny * size.x + nx
					if visited[n_idx] != 0:
						continue
					visited[n_idx] = 1
					if image.get_pixel(nx, ny).a > alpha_threshold:
						stack.append(Vector2i(nx, ny))

			if component_pixels >= min_component_pixels:
				significant_components += 1
				if significant_components > 1:
					return true

	return false


func _update_visuals(delta: float) -> void:
	if _use_sprite_animation:
		_update_animation()
		return
	_update_visual_pose(delta)


func _update_animation_action_timers(delta: float) -> void:
	if _vault_anim_time_left > 0.0:
		_vault_anim_time_left = maxf(0.0, _vault_anim_time_left - delta)
	if _roll_anim_time_left > 0.0:
		_roll_anim_time_left = maxf(0.0, _roll_anim_time_left - delta)
	if _grapple_anim_time_left > 0.0:
		_grapple_anim_time_left = maxf(0.0, _grapple_anim_time_left - delta)


func _update_animation() -> void:
	if anim_sprite == null:
		return
	if _grapple_anim_time_left > 0.0 and _play_if_exists(GRAPPLE_ANIMATION):
		return
	if _vault_anim_time_left > 0.0 and _play_if_exists(VAULT_ANIMATION):
		return
	if _roll_anim_time_left > 0.0 and _play_if_exists(ROLL_ANIMATION):
		return
	if _is_climbing and _play_if_exists("climb"):
		return
	if _is_sliding and _play_if_exists("slide"):
		return
	if not is_on_floor():
		if velocity.y > 70.0 and _play_if_exists(FALL_ANIMATION):
			return
		_play_if_exists("jump")
		return
	if auto_run_animation:
		_play_if_exists("run")
		return
	if absf(velocity.x) > 5.0:
		_play_if_exists("run")
	else:
		_play_if_exists("idle")


func _play_if_exists(animation_name: String) -> bool:
	if anim_sprite.sprite_frames == null:
		return false
	if not anim_sprite.sprite_frames.has_animation(animation_name):
		return false
	if anim_sprite.animation == animation_name and anim_sprite.is_playing():
		return true
	anim_sprite.play(animation_name)
	return true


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
	_is_climbing = false
	_vault_anim_time_left = 0.0
	_roll_anim_time_left = 0.0
	_grapple_anim_time_left = 0.0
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


func trigger_vault_animation(duration: float = vault_animation_duration) -> void:
	_vault_anim_time_left = maxf(duration, 0.01)


func trigger_roll_animation(duration: float = roll_animation_duration) -> void:
	_roll_anim_time_left = maxf(duration, 0.01)


func trigger_grapple_animation(duration: float = grapple_animation_duration) -> void:
	_grapple_anim_time_left = maxf(duration, 0.01)
