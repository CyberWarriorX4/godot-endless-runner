extends CharacterBody2D
class_name Player

const SWIPE_THRESHOLD := 90.0
const SETTINGS_PATH := "user://settings.cfg"

const STICKMAN_COLOR := Color(0.01, 0.01, 0.01, 1.0)
const STICKMAN_SHADOW_COLOR := Color(0.04, 0.04, 0.04, 0.45)
const STICKMAN_WIDTH := 11.0
const STICKMAN_OUTLINE_WIDTH := 2.6
const ACCENT_COLOR := Color(0.30, 0.95, 1.0, 1.0)
const STABLE_JITTER_BLEND_SPEED := 12.0
const JUMP_CUE_DURATION := 0.16
const JUMP_CUE_EYE_COLOR := Color(0.95, 0.98, 1.0, 1.0)


@export var gravity: float = 2100.0
@export var jump_velocity: float = -760.0
@export var slide_duration: float = 0.48
@export var climb_height_min := 40.0
@export var climb_height_max := 140.0
@export var climb_speed := 520.0
@export var climb_descent_speed := 640.0
@export var climb_exit_forward_clearance := 24.0
@export var auto_vault_height_max := 62.0
@export var auto_vault_floor_tolerance := 22.0
@export var auto_grapple_min_gap := 92.0
@export var auto_jump_front_detection_boost := 24.0
@export var auto_parkour_cooldown := 0.28
@export var parkour_collision_ignore_duration := 0.22
@export var climb_forward_clearance := 18.0
@export var stable_pose_enabled: bool = true
@export_range(0.0, 1.0, 0.01) var stable_pose_jitter_multiplier: float = 0.18
@export_range(1.0, 1.4, 0.01) var stickman_height_scale: float = 1.2
@export_range(1.0, 1.35, 0.01) var limb_length_scale: float = 1.18
@export_range(1.0, 1.4, 0.01) var torso_length_scale: float = 1.16
@export_range(0.0, 0.3, 0.01) var arm_curve_strength: float = 0.1
@export_range(0.0, 0.35, 0.01) var leg_curve_strength: float = 0.14
@export_range(1.0, 1.8, 0.01) var climb_arm_reach_scale: float = 1.34

@onready var player_shape: CollisionShape2D = $CollisionShape2D
@onready var sensor: Area2D = $Sensor
@onready var front_ray: RayCast2D = $FrontRay

@onready var visual: Node2D = $Visual
@onready var head_fill: Polygon2D = $Visual/HeadFill
@onready var head_line: Line2D = $Visual/Head
@onready var body_line: Line2D = $Visual/Body
@onready var arms_line: Line2D = $Visual/Arms
@onready var back_arm_line: Line2D = $Visual/BackArm
@onready var left_leg_line: Line2D = $Visual/LeftLeg
@onready var right_leg_line: Line2D = $Visual/RightLeg
@onready var back_leg_line: Line2D = $Visual/BackLeg
@onready var eye_dot: Line2D = $Visual/EyeDot
@onready var weapon_line: Line2D = $Visual/Weapon
@onready var arms_trail_line: Line2D = $Visual/ArmsTrail
@onready var left_leg_trail_line: Line2D = $Visual/LeftLegTrail
@onready var right_leg_trail_line: Line2D = $Visual/RightLegTrail

@onready var jump_dust: GPUParticles2D = $Effects/JumpDust
@onready var slide_dust: GPUParticles2D = $Effects/SlideDust
@onready var hit_particles: GPUParticles2D = $Effects/HitParticles

var _is_sliding := false
var _is_climbing := false
var _slide_time_left := 0.0
var _climb_target_y := 0.0
var _climb_target_x := 0.0
var _climb_landing_y := 0.0
var _climb_exit_x := 0.0
var _climb_phase := 0
var _base_shape_size: Vector2
var _vault_anim_time_left := 0.0
var _roll_anim_time_left := 0.0
var _grapple_anim_time_left := 0.0
var _run_cycle_time := 0.0
var _movement_visual_speed := 300.0
var _left_arm_swing_offset := 0.0
var _right_arm_swing_offset := PI
var _visual_jitter := Vector2.ZERO
var _jump_cue_time_left := 0.0
var _parkour_action_cooldown_left := 0.0
var _parkour_collision_ignore_time_left := 0.0
var _parkour_collision_override_active := false
var _air_parkour_ready := false
var _last_obstacle_contact_time_left := 0.0
var _last_obstacle_contact_id := -1



var control_mode: String = "touch"

var _touch_active := false
var _last_touch_position := Vector2.ZERO

signal player_hit
signal powerup_collected(item_id: String)
signal run_coin_collected(amount: int)

var _ghost_mode_active := false
var _default_collision_mask := 0
const OBSTACLE_COLLISION_MASK := 1 << 1

@export var vault_animation_duration := 0.34
@export var roll_animation_duration := 0.36
@export var grapple_animation_duration := 0.42

var _vault_anim_total_duration := 0.34
var _roll_anim_total_duration := 0.36
var _grapple_anim_total_duration := 0.42

const CLIMB_PHASE_ASCEND := 0
const CLIMB_PHASE_DESCEND := 1
const AIR_PARKOUR_INPUT_WINDOW := 0.72
const PARKOUR_CONTACT_DISTANCE_BUFFER := 8.0
const PARKOUR_CONTACT_GRACE_TIME := 0.18


func _ready() -> void:
	_load_settings()
	_base_shape_size = (player_shape.shape as RectangleShape2D).size
	_default_collision_mask = collision_mask | OBSTACLE_COLLISION_MASK
	collision_mask = _default_collision_mask
	front_ray.enabled = true
	front_ray.collision_mask = OBSTACLE_COLLISION_MASK
	front_ray.collide_with_bodies = true
	front_ray.collide_with_areas = false
	front_ray.hit_from_inside = true
	_setup_visual_mode()

	if not sensor.area_entered.is_connected(_on_hit):
		sensor.area_entered.connect(_on_hit)
	_vault_anim_total_duration = vault_animation_duration
	_roll_anim_total_duration = roll_animation_duration
	_grapple_anim_total_duration = grapple_animation_duration


func _physics_process(delta: float) -> void:
	_update_animation_action_timers(delta)
	_update_obstacle_contact_cache(delta)
	if _is_climbing:
		_process_climb(delta)
		_update_visuals(delta)
		return

	_handle_input()
	_apply_gravity(delta)
	_update_slide(delta)
	move_and_slide()
	_capture_slide_contacts_for_parkour()
	_check_auto_parkour()
	_check_wall_stuck_parkour()
	if is_on_floor():
		_air_parkour_ready = false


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
		if _try_jump_triggered_vault():
			return
		_air_parkour_ready = true

		velocity.y = jump_velocity
		_jump_cue_time_left = JUMP_CUE_DURATION
		_play_jump_fx()
		return


	if _air_parkour_ready:
		_try_jump_triggered_air_parkour()



