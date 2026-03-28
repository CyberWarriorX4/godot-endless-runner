extends Node2D
class_name ProceduralCity

enum ZoneType { ROOFTOP, INDUSTRIAL, CYBERPUNK }

const OBSTACLE_COLOR := Color(0.05, 0.05, 0.06)
const OBSTACLE_ACCENT_COLOR := Color(0.32, 0.9, 1.0, 0.9)
const OBSTACLE_WARNING_COLOR := Color(0.95, 0.58, 0.22, 0.9)
const POWERUP_SIZE := Vector2(28.0, 28.0)
const RUN_COIN_SIZE := Vector2(20.0, 20.0)
const RUN_COIN_BASE_VALUE := 1
const OBSTACLE_LAYER := 1 << 1

@export var world_speed: float = 300.0
@export var obstacle_spawn_distance := 420.0
@export var obstacle_min_height := 420.0
@export var obstacle_max_height := 650.0
@export var ground_surface_y := 590.0
@export var obstacle_ground_clearance := 6.0
@export var elevated_obstacle_min_clearance := 20.0
@export var sky_textures: Array[Texture2D] = []
@export var far_textures: Array[Texture2D] = []
@export var mid_textures: Array[Texture2D] = []
@export var near_textures: Array[Texture2D] = []

@onready var camera: Camera2D = get_node("../Camera2D")
@onready var parallax_background: ParallaxBackground = get_node("../ParallaxBackground")
@onready var rain_particles: GPUParticles2D = get_node("../Weather/RainParticles")
@onready var fog_particles: GPUParticles2D = get_node("../Weather/FogParticles")
@onready var rain_splashes: GPUParticles2D = get_node("../Weather/RainSplashes")
@onready var construction_objects: Node2D = $ConstructionObjects

var zone_obstacles := {
	ZoneType.ROOFTOP: [
		&"_spawn_vault_hurdle", &"_spawn_climb_wall", &"_spawn_zipline_rig"
	],
	ZoneType.INDUSTRIAL: [
		&"_spawn_vault_hurdle", &"_spawn_zipline_rig", &"_spawn_climb_wall", &"_spawn_grapple_gate"
	],
	ZoneType.CYBERPUNK: [
		&"_spawn_grapple_gate", &"_spawn_vault_hurdle", &"_spawn_zipline_rig", &"_spawn_climb_wall"
	]
}

var _next_obstacle_spawn_x: float = 800.0
var _next_powerup_spawn_x: float = 1200.0
var _next_run_coin_spawn_x: float = 920.0
var _current_zone := -1
var _zone_length := 3000.0
var _current_zone_obstacles: Array[StringName] = []


func _ready() -> void:
	randomize()
	_current_zone = int(camera.global_position.x / _zone_length)
	_change_background(_current_zone)
	_set_current_zone_obstacles(_current_zone)
	_ensure_powerup_container()
	_ensure_run_coin_container()


func update_city(delta: float, current_world_speed: float) -> void:
	world_speed = current_world_speed
	parallax_background.scroll_base_offset.x += world_speed * delta

	var zone_index = int(camera.global_position.x / _zone_length)
	if zone_index != _current_zone:
		_current_zone = zone_index
		_change_background(zone_index)
		_set_current_zone_obstacles(zone_index)

	_update_weather_position()
	_spawn_obstacles_if_needed()
	_spawn_powerups_if_needed()
	_spawn_run_coins_if_needed()
	_scroll_dynamic_nodes(delta)
	_cleanup_offscreen_nodes()


func _change_background(index: int) -> void:
	var target_size := sky_textures.size()
	if target_size == 0 or far_textures.is_empty() or mid_textures.is_empty() or near_textures.is_empty():
		return

	if far_textures.size() != target_size or mid_textures.size() != target_size or near_textures.size() != target_size:
		push_warning("Background texture arrays must have matching sizes.")
		return

	var i := posmod(index, target_size)

	var sky := parallax_background.get_node("SkyLayer/Sprite2D") as Sprite2D
	var far := parallax_background.get_node("FarLayer/Sprite2D") as Sprite2D
	var mid := parallax_background.get_node("MidLayer/Sprite2D") as Sprite2D
	var near := parallax_background.get_node("NearLayer/Sprite2D") as Sprite2D

	sky.texture = sky_textures[i]
	far.texture = far_textures[i]
	mid.texture = mid_textures[i]
	near.texture = near_textures[i]


func _update_weather_position() -> void:
	rain_particles.global_position = Vector2(camera.global_position.x + 480, 80)
	fog_particles.global_position = Vector2(camera.global_position.x + 520, 460)
	rain_splashes.global_position = Vector2(camera.global_position.x + 540, 646)


