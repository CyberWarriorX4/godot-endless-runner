extends Node2D

@export var world_speed: float = 300.0
@export var skyline_spawn_step: float = 500.0
@export var building_min_width: float = 120.0
@export var building_max_width: float = 300.0
@export var building_min_height: float = 200.0
@export var building_max_height: float = 700.0
@export var obstacle_spawn_min_time: float = 6.0
@export var obstacle_spawn_max_time: float = 10.0

const SKYLINE_FAR_Y := 620.0
const SKYLINE_NEAR_Y := 650.0
const OFFSCREEN_CLEANUP_DISTANCE := 900.0

const WINDOW_COLORS := [
	Color(0.98, 0.86, 0.33, 0.7),
	Color(0.46, 0.71, 1.0, 0.66),
	Color(0.37, 0.96, 0.94, 0.7),
	Color(0.72, 0.47, 0.98, 0.66)
]

const NEON_COLORS := [
	Color(0.2, 0.98, 1.0, 0.85),
	Color(0.95, 0.2, 0.72, 0.85),
	Color(1.0, 0.42, 0.84, 0.85),
	Color(0.28, 0.58, 1.0, 0.88)
]

@onready var camera: Camera2D = get_node("../Camera2D")
@onready var parallax_background: ParallaxBackground = get_node("../ParallaxBackground")
@onready var far_buildings: Node2D = $Buildings/FarBuildings
@onready var near_buildings: Node2D = $Buildings/NearBuildings
@onready var neon_signs: Node2D = $NeonSigns
@onready var construction_ladders: Node2D = get_node("../Obstacles/ConstructionLadders")
@onready var steel_beams: Node2D = get_node("../Obstacles/SteelBeams")
@onready var crane_structures: Node2D = get_node("../Obstacles/CraneStructures")
@onready var rain_particles: GPUParticles2D = get_node("../Weather/RainParticles")
@onready var fog_particles: GPUParticles2D = get_node("../Weather/FogParticles")
@onready var rain_splashes: GPUParticles2D = get_node("../Weather/RainSplashes")

var _next_far_spawn_x: float = -300.0
var _next_near_spawn_x: float = -100.0
var _obstacle_spawn_timer: float = 0.0
var _building_counter: int = 0


func _ready() -> void:
	randomize()
	_seed_initial_city()
	_reset_obstacle_timer()


func update_city(delta: float, current_world_speed: float) -> void:
	world_speed = current_world_speed
	parallax_background.scroll_offset.x += world_speed * delta
	_scroll_dynamic_nodes(delta)
	_spawn_buildings_if_needed()
	_spawn_obstacles_if_needed(delta)
	_update_weather_position()
	_cleanup_offscreen_nodes()


func _scroll_dynamic_nodes(delta: float) -> void:
	_scroll_container(far_buildings, world_speed * 0.28 * delta)
	_scroll_container(near_buildings, world_speed * 0.56 * delta)
	_scroll_container(neon_signs, world_speed * 0.56 * delta)
	_scroll_container(construction_ladders, world_speed * delta)
	_scroll_container(steel_beams, world_speed * delta)
	_scroll_container(crane_structures, world_speed * delta)


func _scroll_container(container: Node, distance: float) -> void:
	for child in container.get_children():
		if child is Node2D:
			(child as Node2D).position.x -= distance


func _seed_initial_city() -> void:
	for i in 7:
		_spawn_building(far_buildings, SKYLINE_FAR_Y, true, _next_far_spawn_x)
		_next_far_spawn_x += skyline_spawn_step
	for i in 8:
		_spawn_building(near_buildings, SKYLINE_NEAR_Y, false, _next_near_spawn_x)
		_next_near_spawn_x += skyline_spawn_step


func _spawn_buildings_if_needed() -> void:
	var target_x := camera.global_position.x + 1700.0
	while _next_far_spawn_x < target_x:
		_spawn_building(far_buildings, SKYLINE_FAR_Y, true, _next_far_spawn_x)
		_next_far_spawn_x += skyline_spawn_step
	while _next_near_spawn_x < target_x:
		_spawn_building(near_buildings, SKYLINE_NEAR_Y, false, _next_near_spawn_x)
		_next_near_spawn_x += skyline_spawn_step


func _spawn_building(layer: Node2D, base_y: float, is_far: bool, spawn_x: float) -> void:
	var building := Node2D.new()
	building.position = Vector2(spawn_x + randf_range(-40.0, 40.0), base_y)
	layer.add_child(building)

	var width := randf_range(building_min_width, building_max_width)
	var height := randf_range(building_min_height, building_max_height)
	if is_far:
		height *= 0.72
		width *= 0.84

	var silhouette := Polygon2D.new()
	silhouette.color = Color(0.02, 0.02, 0.03, 1.0)
	silhouette.polygon = PackedVector2Array([
		Vector2(-width * 0.5, -height),
		Vector2(width * 0.5, -height),
		Vector2(width * 0.5, 0),
		Vector2(-width * 0.5, 0)
	])
	building.add_child(silhouette)

	_add_windows(building, width, height, is_far)
	_maybe_add_neon(building, width, height)
	_building_counter += 1


func _add_windows(building: Node2D, width: float, height: float, is_far: bool) -> void:
	var window_density := randf_range(0.12, 0.78)
	if is_far:
		window_density *= 0.7

	var spacing_x := 18.0
	var spacing_y := 18.0
	var cols := int(floor((width - 24.0) / spacing_x))
	var rows := int(floor((height - 28.0) / spacing_y))
	for row in rows:
		for col in cols:
			if randf() > window_density:
				continue
			var window := ColorRect.new()
			window.color = WINDOW_COLORS[randi() % WINDOW_COLORS.size()]
			window.size = Vector2(6, 8)
			if randf() > 0.65:
				window.size = Vector2(8, 10)
			window.position = Vector2(
				-width * 0.5 + 12.0 + col * spacing_x,
				-height + 14.0 + row * spacing_y
			)
			building.add_child(window)