func _slide() -> void:
	if _is_climbing or not is_on_floor() or _is_sliding:
		return

	_is_sliding = true
	_slide_time_left = slide_duration

	var shape := player_shape.shape as RectangleShape2D
	shape.size = Vector2(_base_shape_size.x, _base_shape_size.y * 0.58)
	player_shape.position.y = _base_shape_size.y * 0.18

	_play_slide_fx()



func _get_front_obstacle_profile() -> Dictionary:
	_update_front_ray_for_jump_state()

	front_ray.force_raycast_update()
	if not front_ray.is_colliding():
		return {}

	var collider := front_ray.get_collider()
	if collider == null or not collider is CollisionObject2D:
		return {}
	return _get_obstacle_profile(collider as CollisionObject2D)



func _try_jump_triggered_vault() -> bool:
	if _is_climbing or _is_sliding or _parkour_action_cooldown_left > 0.0:
		return false
	var obstacle := _get_front_obstacle_profile()

	if obstacle.is_empty():
		return false
	var action_hint := str(obstacle.get("action_hint", ""))
	if action_hint != "vault":
		return false
	if not _should_auto_vault(obstacle):
		return false
	_start_auto_vault()
	return true


func _try_jump_triggered_air_parkour() -> bool:
	if _is_climbing or _is_sliding or _parkour_action_cooldown_left > 0.0:
		return false
	var obstacle := _get_front_obstacle_profile()
	if obstacle.is_empty():

		return false


	var action_hint := str(obstacle.get("action_hint", ""))
	if action_hint == "grapple" or action_hint == "zipline":
		if _should_auto_grapple(obstacle):
			_start_auto_grapple()
			_air_parkour_ready = false


			return true
		return false

	if action_hint == "climb" and (_should_auto_climb(obstacle) or _should_airborne_climb(obstacle)):
		_start_climb(obstacle)
		_air_parkour_ready = false

		return true

	return false


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta


func _check_auto_parkour() -> void:
	if _is_climbing or _is_sliding or _parkour_action_cooldown_left > 0.0:
		return

	_update_front_ray_for_jump_state()
	front_ray.force_raycast_update()
	if not front_ray.is_colliding():
		return

	var collider := front_ray.get_collider()
	if collider == null or not collider is CollisionObject2D:
		return

	var obstacle := _get_obstacle_profile(collider as CollisionObject2D)
	if obstacle.is_empty():
		return

	var action_hint := str(obstacle.get("action_hint", ""))
	match action_hint:
		"vault":
			if is_on_floor() and _should_auto_vault(obstacle):
				_start_auto_vault()
				return
		"climb":
			if _should_auto_climb(obstacle) or _should_airborne_climb(obstacle):
				_start_climb(obstacle)
				return
		"grapple", "zipline":
			if _should_auto_grapple(obstacle):
				_start_auto_grapple()
				return
		_:
			if _execute_hint_action(action_hint, obstacle):
				return

	if is_on_floor() and _should_auto_vault(obstacle):
		_start_auto_vault()
		return

	if _should_auto_climb(obstacle) or _should_airborne_climb(obstacle):
		_start_climb(obstacle)
		return

	if _should_auto_grapple(obstacle):
		_start_auto_grapple()
		return


func _update_front_ray_for_jump_state() -> void:
	var target := front_ray.target_position
	target.x = 40.0
	target.y = 0.0
	if not is_on_floor():
		target.x += auto_jump_front_detection_boost
		target.y = clampf(maxf(14.0, velocity.y * 0.045), -18.0, 38.0)

	front_ray.target_position = target


func _check_wall_stuck_parkour() -> void:
	if _is_climbing or _is_sliding or _parkour_action_cooldown_left > 0.0:
		return
	if is_on_floor():
		return
	if get_slide_collision_count() <= 0:
		return

	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		if collision == null:
			continue
		var wall_push := absf(collision.get_normal().x)
		if wall_push < 0.45:
			continue
		var collider := collision.get_collider()
		if collider == null or not collider is CollisionObject2D:
			continue
		var obstacle := _get_obstacle_profile(collider as CollisionObject2D)
		if obstacle.is_empty():
			continue
		if _should_auto_climb(obstacle) or _should_airborne_climb(obstacle):
			_start_climb(obstacle)
			return


func _execute_hint_action(action_hint: String, obstacle: Dictionary) -> bool:
	match action_hint:
		"vault":
			if _should_auto_vault(obstacle):
				_start_auto_vault()
				return true
		"climb":
			if _should_auto_climb(obstacle) or _should_airborne_climb(obstacle):
				_start_climb(obstacle)
				return true
		"grapple", "zipline":
			if _should_auto_grapple(obstacle):
				_start_auto_grapple()
				return true
	return false


func _get_obstacle_profile(collider: CollisionObject2D) -> Dictionary:
	if collider.has_meta("is_parkour_obstacle"):
		return {
			"collider_id": collider.get_instance_id(),
			"top": float(collider.get_meta("parkour_top_y", collider.global_position.y)),
			"bottom": float(collider.get_meta("parkour_bottom_y", collider.global_position.y)),
			"height": float(collider.get_meta("parkour_height", 0.0)),
			"width": float(collider.get_meta("parkour_width", 0.0)),
			"action_hint": str(collider.get_meta("parkour_action_hint", ""))
		}

	for child in collider.get_children():
		if child is CollisionShape2D:
			var collision_shape := child as CollisionShape2D
			if collision_shape.shape is RectangleShape2D:
				var rectangle := collision_shape.shape as RectangleShape2D
				var top := collision_shape.global_position.y - rectangle.size.y * 0.5
				var bottom := collision_shape.global_position.y + rectangle.size.y * 0.5
				return {
					"collider_id": collider.get_instance_id(),
					"top": top,
					"bottom": bottom,
					"height": rectangle.size.y,
					"width": rectangle.size.x,
					"action_hint": str(collider.get_meta("parkour_action_hint", ""))
				}

	return {}


func _should_auto_climb(obstacle: Dictionary) -> bool:
	if obstacle.is_empty():
		return false
	var action_hint := str(obstacle.get("action_hint", ""))
	if action_hint == "vault" or action_hint == "grapple" or action_hint == "zipline":
		return false
	if not _is_obstacle_touching_player(obstacle):
		return false
	var obstacle_height := float(obstacle["height"])
	var player_height := _get_player_half_height() * 2.0
	if obstacle_height <= player_height:
		return false
	var obstacle_top := float(obstacle["top"])
	var feet_y := _get_player_feet_y()
	if obstacle_top >= feet_y:
		return false
	var climb_target := obstacle_top - _get_player_half_height()
	var climb_distance := global_position.y - climb_target
	return climb_distance > 6.0 and climb_distance <= climb_height_max * 1.7