func _set_current_zone_obstacles(zone_index: int) -> void:
	var zone_type: int = ZoneType.ROOFTOP
	match posmod(zone_index, 3):
		1:
			zone_type = ZoneType.INDUSTRIAL
		2:
			zone_type = ZoneType.CYBERPUNK
	_assign_zone_obstacles(zone_obstacles.get(zone_type, zone_obstacles[ZoneType.ROOFTOP]))


func _spawn_obstacles_if_needed() -> void:
	if _current_zone_obstacles.is_empty():
		_assign_zone_obstacles(zone_obstacles[ZoneType.ROOFTOP])

	while _next_obstacle_spawn_x < camera.global_position.x + 1600:
		var index := randi() % _current_zone_obstacles.size()
		var spawn_method: StringName = _current_zone_obstacles[index]
		if has_method(spawn_method):
			call(spawn_method)
		_next_obstacle_spawn_x += obstacle_spawn_distance + randf_range(40.0, 140.0)


func _assign_zone_obstacles(obstacles: Array) -> void:
	_current_zone_obstacles = []
	for obstacle in obstacles:
		_current_zone_obstacles.append(StringName(obstacle))


func _ensure_powerup_container() -> void:
	if has_node("PowerUpObjects"):
		return
	var container := Node2D.new()
	container.name = "PowerUpObjects"
	add_child(container)


func _ensure_run_coin_container() -> void:
	if has_node("RunCoinObjects"):
		return
	var container := Node2D.new()
	container.name = "RunCoinObjects"
	add_child(container)


func _spawn_powerups_if_needed() -> void:
	if not has_node("PowerUpObjects"):
		return

	while _next_powerup_spawn_x < camera.global_position.x + 1900:
		_spawn_random_powerup(_next_powerup_spawn_x)
		_next_powerup_spawn_x += randf_range(520.0, 860.0)


func _spawn_random_powerup(spawn_x: float) -> void:
	var candidates := ShopSystem.get_spawnable_instant_items()
	if candidates.is_empty():
		return

	if randf() > 0.62:
		return

	var item_id: String = candidates[randi() % candidates.size()]
	var base_y := randf_range(obstacle_min_height - 140.0, obstacle_max_height - 120.0)
	var powerup_area := _create_powerup_area(item_id, Vector2(spawn_x, base_y))
	var container := get_node("PowerUpObjects") as Node2D
	container.add_child(powerup_area)


func _spawn_run_coins_if_needed() -> void:
	if not has_node("RunCoinObjects"):
		return

	while _next_run_coin_spawn_x < camera.global_position.x + 1900:
		_spawn_run_coin_cluster(_next_run_coin_spawn_x)
		_next_run_coin_spawn_x += randf_range(260.0, 440.0)


func _spawn_run_coin_cluster(cluster_start_x: float) -> void:
	var count := randi_range(4, 8)
	var start_y := randf_range(obstacle_min_height - 120.0, obstacle_max_height - 100.0)
	var y_wave_phase := randf_range(-1.0, 1.0)
	var container := get_node("RunCoinObjects") as Node2D

	for i in range(count):
		var offset_x := float(i) * randf_range(48.0, 62.0)
		var offset_y := sin(float(i) * 0.75 + y_wave_phase) * randf_range(10.0, 26.0)
		var spawn_position := Vector2(cluster_start_x + offset_x, start_y + offset_y)
		container.add_child(_create_run_coin_area(spawn_position))


func _create_run_coin_area(spawn_position: Vector2) -> Area2D:
	var area := Area2D.new()
	area.position = spawn_position
	area.collision_layer = 4
	area.collision_mask = 4
	area.set_meta("is_run_coin", true)
	area.set_meta("run_coin_amount", RUN_COIN_BASE_VALUE)

	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = RUN_COIN_SIZE.x * 0.5
	collision.shape = shape
	area.add_child(collision)

	var outer := Polygon2D.new()
	outer.color = Color(1.0, 0.84, 0.18, 1.0)
	outer.polygon = _build_ngon_polygon(RUN_COIN_SIZE.x * 0.5, 14)
	area.add_child(outer)

	var inner := Polygon2D.new()
	inner.color = Color(1.0, 0.95, 0.58, 1.0)
	inner.polygon = _build_ngon_polygon(RUN_COIN_SIZE.x * 0.28, 14)
	area.add_child(inner)
	return area


