extends Node2D

const OBSTACLE_COLOR := Color(0.05, 0.05, 0.06)
const BEAM_COLOR := Color(0.09, 0.09, 0.11)

@export var world_speed: float = 300.0
@export var obstacle_spawn_distance := 420.0
@export var obstacle_min_height := 420.0
@export var obstacle_max_height := 650.0

@onready var camera: Camera2D = get_node("../Camera2D")
@onready var parallax_background: ParallaxBackground = get_node("../ParallaxBackground")
@onready var rain_particles: GPUParticles2D = get_node("../Weather/RainParticles")
@onready var fog_particles: GPUParticles2D = get_node("../Weather/FogParticles")
@onready var rain_splashes: GPUParticles2D = get_node("../Weather/RainSplashes")
@onready var construction_objects: Node2D = $ConstructionObjects

var _next_obstacle_spawn_x: float = 800.0


func _ready() -> void:
	randomize()


func update_city(delta: float, current_world_speed: float) -> void:
	world_speed = current_world_speed
	parallax_background.scroll_offset.x += world_speed * delta
	_update_weather_position()
	_spawn_obstacles_if_needed()
	_scroll_dynamic_nodes(delta)
	_cleanup_offscreen_nodes()


func _update_weather_position() -> void:
	rain_particles.global_position = Vector2(camera.global_position.x + 480, 80)
	fog_particles.global_position = Vector2(camera.global_position.x + 520, 460)
	rain_splashes.global_position = Vector2(camera.global_position.x + 540, 646)


func _spawn_obstacles_if_needed() -> void:
	while _next_obstacle_spawn_x < camera.global_position.x + 1600:
		var type: int = randi() % 4
		match type:
			0:
				_spawn_construction_ladder()
			1:
				_spawn_steel_beam()
			2:
				_spawn_crane()
			_:
				_spawn_platform()
		_next_obstacle_spawn_x += obstacle_spawn_distance + randf_range(40.0, 140.0)


func _spawn_construction_ladder() -> void:
	var ladder_height: float = randf_range(100.0, 180.0)
	var ladder_width: float = 26.0
	var base_y: float = randf_range(obstacle_min_height, obstacle_max_height)
	var body := _create_obstacle_body(Vector2(_next_obstacle_spawn_x, base_y - ladder_height * 0.5), Vector2(ladder_width, ladder_height))
	body.name = "ConstructionLadder"

	var left_rail := Polygon2D.new()
	left_rail.color = OBSTACLE_COLOR
	left_rail.polygon = PackedVector2Array([
		Vector2(-ladder_width * 0.5, -ladder_height * 0.5),
		Vector2(-ladder_width * 0.25, -ladder_height * 0.5),
		Vector2(-ladder_width * 0.25, ladder_height * 0.5),
		Vector2(-ladder_width * 0.5, ladder_height * 0.5)
	])
	body.add_child(left_rail)

	var right_rail := Polygon2D.new()
	right_rail.color = OBSTACLE_COLOR
	right_rail.polygon = PackedVector2Array([
		Vector2(ladder_width * 0.25, -ladder_height * 0.5),
		Vector2(ladder_width * 0.5, -ladder_height * 0.5),
		Vector2(ladder_width * 0.5, ladder_height * 0.5),
		Vector2(ladder_width * 0.25, ladder_height * 0.5)
	])
	body.add_child(right_rail)

	var step_count: int = int(clamp(floor(ladder_height / 24.0), 4, 8))
	for i in step_count:
		var step := Polygon2D.new()
		step.color = OBSTACLE_COLOR
		var t: float = float(i + 1) / float(step_count + 1)
		var step_y: float = lerp(-ladder_height * 0.5, ladder_height * 0.5, t)
		step.polygon = PackedVector2Array([
			Vector2(-ladder_width * 0.3, step_y - 1.5),
			Vector2(ladder_width * 0.3, step_y - 1.5),
			Vector2(ladder_width * 0.3, step_y + 1.5),
			Vector2(-ladder_width * 0.3, step_y + 1.5)
		])
		body.add_child(step)


func _spawn_steel_beam() -> void:
	var beam_length: float = randf_range(120.0, 260.0)
	var beam_thickness: float = randf_range(14.0, 20.0)
	var beam_y: float = randf_range(obstacle_min_height, obstacle_max_height)
	var body := _create_obstacle_body(Vector2(_next_obstacle_spawn_x, beam_y), Vector2(beam_length, beam_thickness))
	body.name = "SteelBeam"
	var visual := body.get_node("Visual") as Polygon2D
	visual.color = BEAM_COLOR


func _spawn_crane() -> void:
	var tower_height: float = randf_range(160.0, 300.0)
	var tower_width: float = randf_range(24.0, 36.0)
	var base_y: float = randf_range(obstacle_min_height + 20.0, obstacle_max_height)

	var tower := _create_obstacle_body(Vector2(_next_obstacle_spawn_x, base_y - tower_height * 0.5), Vector2(tower_width, tower_height))
	tower.name = "CraneTower"

	var arm_length: float = randf_range(160.0, 280.0)
	var arm_thickness: float = randf_range(18.0, 26.0)
	var arm_y: float = base_y - tower_height + 20.0
	var arm := _create_obstacle_body(Vector2(_next_obstacle_spawn_x + arm_length * 0.4, arm_y), Vector2(arm_length, arm_thickness))
	arm.name = "CraneArm"


func _spawn_platform() -> void:
	var platform_width: float = randf_range(160.0, 320.0)
	var platform_height: float = randf_range(24.0, 48.0)
	var platform_y: float = randf_range(obstacle_min_height, obstacle_max_height)
	var body := _create_obstacle_body(Vector2(_next_obstacle_spawn_x, platform_y), Vector2(platform_width, platform_height))
	body.name = "ConstructionPlatform"


func _create_obstacle_body(spawn_position: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = spawn_position
	construction_objects.add_child(body)

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.color = OBSTACLE_COLOR
	visual.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, size.y * 0.5),
		Vector2(-size.x * 0.5, size.y * 0.5)
	])
	body.add_child(visual)

	return body


func _scroll_dynamic_nodes(delta: float) -> void:
	var scroll_amount: float = world_speed * delta
	_scroll_container(construction_objects, scroll_amount)
	_next_obstacle_spawn_x -= scroll_amount


func _scroll_container(container: Node2D, distance: float) -> void:
	for child in container.get_children():
		if child is Node2D:
			(child as Node2D).position.x -= distance


func _cleanup_offscreen_nodes() -> void:
	_cleanup_container_nodes(construction_objects)


func _cleanup_container_nodes(container: Node2D) -> void:
	var cleanup_limit: float = camera.global_position.x - 1000.0
	for child in container.get_children():
		if child is Node2D and (child as Node2D).global_position.x < cleanup_limit:
			child.queue_free()