func _should_auto_vault(obstacle: Dictionary) -> bool:
	if obstacle.is_empty():
		return false
	var action_hint := str(obstacle.get("action_hint", ""))
	if action_hint == "climb" or action_hint == "grapple" or action_hint == "zipline":
		return false
	var obstacle_height := float(obstacle["height"])
	var player_height := _get_player_half_height() * 2.0
	if obstacle_height >= player_height:
		return false
	if not _is_obstacle_touching_player(obstacle):
		return false
	return true


func _should_airborne_climb(obstacle: Dictionary) -> bool:
	if is_on_floor() or obstacle.is_empty():
		return false
	if not _is_obstacle_touching_player(obstacle):
		return false
	var obstacle_height := float(obstacle["height"])
	var player_height := _get_player_half_height() * 2.0
	if obstacle_height <= player_height:
		return false
	var obstacle_top := float(obstacle["top"])
	var feet_y := _get_player_feet_y()
	var head_y := global_position.y - _get_player_half_height()
	var reach_min_y := head_y - 28.0
	var reach_max_y := feet_y + 18.0
	if obstacle_top < reach_min_y or obstacle_top > reach_max_y:
		return false
	var climb_target := obstacle_top - _get_player_half_height()
	var climb_distance := absf(global_position.y - climb_target)
	return climb_distance <= climb_height_max * 2.1


func _should_auto_grapple(obstacle: Dictionary) -> bool:
	var action_hint := str(obstacle.get("action_hint", ""))
	if action_hint == "zipline":
		if not _is_obstacle_touching_player(obstacle):
			return false
		return true
	if is_on_floor() or velocity.y < -420.0:
		return false
	var player_head_y := global_position.y - _get_player_half_height()
	var top_gap := player_head_y - float(obstacle["top"])
	return top_gap > auto_grapple_min_gap


func _is_obstacle_touching_player(obstacle: Dictionary) -> bool:
	var obstacle_id := int(obstacle.get("collider_id", -1))
	if obstacle_id != -1 and obstacle_id == _last_obstacle_contact_id and _last_obstacle_contact_time_left > 0.0:
		return true
	_update_front_ray_for_jump_state()
	front_ray.force_raycast_update()
	if not front_ray.is_colliding():
		return false
	var collider := front_ray.get_collider()
	if collider == null or not collider is CollisionObject2D:
		return false
	var collider_id := (collider as CollisionObject2D).get_instance_id()
	if obstacle_id != -1 and collider_id != obstacle_id:
		return false
	var collision_distance := global_position.distance_to(front_ray.get_collision_point())
	return collision_distance <= _get_player_half_width() + PARKOUR_CONTACT_DISTANCE_BUFFER


func _update_obstacle_contact_cache(delta: float) -> void:
	if _last_obstacle_contact_time_left > 0.0:
		_last_obstacle_contact_time_left = maxf(0.0, _last_obstacle_contact_time_left - delta)
		if _last_obstacle_contact_time_left <= 0.0:
			_last_obstacle_contact_id = -1


func _capture_slide_contacts_for_parkour() -> void:
	if get_slide_collision_count() <= 0:
		return
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		if collision == null:
			continue
		var collider := collision.get_collider()
		if collider == null or not collider is CollisionObject2D:
			continue
		var collider_body := collider as CollisionObject2D
		if not collider_body.has_meta("is_parkour_obstacle"):
			continue
		_last_obstacle_contact_id = collider_body.get_instance_id()
		_last_obstacle_contact_time_left = PARKOUR_CONTACT_GRACE_TIME
		return


func _start_auto_vault() -> void:
	trigger_vault_animation()
	velocity.y = minf(velocity.y, jump_velocity * 0.58)
	_set_parkour_cooldown()
	_set_parkour_collision_ignore(parkour_collision_ignore_duration)


func _start_auto_grapple() -> void:
	trigger_grapple_animation()
	velocity.y = minf(velocity.y, jump_velocity * 0.86)
	_set_parkour_cooldown()
	_set_parkour_collision_ignore(parkour_collision_ignore_duration + 0.06)


func _set_parkour_cooldown() -> void:
	_parkour_action_cooldown_left = auto_parkour_cooldown


func _set_parkour_collision_ignore(duration: float) -> void:
	_parkour_collision_ignore_time_left = maxf(_parkour_collision_ignore_time_left, duration)
	if _parkour_collision_override_active:
		return
	_parkour_collision_override_active = true
	_refresh_collision_mask()


func _refresh_collision_mask() -> void:
	if _ghost_mode_active:
		collision_mask = _default_collision_mask & ~OBSTACLE_COLLISION_MASK
		return
	if _parkour_collision_override_active:
		collision_mask = _default_collision_mask & ~OBSTACLE_COLLISION_MASK
		return
	collision_mask = _default_collision_mask


func _get_player_half_height() -> float:
	var shape := player_shape.shape as RectangleShape2D
	return shape.size.y * 0.5


func _get_player_half_width() -> float:
	var shape := player_shape.shape as RectangleShape2D
	return shape.size.x * 0.5


func _get_player_feet_y() -> float:
	return global_position.y + _get_player_half_height()


func _start_climb(obstacle: Dictionary) -> void:
	_is_climbing = true
	_climb_phase = CLIMB_PHASE_ASCEND
	_climb_landing_y = global_position.y
	_climb_target_y = float(obstacle["top"]) - _get_player_half_height()
	_climb_target_x = global_position.x
	if obstacle.has("width"):
		var target_offset_x := float(obstacle["width"]) * 0.5 + _get_player_half_width() + climb_forward_clearance
		_climb_target_x += target_offset_x
	_climb_exit_x = _climb_target_x + climb_exit_forward_clearance + _get_player_half_width() * 0.35
	velocity = Vector2.ZERO
	trigger_vault_animation()
	_set_parkour_collision_ignore(maxf(parkour_collision_ignore_duration, 0.42))


func _process_climb(delta: float) -> void:
	var target_position := Vector2(_climb_target_x, _climb_target_y)
	var climb_phase_speed := climb_speed
	if _climb_phase == CLIMB_PHASE_DESCEND:
		target_position = Vector2(_climb_exit_x, _climb_landing_y)
		climb_phase_speed = climb_descent_speed

	var to_target := target_position - global_position
	if to_target.length_squared() <= 0.01:
		if _climb_phase == CLIMB_PHASE_ASCEND:
			_begin_climb_descent()
		else:
			_finish_climb()
		return

	velocity = to_target.normalized() * climb_phase_speed
	move_and_slide()

	if global_position.distance_to(target_position) < maxf(6.0, climb_phase_speed * delta):
		global_position = target_position
		if _climb_phase == CLIMB_PHASE_ASCEND:
			_begin_climb_descent()
		else:
			_finish_climb()


func _begin_climb_descent() -> void:
	_climb_phase = CLIMB_PHASE_DESCEND
	velocity = Vector2.ZERO
	_set_parkour_collision_ignore(maxf(_parkour_collision_ignore_time_left, 0.2))


