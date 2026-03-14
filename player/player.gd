extends CharacterBody2D
class_name RunnerPlayer

signal crashed
signal jumped
signal coin_collected(value: int)
signal obstacle_hit

@export var forward_speed: float = 260.0
@export var jump_velocity: float = -520.0
@export var gravity: float = 1400.0
@export var lane_spacing: float = 140.0
@export var lane_change_speed: float = 16.0

var _target_lane: int = 0
var _swipe_start: Vector2 = Vector2.ZERO
var _swipe_tracking: bool = false

@onready var hitbox: Area2D = $Hitbox

func _ready() -> void:
	hitbox.area_entered.connect(_on_hitbox_area_entered)

func _physics_process(delta: float) -> void:
	velocity.x = forward_speed
	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = maxf(0.0, velocity.y)

	_handle_input()
	_move_between_lanes(delta)
	move_and_slide()

	if position.y > 900.0:
		emit_signal("crashed")

func _handle_input() -> void:
	if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up"):
		_jump()

	if Input.is_action_just_pressed("ui_left"):
		_shift_lane(-1)
	elif Input.is_action_just_pressed("ui_right"):
		_shift_lane(1)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event
		if touch_event.pressed:
			_swipe_start = touch_event.position
			_swipe_tracking = true
		else:
			_swipe_tracking = false
	elif event is InputEventScreenDrag and _swipe_tracking:
		var drag_event: InputEventScreenDrag = event
		var swipe_delta: Vector2 = drag_event.position - _swipe_start
		if absf(swipe_delta.y) > 60.0 and swipe_delta.y < 0.0:
			_jump()
			_swipe_tracking = false
			return
		if absf(swipe_delta.x) > 60.0:
			_shift_lane(-1 if swipe_delta.x < 0.0 else 1)
			_swipe_tracking = false

func _jump() -> void:
	if is_on_floor():
		velocity.y = jump_velocity
		jumped.emit()

func _shift_lane(direction: int) -> void:
	_target_lane = clampi(_target_lane + direction, -1, 1)

func _move_between_lanes(delta: float) -> void:
	var target_y: float = 520.0 + (_target_lane * lane_spacing)
	position.y = lerpf(position.y, target_y, lane_change_speed * delta)

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.has_method("collect"):
		area.collect(self)

func collide_with_obstacle() -> void:
	obstacle_hit.emit()
	emit_signal("crashed")


func apply_skin_color(color: Color) -> void:
	var body_visual: CanvasItem = get_node_or_null("BodyVisual") as CanvasItem
	if body_visual != null:
		body_visual.modulate = color