func _maybe_add_neon(building: Node2D, width: float, height: float) -> void:
	if _building_counter % (3 + randi() % 3) != 0:
		return

	var neon := ColorRect.new()
	neon.color = NEON_COLORS[randi() % NEON_COLORS.size()]
	var orientation := randi() % 3
	match orientation:
		0:
			neon.size = Vector2(width * randf_range(0.35, 0.74), 6.0)
			neon.position = Vector2(-neon.size.x * 0.5, -height * randf_range(0.25, 0.8))
		1:
			neon.size = Vector2(6.0, height * randf_range(0.12, 0.3))
			neon.position = Vector2(width * randf_range(-0.35, 0.35), -height * randf_range(0.2, 0.75))
		_:
			neon.size = Vector2(randf_range(30.0, 72.0), randf_range(10.0, 18.0))
			neon.position = Vector2(-neon.size.x * 0.5, -height * randf_range(0.32, 0.68))

	var neon_material := CanvasItemMaterial.new()
	neon_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	neon.material = neon_material
	neon_signs.add_child(neon)
	neon.global_position = building.global_position + neon.position


func _spawn_obstacles_if_needed(delta: float) -> void:
	_obstacle_spawn_timer -= delta
	if _obstacle_spawn_timer > 0.0:
		return

	var obstacle_type := randi() % 3
	var spawn_x := camera.global_position.x + randf_range(950.0, 1350.0)
	match obstacle_type:
		0:
			_spawn_construction_ladder(spawn_x)
		1:
			_spawn_steel_beam(spawn_x)
		_:
			_spawn_crane(spawn_x)
	_reset_obstacle_timer()


func _spawn_construction_ladder(spawn_x: float) -> void:
	var root := Node2D.new()
	root.position = Vector2(spawn_x, 650)
	construction_ladders.add_child(root)

	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(180, 30)
	shape.shape = rect
	shape.rotation = deg_to_rad(-20)
	body.add_child(shape)
	root.add_child(body)

	var visual := Polygon2D.new()
	visual.color = Color(0.06, 0.06, 0.08, 1.0)
	visual.polygon = PackedVector2Array([
		Vector2(-90, -18),
		Vector2(90, -42),
		Vector2(90, -12),
		Vector2(-90, 12)
	])
	root.add_child(visual)

	_add_obstacle_hit_area(root, Vector2(180, 34), Vector2.ZERO)


func _spawn_steel_beam(spawn_x: float) -> void:
	var root := Node2D.new()
	root.position = Vector2(spawn_x, 620)
	steel_beams.add_child(root)

	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(120, 50)
	shape.shape = rect
	shape.position = Vector2(0, -26)
	body.add_child(shape)
	root.add_child(body)

	var visual := ColorRect.new()
	visual.color = Color(0.09, 0.09, 0.12, 1.0)
	visual.size = Vector2(120, 50)
	visual.position = Vector2(-60, -52)
	root.add_child(visual)

	var stripe := ColorRect.new()
	stripe.color = Color(0.2, 0.2, 0.24, 0.8)
	stripe.size = Vector2(120, 8)
	stripe.position = Vector2(-60, -34)
	root.add_child(stripe)

	_add_obstacle_hit_area(root, Vector2(120, 50), Vector2(0, -26))


func _spawn_crane(spawn_x: float) -> void:
	var root := Node2D.new()
	root.position = Vector2(spawn_x, 650)
	crane_structures.add_child(root)

	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150, 160)
	shape.shape = rect
	shape.position = Vector2(0, -80)
	body.add_child(shape)
	root.add_child(body)

	var tower := Polygon2D.new()
	tower.color = Color(0.05, 0.05, 0.07, 1.0)
	tower.polygon = PackedVector2Array([
		Vector2(-16, -165),
		Vector2(16, -165),
		Vector2(22, 0),
		Vector2(-22, 0)
	])
	root.add_child(tower)

	var arm := Polygon2D.new()
	arm.color = Color(0.08, 0.08, 0.1, 1.0)
	arm.polygon = PackedVector2Array([
		Vector2(0, -160),
		Vector2(150, -175),
		Vector2(152, -160),
		Vector2(0, -146)
	])
	root.add_child(arm)

	_add_obstacle_hit_area(root, Vector2(150, 160), Vector2(0, -80))


func _add_obstacle_hit_area(root: Node2D, area_size: Vector2, area_position: Vector2) -> void:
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


func _update_weather_position() -> void:
	rain_particles.global_position = Vector2(camera.global_position.x + 480, 80)
	fog_particles.global_position = Vector2(camera.global_position.x + 520, 460)
	rain_splashes.global_position = Vector2(camera.global_position.x + 540, 646)


func _cleanup_offscreen_nodes() -> void:
	_cleanup_container(far_buildings)
	_cleanup_container(near_buildings)
	_cleanup_container(neon_signs)
	_cleanup_container(construction_ladders)
	_cleanup_container(steel_beams)
	_cleanup_container(crane_structures)


func _cleanup_container(container: Node) -> void:
	for child in container.get_children():
		if child is Node2D and (child as Node2D).global_position.x < camera.global_position.x - OFFSCREEN_CLEANUP_DISTANCE:
			child.queue_free()


func _reset_obstacle_timer() -> void:
	_obstacle_spawn_timer = randf_range(obstacle_spawn_min_time, obstacle_spawn_max_time)