func _finish_climb() -> void:
	_is_climbing = false
	_climb_phase = CLIMB_PHASE_ASCEND
	velocity = Vector2.ZERO
	_set_parkour_cooldown()
	_set_parkour_collision_ignore(0.1)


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


func _setup_visual_mode() -> void:
	visual.scale = Vector2(1.0, stickman_height_scale)
	head_fill.color = STICKMAN_COLOR
	for line in [head_line, body_line, arms_line, left_leg_line, right_leg_line]:
		line.default_color = STICKMAN_COLOR
		line.width = STICKMAN_WIDTH + STICKMAN_OUTLINE_WIDTH
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.joint_mode = Line2D.LINE_JOINT_ROUND


	for shadow_line in [back_arm_line, back_leg_line]:
		shadow_line.default_color = STICKMAN_SHADOW_COLOR
		shadow_line.width = STICKMAN_WIDTH - 1.2
		shadow_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		shadow_line.end_cap_mode = Line2D.LINE_CAP_ROUND
		shadow_line.joint_mode = Line2D.LINE_JOINT_ROUND

	eye_dot.default_color = ACCENT_COLOR
	eye_dot.width = 3.8
	eye_dot.begin_cap_mode = Line2D.LINE_CAP_ROUND
	eye_dot.end_cap_mode = Line2D.LINE_CAP_ROUND
	weapon_line.visible = false

	for trail in [arms_trail_line, left_leg_trail_line, right_leg_trail_line]:
		trail.visible = false


	_update_visuals(0.0)


func _update_visuals(delta: float) -> void:
	var reference_speed := maxf(_movement_visual_speed, absf(velocity.x))
	var velocity_factor := clampf(reference_speed / 300.0, 0.0, 1.45)
	var cycle_speed := 10.4 + velocity_factor * 4.8
	_run_cycle_time += delta * cycle_speed

	var jitter_strength := 0.7 + velocity_factor * 1.3
	if not is_on_floor():
		jitter_strength += 0.4
	if stable_pose_enabled:
		jitter_strength *= stable_pose_jitter_multiplier
	var target_jitter := Vector2(
		randf_range(-jitter_strength * 0.3, jitter_strength * 0.3),
		randf_range(-jitter_strength * 0.2, jitter_strength * 0.2)
	)
	var jitter_lerp := clampf(delta * STABLE_JITTER_BLEND_SPEED, 0.0, 1.0)
	_visual_jitter = _visual_jitter.lerp(target_jitter, jitter_lerp)

	if _grapple_anim_time_left > 0.0:
		_draw_grapple_pose()
		return
	if _vault_anim_time_left > 0.0:
		_draw_vault_pose()
		return
	if _roll_anim_time_left > 0.0:
		_draw_roll_pose()
		return
	if _is_climbing:
		_draw_climb_pose()
		return
	if _is_sliding:
		_draw_slide_pose()
		return
	if not is_on_floor():
		_draw_jump_pose(velocity_factor)
		return
	if stable_pose_enabled and reference_speed < 60.0:
		_draw_ready_run_pose()
		return
	_draw_run_pose(velocity_factor)


func _draw_ready_run_pose() -> void:
	back_arm_line.default_color = STICKMAN_SHADOW_COLOR
	back_leg_line.default_color = STICKMAN_SHADOW_COLOR
	var cycle := _run_cycle_time
	var breathe := sin(cycle * 1.5) * 0.4
	var shoulder := Vector2(-13.5, -16.8 + breathe)
	var hip := Vector2(-5.0, 12.0 + breathe * 0.5)
	var head_center := shoulder + Vector2(-2.5, -11.2)
	_draw_head(head_center + _visual_jitter * 0.18, 9.4)
	body_line.points = PackedVector2Array([
		hip + _visual_jitter * 0.3,
		shoulder + Vector2(1.0, -2.8) + _visual_jitter * 0.3
	])

	var front_knee := hip + Vector2(6.8, 18.0)
	var front_foot := hip + Vector2(10.0, 33.8)
	var back_knee := hip + Vector2(-4.8, 20.8)
	var back_foot := hip + Vector2(-7.0, 35.2)
	left_leg_line.points = PackedVector2Array([
		hip + Vector2(-1.6, 0.0) + _visual_jitter * 0.25,
		front_knee + _visual_jitter * 0.2,
		front_foot + _visual_jitter * 0.15
	])
	right_leg_line.points = PackedVector2Array([
		hip + Vector2(1.8, 0.8) + _visual_jitter * 0.25,
		back_knee + _visual_jitter * 0.2,
		back_foot + _visual_jitter * 0.15
	])
	back_leg_line.points = PackedVector2Array([
		hip + Vector2(0.0, 0.9) + _visual_jitter * 0.15,
		back_knee + Vector2(-0.8, 1.2) + _visual_jitter * 0.12,
		back_foot + Vector2(-1.0, 1.4) + _visual_jitter * 0.1
	])

	var left_hand := shoulder + Vector2(-10.0, 10.0 + sin(cycle * 1.1) * 0.35)
	var right_hand := shoulder + Vector2(14.0, -2.6 + sin(cycle * 1.4 + 0.3) * 0.6)
	arms_line.points = PackedVector2Array([
		left_hand + _visual_jitter * 0.25,
		shoulder + Vector2(0.0, 2.2) + _visual_jitter * 0.25,
		right_hand + _visual_jitter * 0.25
	])
	back_arm_line.points = PackedVector2Array([
		shoulder + Vector2(-0.6, 2.0) + _visual_jitter * 0.15,
		shoulder + Vector2(9.2, 12.0) + _visual_jitter * 0.12
	])
	_apply_limb_length_adjustment()
	_apply_ground_contact_to_legs()
	_set_weapon_pose(Vector2.ZERO, Vector2.ZERO)
	_update_trails(1.0)
	_update_eye(head_center, 0.32)
	visual.rotation = deg_to_rad(-10.0 + sin(cycle * 1.05) * 0.15)