func _build_ngon_polygon(radius: float, segment_count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var safe_segments := maxi(3, segment_count)
	for i in range(safe_segments):
		var angle := TAU * float(i) / float(safe_segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


func _create_powerup_area(item_id: String, spawn_position: Vector2) -> Area2D:
	var area := Area2D.new()
	area.position = spawn_position
	area.name = "PowerUp_%s" % item_id
	area.collision_layer = 4
	area.collision_mask = 4
	area.set_meta("is_powerup", true)
	area.set_meta("item_id", item_id)

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = POWERUP_SIZE
	collision.shape = shape
	area.add_child(collision)

	var visual := Polygon2D.new()
	visual.color = _get_powerup_color(item_id)
	var half := POWERUP_SIZE * 0.5
	visual.polygon = PackedVector2Array([
		Vector2(0, -half.y),
		Vector2(half.x, 0),
		Vector2(0, half.y),
		Vector2(-half.x, 0),
	])
	area.add_child(visual)
	return area


func _get_powerup_color(item_id: String) -> Color:
	match item_id:
		"shield":
			return Color(0.31, 0.77, 1.0, 1.0)
		"slowmo":
			return Color(0.73, 0.51, 1.0, 1.0)
		"magnet":
			return Color(1.0, 0.82, 0.38, 1.0)
		"ghost":
			return Color(0.8, 0.94, 1.0, 1.0)
		_:
			return Color(0.91, 0.91, 0.91, 1.0)




func _resolve_spawn_center_y(local_bottom: float, min_clearance: float, max_clearance: float) -> float:
	var clearance := randf_range(min_clearance, maxf(min_clearance, max_clearance))
	return ground_surface_y - clearance - local_bottom


func _spawn_vault_hurdle() -> void:
	var use_long_hurdle := randf() < 0.45
	var local_bottom := 4.0
	var base_y := _resolve_spawn_center_y(local_bottom, obstacle_ground_clearance, obstacle_ground_clearance + 8.0)
	var hurdle := _create_obstacle_root(Vector2(_next_obstacle_spawn_x, base_y), &"vault")
	hurdle.name = "VaultHurdle"

	var bounds := Rect2(Vector2.ZERO, Vector2.ZERO)
	if use_long_hurdle:
		var span := randf_range(188.0, 248.0)
		var side_offset := span * 0.5 - 14.0
		bounds = _add_obstacle_block(hurdle, Vector2(-side_offset, -16.0), Vector2(20.0, 72.0))
		bounds = bounds.merge(_add_obstacle_block(hurdle, Vector2(side_offset, -16.0), Vector2(20.0, 72.0)))
		bounds = bounds.merge(_add_obstacle_block(hurdle, Vector2(0.0, -54.0), Vector2(span, 14.0), OBSTACLE_WARNING_COLOR))
		bounds = bounds.merge(_add_obstacle_block(hurdle, Vector2(0.0, -14.0), Vector2(30.0, 58.0), OBSTACLE_ACCENT_COLOR))
	else:
		var top_width := randf_range(124.0, 172.0)
		var leg_offset := top_width * 0.5 - 14.0
		bounds = _add_obstacle_block(hurdle, Vector2(0.0, -52.0), Vector2(top_width, 12.0), OBSTACLE_WARNING_COLOR)
		bounds = bounds.merge(_add_obstacle_block(hurdle, Vector2(-leg_offset, -24.0), Vector2(16.0, 56.0)))
		bounds = bounds.merge(_add_obstacle_block(hurdle, Vector2(leg_offset, -24.0), Vector2(16.0, 56.0)))

	_finalize_obstacle_profile(hurdle, bounds)


func _spawn_climb_wall() -> void:

	var wall_height := randf_range(180.0, 250.0)
	var wall_bottom_y := ground_surface_y - randf_range(0.0, 18.0)
	var wall := _create_obstacle_root(Vector2(_next_obstacle_spawn_x, wall_bottom_y - wall_height * 0.5), &"climb")
	wall.name = "ClimbWall"
	var wall_width := randf_range(56.0, 74.0)
	var bounds := _add_obstacle_block(wall, Vector2.ZERO, Vector2(wall_width, wall_height))
	var ledge_count := randi_range(2, 5)

	for i in range(ledge_count):
		var dir := -1.0 if i % 2 == 0 else 1.0
		var t := float(i + 1) / float(ledge_count + 1)
		var ledge_y := lerpf(-wall_height * 0.42, wall_height * 0.34, t)
		var ledge_rect := _add_obstacle_block(
			wall,

			Vector2(dir * (wall_width * 0.5), ledge_y),

			Vector2(20.0, 10.0),
			OBSTACLE_ACCENT_COLOR
		)
		bounds = bounds.merge(ledge_rect)

	var rung_count := randi_range(5, 8)
	for i in range(rung_count):
		var rung := Line2D.new()
		rung.width = 3.0
		rung.default_color = Color(0.78, 0.88, 1.0, 0.68)
		var t := float(i + 1) / float(rung_count + 1)
		var y := lerpf(-wall_height * 0.5 + 12.0, wall_height * 0.5 - 12.0, t)
		rung.points = PackedVector2Array([Vector2(-18.0, y), Vector2(18.0, y)])
		wall.add_child(rung)


	var pullup_leg_height := 54.0
	bounds = bounds.merge(_add_obstacle_block(wall, Vector2(-wall_width * 0.5 - 12.0, -wall_height * 0.5 + pullup_leg_height * 0.5), Vector2(12.0, pullup_leg_height), OBSTACLE_WARNING_COLOR))
	bounds = bounds.merge(_add_obstacle_block(wall, Vector2(wall_width * 0.5 + 12.0, -wall_height * 0.5 + pullup_leg_height * 0.5), Vector2(12.0, pullup_leg_height), OBSTACLE_WARNING_COLOR))

	_finalize_obstacle_profile(wall, bounds)


func _spawn_zipline_rig() -> void:
	var rig_height := randf_range(190.0, 252.0)
	var rig_center_y := _resolve_spawn_center_y(rig_height * 0.5, elevated_obstacle_min_clearance + 22.0, elevated_obstacle_min_clearance + 76.0)
	var rig := _create_obstacle_root(Vector2(_next_obstacle_spawn_x, rig_center_y), &"zipline")
	rig.name = "ZiplineRig"

	var rig_span := randf_range(58.0, 74.0)
	var left_leg := _add_obstacle_block(rig, Vector2(-rig_span * 0.5, 0.0), Vector2(14.0, rig_height))
	var right_leg := _add_obstacle_block(rig, Vector2(rig_span * 0.5, 0.0), Vector2(14.0, rig_height))
	var top_mount := _add_obstacle_block(rig, Vector2(0.0, -rig_height * 0.5 + 12.0), Vector2(rig_span + 62.0, 20.0), OBSTACLE_ACCENT_COLOR)
	var bounds := left_leg.merge(right_leg).merge(top_mount)


	var anchor := Node2D.new()
	anchor.name = "ZiplineAnchor"
	anchor.position = Vector2(0.0, -rig_height * 0.5 - 8.0)
	rig.add_child(anchor)

	var cable := Line2D.new()
	cable.width = 4.0
	cable.default_color = Color(0.71, 0.89, 1.0, 0.96)

	var cable_end_x := randf_range(240.0, 420.0)
	var cable_end_y := randf_range(-70.0, -42.0)
	cable.points = PackedVector2Array([
		Vector2(0.0, -rig_height * 0.5 - 8.0),
		Vector2(cable_end_x, cable_end_y)
	])
	rig.add_child(cable)
	bounds = bounds.merge(Rect2(Vector2(0.0, -rig_height * 0.5 - 12.0), Vector2(cable_end_x, absf(cable_end_y) + rig_height * 0.5 + 16.0)))

	_finalize_obstacle_profile(rig, bounds)


func _spawn_grapple_gate() -> void:
	var gate_width := randf_range(150.0, 230.0)
	var gate_height := randf_range(140.0, 210.0)
	var gate_center_y := _resolve_spawn_center_y(gate_height * 0.5, obstacle_ground_clearance, obstacle_ground_clearance + 20.0)
	var gate := _create_obstacle_root(Vector2(_next_obstacle_spawn_x, gate_center_y), &"grapple")
	gate.name = "GrappleGate"
	var bounds := _add_obstacle_block(gate, Vector2(-gate_width * 0.5, 0.0), Vector2(22.0, gate_height))
	bounds = bounds.merge(_add_obstacle_block(gate, Vector2(gate_width * 0.5, 0.0), Vector2(22.0, gate_height)))
	bounds = bounds.merge(_add_obstacle_block(gate, Vector2(0.0, -gate_height * 0.5 + 10.0), Vector2(gate_width + 22.0, 20.0), OBSTACLE_ACCENT_COLOR))
	bounds = bounds.merge(_add_obstacle_block(gate, Vector2(0.0, -gate_height * 0.2), Vector2(16.0, 40.0), OBSTACLE_WARNING_COLOR))
	_finalize_obstacle_profile(gate, bounds)


func _create_obstacle_root(spawn_position: Vector2, action_hint: StringName = &"") -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = spawn_position
	body.collision_layer = OBSTACLE_LAYER
	body.collision_mask = 0
	body.set_meta("is_parkour_obstacle", true)
	body.set_meta("parkour_action_hint", String(action_hint))
	construction_objects.add_child(body)
	return body


func _add_obstacle_block(body: StaticBody2D, local_position: Vector2, size: Vector2, color: Color = OBSTACLE_COLOR) -> Rect2:
	var collision := CollisionShape2D.new()
	collision.position = local_position
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.color = color
	visual.position = local_position
	visual.polygon = PackedVector2Array([
		Vector2(-size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, -size.y * 0.5),
		Vector2(size.x * 0.5, size.y * 0.5),
		Vector2(-size.x * 0.5, size.y * 0.5)
	])
	body.add_child(visual)
	return Rect2(local_position - size * 0.5, size)


func _finalize_obstacle_profile(body: StaticBody2D, bounds: Rect2) -> void:
	body.set_meta("parkour_top_y", body.global_position.y + bounds.position.y)
	body.set_meta("parkour_bottom_y", body.global_position.y + bounds.end.y)
	body.set_meta("parkour_width", bounds.size.x)
	body.set_meta("parkour_height", bounds.size.y)


func _create_obstacle_body(spawn_position: Vector2, size: Vector2, action_hint: StringName = &"") -> StaticBody2D:
	var body := _create_obstacle_root(spawn_position, action_hint)
	var bounds := _add_obstacle_block(body, Vector2.ZERO, size)
	_finalize_obstacle_profile(body, bounds)
	return body


func _scroll_dynamic_nodes(delta: float) -> void:
	var scroll_amount: float = world_speed * delta
	_scroll_container(construction_objects, scroll_amount)
	if has_node("PowerUpObjects"):
		_scroll_container(get_node("PowerUpObjects") as Node2D, scroll_amount)
	if has_node("RunCoinObjects"):
		_scroll_container(get_node("RunCoinObjects") as Node2D, scroll_amount)
	_next_obstacle_spawn_x -= scroll_amount
	_next_powerup_spawn_x -= scroll_amount
	_next_run_coin_spawn_x -= scroll_amount


func _scroll_container(container: Node2D, distance: float) -> void:
	for child in container.get_children():
		if child is Node2D:
			(child as Node2D).position.x -= distance


func _cleanup_offscreen_nodes() -> void:
	_cleanup_container_nodes(construction_objects)
	if has_node("PowerUpObjects"):
		_cleanup_container_nodes(get_node("PowerUpObjects") as Node2D)
	if has_node("RunCoinObjects"):
		_cleanup_container_nodes(get_node("RunCoinObjects") as Node2D)


func apply_collection_magnet(player_position: Vector2, radius: float, pull_strength: float, delta: float) -> void:
	var radius_squared := radius * radius
	var pull_velocity := pull_strength * delta
	_pull_collection_container("RunCoinObjects", player_position, radius_squared, pull_velocity)
	_pull_collection_container("PowerUpObjects", player_position, radius_squared, pull_velocity)


func _pull_collection_container(container_name: String, player_position: Vector2, radius_squared: float, pull_velocity: float) -> void:
	if not has_node(container_name):
		return
	var container := get_node(container_name) as Node2D
	for child in container.get_children():
		if child is not Area2D:
			continue
		var collectible := child as Area2D
		var offset := player_position - collectible.global_position
		var distance_squared := offset.length_squared()
		if distance_squared > radius_squared:
			continue
		if distance_squared <= 0.01:
			continue
		collectible.global_position += offset.normalized() * pull_velocity


func _cleanup_container_nodes(container: Node2D) -> void:
	var cleanup_limit: float = camera.global_position.x - 1000.0
	for child in container.get_children():
		if child is Node2D and (child as Node2D).global_position.x < cleanup_limit:
			child.queue_free()

func clear_obstacles_near_player(center_x: float, radius: float) -> void:
	for child in construction_objects.get_children():
		if child is Node2D and absf((child as Node2D).global_position.x - center_x) <= radius:
			child.queue_free()
	if has_node("PowerUpObjects"):
		var powerup_objects := get_node("PowerUpObjects") as Node2D
		for child in powerup_objects.get_children():
			if child is Node2D and absf((child as Node2D).global_position.x - center_x) <= radius:
				child.queue_free()
	if has_node("RunCoinObjects"):
		var run_coin_objects := get_node("RunCoinObjects") as Node2D
		for child in run_coin_objects.get_children():
			if child is Node2D and absf((child as Node2D).global_position.x - center_x) <= radius:
				child.queue_free()