func _draw_run_pose(velocity_factor: float) -> void:
	back_arm_line.default_color = STICKMAN_SHADOW_COLOR
	back_leg_line.default_color = STICKMAN_SHADOW_COLOR
	var cycle := _run_cycle_time

	var stride := 15.5 + velocity_factor * 2.7
	var leg_lift := 3.2 + velocity_factor * 1.2
	var hip := Vector2(-5.8, 10.2)
	var shoulder := Vector2(-11.6, -19.6)
	var head_center := shoulder + Vector2(-4.0, -12.0)
	var panic := 0.4 + velocity_factor * 0.4
	var bob := sin(cycle * 2.0) * (0.34 + velocity_factor * 0.26)

	hip.y += bob
	shoulder.y += bob * 0.95
	var body_curve := sin(cycle * 0.95 + 0.2) * 0.35
	_draw_head(head_center + _visual_jitter * 0.35, 9.2)
	body_line.points = PackedVector2Array([
		hip + _visual_jitter,
		shoulder + Vector2(body_curve, -2.0) + _visual_jitter
	])

	var leg_phase := sin(cycle * 1.48)
	var leg_phase_opposite := sin(cycle * 1.48 + PI)
	var front_foot := hip + Vector2(stride * leg_phase, 34.5 - leg_lift * maxf(leg_phase, 0.0))
	var back_foot := hip + Vector2(-stride * 0.88 * leg_phase, 35.2 - leg_lift * maxf(leg_phase_opposite, 0.0))
	left_leg_line.points = PackedVector2Array([
		hip + Vector2(-2.3, 0.0) + _visual_jitter * 0.5,
		front_foot + _visual_jitter * 0.3
	])
	right_leg_line.points = PackedVector2Array([
		hip + Vector2(2.5, 1.1) + _visual_jitter * 0.5,
		back_foot + _visual_jitter * 0.3
	])
	back_leg_line.points = PackedVector2Array([
		hip + Vector2(0.0, 0.8) + _visual_jitter * 0.22,
		back_foot + Vector2(-1.1, 0.8) + _visual_jitter * 0.16
	])

	var left_hand := shoulder + Vector2(-12.0 - stride * 0.46 * sin(cycle * 1.65 + _left_arm_swing_offset), 10.5 + 3.0 * sin(cycle * 1.05))
	var right_hand := shoulder + Vector2(15.0 + stride * 0.31 * sin(cycle * 1.45 + _right_arm_swing_offset), -3.8 - 2.6 * sin(cycle * 1.18 + 0.2))


	arms_line.points = PackedVector2Array([
		left_hand + _visual_jitter,
		shoulder + Vector2(0.0, 2.0) + _visual_jitter,
		right_hand + _visual_jitter
	])

	back_arm_line.points = PackedVector2Array([
		shoulder + Vector2(-1.0, 2.0) + _visual_jitter * 0.3,
		shoulder + Vector2(11.0, 12.0 + 3.5 * sin(cycle * 0.95 + PI * 0.15)) + _visual_jitter * 0.2
	])
	_apply_limb_length_adjustment(true, false)
	_apply_ground_contact_to_legs()
	_set_weapon_pose(Vector2.ZERO, Vector2.ZERO)
	_update_trails(1.0)
	_update_eye(head_center, panic)
	var run_lean_deg := -10.0 - 0.8 * panic + 0.45 * sin(cycle * 1.9)
	if stable_pose_enabled:
		run_lean_deg = -4.2 - 0.45 * panic + 0.2 * sin(cycle * 1.9)
	visual.rotation = deg_to_rad(run_lean_deg)



func _draw_jump_pose(velocity_factor: float = 0.0) -> void:
	var upward := velocity.y < 0.0
	var rise_mix := clampf(-velocity.y / 780.0, 0.0, 1.0)
	var shoulder := Vector2(-11.0, -18.0 - 1.4 * rise_mix)
	var hip := Vector2(-8.0, 10.6 + (1.6 if upward else 2.7))
	var reach_mix := 0.0
	if front_ray.is_colliding():
		reach_mix = clampf(0.1 + velocity_factor * 0.32, 0.0, 1.0)
	# Hide the gray back-limb shadows while airborne to avoid a double-image look.
	back_arm_line.default_color = Color(STICKMAN_SHADOW_COLOR.r, STICKMAN_SHADOW_COLOR.g, STICKMAN_SHADOW_COLOR.b, 0.0)
	back_leg_line.default_color = Color(STICKMAN_SHADOW_COLOR.r, STICKMAN_SHADOW_COLOR.g, STICKMAN_SHADOW_COLOR.b, 0.0)
	_draw_head(shoulder + Vector2(-6.8, -10.6) + _visual_jitter * 0.24, 7.8)
	body_line.points = PackedVector2Array([
		hip + Vector2(-0.6, 0.0) + _visual_jitter * 0.75,
		shoulder + Vector2(0.0, -1.0 * rise_mix) + _visual_jitter * 0.75
	])
	arms_line.points = PackedVector2Array([
		shoulder + Vector2(-11.4 - 3.0 * reach_mix, 0.8 - 6.8 * rise_mix) + _visual_jitter * 0.7,
		shoulder + Vector2(-1.0, 1.8) + _visual_jitter * 0.7,
		shoulder + Vector2(12.0 + 5.0 * reach_mix, 1.4 - 5.6 * rise_mix) + _visual_jitter * 0.7
	])
	back_arm_line.points = PackedVector2Array()
	var left_knee := hip + Vector2(-4.4, 18.5 + 2.0 * (1.0 - rise_mix))
	var left_foot := hip + Vector2(-6.8, 33.4 + 1.2 * (1.0 - rise_mix))
	var right_knee := hip + Vector2(5.2, 18.2 + 2.0 * (1.0 - rise_mix))
	var right_foot := hip + Vector2(7.8, 33.0 + 1.2 * (1.0 - rise_mix))
	left_leg_line.points = PackedVector2Array([hip + Vector2(-1.1, 0.1) + _visual_jitter * 0.6, left_knee + _visual_jitter * 0.35, left_foot + _visual_jitter * 0.28])
	right_leg_line.points = PackedVector2Array([hip + Vector2(1.1, 0.3) + _visual_jitter * 0.6, right_knee + _visual_jitter * 0.35, right_foot + _visual_jitter * 0.28])
	back_leg_line.points = PackedVector2Array()
	_apply_limb_length_adjustment()
	_set_weapon_pose(shoulder + Vector2(13.0, 3.0), Vector2(10.0, -13.0))
	_update_trails(0.09)
	_update_eye(shoulder + Vector2(-6.8, -10.6), 0.45)
	visual.rotation = deg_to_rad(-7.0 - 3.0 * rise_mix)


func _draw_slide_pose() -> void:
	back_arm_line.default_color = STICKMAN_SHADOW_COLOR
	back_leg_line.default_color = STICKMAN_SHADOW_COLOR
	var center := Vector2(-2.0, 14.8)
	_draw_head(center + Vector2(-12.8, -16.2) + _visual_jitter * 0.14, 7.2)
	body_line.points = PackedVector2Array([
		center + Vector2(-8.0, -4.8) + _visual_jitter * 0.65,
		center + Vector2(7.6, -7.4) + _visual_jitter * 0.65,
		center + Vector2(25.8, -5.8) + _visual_jitter * 0.65
	])
	arms_line.points = PackedVector2Array([
		center + Vector2(-5.0, -0.8) + _visual_jitter * 0.6,
		center + Vector2(6.2, -1.8) + _visual_jitter * 0.6,
		center + Vector2(19.0, -0.6) + _visual_jitter * 0.6
	])
	back_arm_line.points = PackedVector2Array([
		center + Vector2(-0.2, 0.8) + _visual_jitter * 0.18,
		center + Vector2(11.0, 3.2) + _visual_jitter * 0.15
	])
	# Football-style slide: front leg extended, rear leg trailing and bent.
	left_leg_line.points = PackedVector2Array([
		center + Vector2(5.0, 1.8) + _visual_jitter * 0.45,
		center + Vector2(42.0, 6.2) + _visual_jitter * 0.3
	])
	right_leg_line.points = PackedVector2Array([
		center + Vector2(3.8, 2.8) + _visual_jitter * 0.38,
		center + Vector2(15.2, 13.6) + _visual_jitter * 0.28,
		center + Vector2(24.0, 19.2) + _visual_jitter * 0.22
	])
	back_leg_line.points = PackedVector2Array([
		center + Vector2(3.0, 3.0) + _visual_jitter * 0.2,
		center + Vector2(14.4, 13.5) + _visual_jitter * 0.15
	])
	_apply_limb_length_adjustment(true, false)
	_apply_ground_contact_to_legs()
	_set_weapon_pose(center + Vector2(18.0, -0.2), Vector2(11.0, -1.0))
	_update_trails(0.1)
	_update_eye(center + Vector2(-12.8, -16.2), 0.3)
	visual.rotation = deg_to_rad(-4.0)


func _draw_climb_pose() -> void:
	back_arm_line.default_color = STICKMAN_SHADOW_COLOR
	back_leg_line.default_color = STICKMAN_SHADOW_COLOR
	var reach := sin(_run_cycle_time * 3.0)
	var shoulder := Vector2(-9.0, -14.0)
	var hip := Vector2(-8.0, 12.0)
	_draw_head(shoulder + Vector2(-6.0, -10.0) + _visual_jitter * 0.3, 7.0)
	body_line.points = PackedVector2Array([hip + _visual_jitter, shoulder + _visual_jitter])
	arms_line.points = PackedVector2Array([
		shoulder + Vector2(-12.0, -30.0 - 5.0 * reach) + _visual_jitter,
		shoulder + Vector2(-1.0, -2.0) + _visual_jitter,
		shoulder + Vector2(19.0, -22.0 + 4.0 * reach) + _visual_jitter
	])
	back_arm_line.points = PackedVector2Array([
		shoulder + Vector2(-0.2, -2.4) + _visual_jitter * 0.25,
		shoulder + Vector2(12.0, -13.0 + 2.2 * reach) + _visual_jitter * 0.2
	])
	left_leg_line.points = PackedVector2Array([hip + _visual_jitter, hip + Vector2(-12.0, 20.0) + _visual_jitter])
	right_leg_line.points = PackedVector2Array([hip + Vector2(2.0, 1.0) + _visual_jitter, hip + Vector2(13.0, 10.0) + _visual_jitter])
	back_leg_line.points = PackedVector2Array([
		hip + Vector2(0.0, 1.0) + _visual_jitter * 0.35,
		hip + Vector2(9.0, 16.0) + _visual_jitter * 0.25
	])
	_apply_limb_length_adjustment()
	_apply_climb_arm_reach()
	_set_weapon_pose(shoulder + Vector2(14.0, 15.0), Vector2(13.0, -18.0))
	_update_trails(0.14)
	_update_eye(shoulder + Vector2(-6.0, -10.0), 0.45)
	visual.rotation = deg_to_rad(-11.0)


func _draw_vault_pose() -> void:
	back_arm_line.default_color = STICKMAN_SHADOW_COLOR
	back_leg_line.default_color = STICKMAN_SHADOW_COLOR
	var progress := _get_animation_progress(_vault_anim_time_left, _vault_anim_total_duration)
	var shoulder := Vector2(-9.0 + 12.0 * progress, -10.0 + 7.0 * progress)
	var hip := Vector2(-6.0 + 13.0 * progress, 10.0 + 2.0 * sin(progress * PI))
	var lean := lerpf(-14.0, -47.0, sin(progress * PI))
	_draw_head(shoulder + Vector2(-8.0, -9.0 + 1.2 * progress) + _visual_jitter * 0.25, 7.2)
	body_line.points = PackedVector2Array([
		hip + Vector2(-1.0, 0.0) + _visual_jitter,
		shoulder + Vector2(6.0 * progress, -3.0) + _visual_jitter
	])

	var push_phase := clampf(progress / 0.5, 0.0, 1.0)
	var reach_phase := clampf((progress - 0.42) / 0.58, 0.0, 1.0)
	var left_hand := shoulder + Vector2(-20.0 + 6.0 * push_phase, 4.0 + 17.0 * push_phase)
	var right_hand := shoulder + Vector2(7.0 + 27.0 * reach_phase, 7.0 - 25.0 * reach_phase)
	arms_line.points = PackedVector2Array([
		left_hand + _visual_jitter,
		shoulder + Vector2(2.0, 2.0) + _visual_jitter,
		right_hand + _visual_jitter
	])
	back_arm_line.points = PackedVector2Array([
		shoulder + Vector2(2.0, 2.0) + _visual_jitter * 0.3,
		shoulder + Vector2(12.0, 10.0 + 6.0 * push_phase) + _visual_jitter * 0.2
	])

	var tuck_phase := sin(progress * PI)
	var extend_phase := clampf((progress - 0.62) / 0.38, 0.0, 1.0)
	left_leg_line.points = PackedVector2Array([
		hip + Vector2(-1.0, 0.0) + _visual_jitter,
		hip + Vector2(-9.0 + 8.0 * extend_phase, 15.0 - 6.0 * tuck_phase) + _visual_jitter
	])
	right_leg_line.points = PackedVector2Array([
		hip + Vector2(2.0, 1.0) + _visual_jitter,
		hip + Vector2(12.0 + 18.0 * extend_phase, 13.0 - 9.0 * tuck_phase) + _visual_jitter
	])
	back_leg_line.points = PackedVector2Array([
		hip + Vector2(0.0, 1.2) + _visual_jitter * 0.25,
		hip + Vector2(8.0 + 14.0 * extend_phase, 16.0 - 5.0 * tuck_phase) + _visual_jitter * 0.15
	])
	_apply_limb_length_adjustment()
	_set_weapon_pose(right_hand, Vector2(11.0 + 8.0 * reach_phase, -18.0))
	_update_trails(0.14)
	_update_eye(shoulder + Vector2(-8.0, -9.0), 0.6)
	visual.rotation = deg_to_rad(lean)


func _draw_roll_pose() -> void:
	back_arm_line.default_color = STICKMAN_SHADOW_COLOR
	back_leg_line.default_color = STICKMAN_SHADOW_COLOR
	var progress := _get_animation_progress(_roll_anim_time_left, _roll_anim_total_duration)
	var roll_spin := sin(progress * PI)
	var recover := smoothstep(0.48, 1.0, progress)
	var center := Vector2(2.0 + 8.0 * progress, 10.0 - 2.5 * recover)
	_draw_head(center + Vector2(3.0, -8.0 + 2.0 * recover) + _visual_jitter * 0.2, lerpf(5.4, 6.8, recover))
	body_line.points = PackedVector2Array([
		center + Vector2(-8.0 + 2.0 * recover, -1.0 + 2.0 * roll_spin) + _visual_jitter,
		center + Vector2(8.0 + 8.0 * recover, 2.0 - 3.5 * roll_spin) + _visual_jitter
	])
	arms_line.points = PackedVector2Array([
		center + Vector2(-7.0, 7.0 - 2.0 * roll_spin) + _visual_jitter,
		center + Vector2(-1.0 + 3.0 * recover, 2.0 - 2.0 * roll_spin) + _visual_jitter,
		center + Vector2(8.0 + 12.0 * recover, 7.0 - 5.0 * recover) + _visual_jitter
	])
	back_arm_line.points = PackedVector2Array([
		center + Vector2(-1.0, 3.0) + _visual_jitter * 0.2,
		center + Vector2(7.0 + 6.0 * recover, 9.0 - 2.5 * roll_spin) + _visual_jitter * 0.15
	])
	left_leg_line.points = PackedVector2Array([
		center + Vector2(-4.0 + 1.0 * recover, 1.0) + _visual_jitter,
		center + Vector2(5.0 + 13.0 * recover, 10.0 - 3.0 * roll_spin) + _visual_jitter
	])
	right_leg_line.points = PackedVector2Array([
		center + Vector2(-5.0 + 2.0 * recover, 2.0) + _visual_jitter,
		center + Vector2(4.0 + 11.0 * recover, 13.0 - 4.0 * roll_spin) + _visual_jitter
	])
	back_leg_line.points = PackedVector2Array([
		center + Vector2(-1.0, 2.0) + _visual_jitter * 0.2,
		center + Vector2(7.0 + 9.0 * recover, 12.0 - 2.4 * roll_spin) + _visual_jitter * 0.15
	])
	_apply_limb_length_adjustment()
	_apply_ground_contact_to_legs()
	_set_weapon_pose(center + Vector2(8.0 + 12.0 * recover, 7.0 - 5.0 * recover), Vector2(12.0, -10.0))
	_update_trails(0.1)
	_update_eye(center + Vector2(3.0, -8.0), 0.35)
	visual.rotation = deg_to_rad(lerpf(64.0, -18.0, recover) * sin(progress * PI * 0.9))


func _draw_grapple_pose() -> void:
	back_arm_line.default_color = STICKMAN_SHADOW_COLOR
	back_leg_line.default_color = STICKMAN_SHADOW_COLOR
	var progress := _get_animation_progress(_grapple_anim_time_left, _grapple_anim_total_duration)
	var swing := sin(progress * PI * 1.35)
	var delayed_swing := sin(maxf(progress - 0.18, 0.0) * PI * 1.35)
	var shoulder := Vector2(-11.0 + 4.0 * swing, -14.0 + 3.0 * swing)
	var hip := Vector2(-6.0 + 11.0 * swing, 11.0 + 1.8 * delayed_swing)
	_draw_head(shoulder + Vector2(-8.0, -9.0) + _visual_jitter * 0.3, 7.5)
	body_line.points = PackedVector2Array([
		hip + Vector2(-2.0, 0.0) + _visual_jitter,
		shoulder + Vector2(2.0 * swing, -2.0) + _visual_jitter
	])
	arms_line.points = PackedVector2Array([
		shoulder + Vector2(-4.0, -31.0) + _visual_jitter, # grapple arm up
		shoulder + Vector2(-1.0, -1.0) + _visual_jitter,
		shoulder + Vector2(20.0 + 12.0 * swing, -6.0 + 9.0 * delayed_swing) + _visual_jitter
	])
	back_arm_line.points = PackedVector2Array([
		shoulder + Vector2(-1.0, -1.0) + _visual_jitter * 0.25,
		shoulder + Vector2(11.0, 9.0 + 5.0 * delayed_swing) + _visual_jitter * 0.2
	])
	left_leg_line.points = PackedVector2Array([
		hip + Vector2(-1.0, 0.0) + _visual_jitter,
		hip + Vector2(-16.0 + 9.0 * delayed_swing, 21.0 - 5.0 * delayed_swing) + _visual_jitter
	])
	right_leg_line.points = PackedVector2Array([
		hip + Vector2(2.0, 0.0) + _visual_jitter,
		hip + Vector2(17.0 + 11.0 * delayed_swing, 18.0 - 4.5 * delayed_swing) + _visual_jitter
	])
	back_leg_line.points = PackedVector2Array([
		hip + Vector2(0.0, 1.0) + _visual_jitter * 0.3,
		hip + Vector2(10.0 + 9.0 * delayed_swing, 20.0 - 2.5 * delayed_swing) + _visual_jitter * 0.2
	])
	_apply_limb_length_adjustment()
	_set_weapon_pose(shoulder + Vector2(20.0 + 12.0 * swing, -6.0 + 9.0 * delayed_swing), Vector2(11.0, -16.0))
	_update_trails(0.12)
	_update_eye(shoulder + Vector2(-8.0, -9.0), 0.55)
	visual.rotation = deg_to_rad(-30.0 + 22.0 * swing)


func _draw_head(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	var segments := 18
	for i in range(segments + 1):
		var angle := TAU * (float(i) / float(segments))
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	head_line.points = points
	head_fill.polygon = points


func _apply_limb_length_adjustment(apply_arm_curve: bool = true, apply_leg_curve: bool = true) -> void:
	body_line.points = _stretch_line_points(body_line.points, torso_length_scale)

	if is_equal_approx(limb_length_scale, 1.0):
		_apply_joint_curve_refinement(apply_arm_curve, apply_leg_curve)
		return

	arms_line.points = _stretch_line_points(arms_line.points, limb_length_scale)
	back_arm_line.points = _stretch_line_points(back_arm_line.points, limb_length_scale)
	left_leg_line.points = _stretch_line_points(left_leg_line.points, limb_length_scale)
	right_leg_line.points = _stretch_line_points(right_leg_line.points, limb_length_scale)
	back_leg_line.points = _stretch_line_points(back_leg_line.points, limb_length_scale)
	_apply_joint_curve_refinement(apply_arm_curve, apply_leg_curve)


func _apply_ground_contact_to_legs() -> void:
	if not is_on_floor():
		return
	var ground_y := _get_ground_contact_local_y()
	left_leg_line.points = _clamp_limb_tip_to_ground(left_leg_line.points, ground_y)
	right_leg_line.points = _clamp_limb_tip_to_ground(right_leg_line.points, ground_y)
	back_leg_line.points = _clamp_limb_tip_to_ground(back_leg_line.points, ground_y + 0.8)


func _get_ground_contact_local_y() -> float:
	var visual_scale_y := visual.global_scale.y
	if is_zero_approx(visual_scale_y):
		visual_scale_y = 1.0
	return (_get_player_feet_y() - visual.global_position.y) / visual_scale_y


func _clamp_limb_tip_to_ground(points: PackedVector2Array, ground_y: float) -> PackedVector2Array:
	if points.size() < 2:
		return points
	var output := PackedVector2Array(points)
	var tip_index := output.size() - 1
	var tip := output[tip_index]
	if tip.y <= ground_y:
		return output
	var penetration := tip.y - ground_y
	output[tip_index].y = ground_y
	if output.size() >= 3:
		output[tip_index - 1].y = maxf(output[tip_index - 1].y - penetration * 0.72, output[0].y + 2.0)
	return output


func _stretch_line_points(points: PackedVector2Array, scale_factor: float) -> PackedVector2Array:
	if points.size() <= 1:
		return points
	var output := PackedVector2Array()
	var anchor := points[0]
	output.append(anchor)
	for i in range(1, points.size()):
		output.append(anchor + (points[i] - anchor) * scale_factor)
	return output


func _apply_climb_arm_reach() -> void:
	var scale := maxf(1.0, climb_arm_reach_scale)
	if is_equal_approx(scale, 1.0):
		return
	arms_line.points = _stretch_line_points(arms_line.points, scale)
	back_arm_line.points = _stretch_line_points(back_arm_line.points, scale)


func _apply_joint_curve_refinement(apply_arm_curve: bool = true, apply_leg_curve: bool = true) -> void:
	if apply_arm_curve:
		arms_line.points = _bend_limb_points(arms_line.points, arm_curve_strength)
		back_arm_line.points = _bend_limb_points(back_arm_line.points, arm_curve_strength * 0.75)
	if apply_leg_curve:
		left_leg_line.points = _bend_limb_points(left_leg_line.points, leg_curve_strength)
		right_leg_line.points = _bend_limb_points(right_leg_line.points, leg_curve_strength)
		back_leg_line.points = _bend_limb_points(back_leg_line.points, leg_curve_strength * 0.72)


func _bend_limb_points(points: PackedVector2Array, curve_strength: float) -> PackedVector2Array:
	if curve_strength <= 0.0 or points.size() <= 1:
		return points

	if points.size() == 2:
		var root := points[0]
		var tip := points[1]
		var axis := tip - root
		if axis.length() < 0.001:
			return points
		var normal := Vector2(-axis.y, axis.x).normalized()
		var bend := root.lerp(tip, 0.5) + normal * axis.length() * curve_strength
		return PackedVector2Array([root, bend, tip])

	var bent := PackedVector2Array(points)
	var root_to_tip := points[points.size() - 1] - points[0]
	if root_to_tip.length() < 0.001:
		return bent
	var normal := Vector2(-root_to_tip.y, root_to_tip.x).normalized()
	var length_factor := root_to_tip.length() * curve_strength
	for i in range(1, points.size() - 1):
		var t := float(i) / float(points.size() - 1)
		var straight_point := points[0].lerp(points[points.size() - 1], t)
		var side := signf((points[i] - straight_point).dot(normal))
		if is_zero_approx(side):
			side = 1.0
		var center_weight := 1.0 - absf(0.5 - t) * 2.0
		bent[i] = points[i] + normal * side * length_factor * center_weight
	return bent


func _update_eye(head_center: Vector2, intensity: float) -> void:

	var eye_offset := Vector2(2.4 + intensity * 0.8, -1.0)
	var p := head_center + eye_offset + _visual_jitter * 0.22
	var jump_cue_mix := clampf(_jump_cue_time_left / JUMP_CUE_DURATION, 0.0, 1.0)
	eye_dot.default_color = ACCENT_COLOR.lerp(JUMP_CUE_EYE_COLOR, jump_cue_mix)
	eye_dot.width = lerpf(3.8, 5.2, jump_cue_mix)
	eye_dot.points = PackedVector2Array([p, p + Vector2(6.4 + intensity * 0.8 + jump_cue_mix * 1.4, -0.6)])


func _set_weapon_pose(_hand_anchor: Vector2, _forward_offset: Vector2) -> void:
	weapon_line.points = PackedVector2Array()



func _update_trails(_trail_mix: float) -> void:
	arms_trail_line.points = PackedVector2Array()
	left_leg_trail_line.points = PackedVector2Array()
	right_leg_trail_line.points = PackedVector2Array()


func _mix_points(previous: PackedVector2Array, current: PackedVector2Array, mix_ratio: float) -> PackedVector2Array:
	if previous.size() != current.size():
		return current
	var output := PackedVector2Array()
	for i in range(current.size()):
		output.append(previous[i].lerp(current[i], clampf(mix_ratio, 0.01, 1.0)))
	return output


func _update_animation_action_timers(delta: float) -> void:
	if _parkour_action_cooldown_left > 0.0:
		_parkour_action_cooldown_left = maxf(0.0, _parkour_action_cooldown_left - delta)
	if _parkour_collision_ignore_time_left > 0.0:
		_parkour_collision_ignore_time_left = maxf(0.0, _parkour_collision_ignore_time_left - delta)
		if _parkour_collision_ignore_time_left <= 0.0 and _parkour_collision_override_active:
			_parkour_collision_override_active = false
			_refresh_collision_mask()
	if _jump_cue_time_left > 0.0:
		_jump_cue_time_left = maxf(0.0, _jump_cue_time_left - delta)
	if _vault_anim_time_left > 0.0:
		_vault_anim_time_left = maxf(0.0, _vault_anim_time_left - delta)
	if _roll_anim_time_left > 0.0:
		_roll_anim_time_left = maxf(0.0, _roll_anim_time_left - delta)
	if _grapple_anim_time_left > 0.0:
		_grapple_anim_time_left = maxf(0.0, _grapple_anim_time_left - delta)


func _get_animation_progress(time_left: float, total_duration: float) -> float:
	if total_duration <= 0.001:
		return 1.0
	return clampf(1.0 - (time_left / total_duration), 0.0, 1.0)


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
		_refresh_collision_mask()
		velocity.y = maxf(velocity.y, 120.0)
		front_ray.enabled = false
	else:
		_refresh_collision_mask()
		front_ray.enabled = true


func reset_after_revive(revive_position: Vector2 = Vector2.INF) -> void:
	_reset_slide()
	_is_climbing = false
	_vault_anim_time_left = 0.0
	_roll_anim_time_left = 0.0
	_grapple_anim_time_left = 0.0
	_parkour_collision_override_active = false
	_parkour_collision_ignore_time_left = 0.0
	_parkour_action_cooldown_left = 0.0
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
	_vault_anim_total_duration = maxf(duration, 0.01)
	_vault_anim_time_left = _vault_anim_total_duration


func trigger_roll_animation(duration: float = roll_animation_duration) -> void:
	_roll_anim_total_duration = maxf(duration, 0.01)
	_roll_anim_time_left = _roll_anim_total_duration


func trigger_grapple_animation(duration: float = grapple_animation_duration) -> void:
	_grapple_anim_total_duration = maxf(duration, 0.01)
	_grapple_anim_time_left = _grapple_anim_total_duration


func set_world_speed_reference(speed: float) -> void:
	_movement_visual_speed = maxf(0.0, speed)
