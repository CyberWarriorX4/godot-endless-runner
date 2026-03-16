extends Node2D

@export var world_speed: float = 300.0

@onready var camera: Camera2D = get_node("../Camera2D")
@onready var parallax_background: ParallaxBackground = get_node("../ParallaxBackground")
@onready var rain_particles: GPUParticles2D = get_node("../Weather/RainParticles")
@onready var fog_particles: GPUParticles2D = get_node("../Weather/FogParticles")
@onready var rain_splashes: GPUParticles2D = get_node("../Weather/RainSplashes")


func _ready() -> void:
	randomize()


func update_city(delta: float, current_world_speed: float) -> void:
	world_speed = current_world_speed
	parallax_background.scroll_offset.x += world_speed * delta
	_update_weather_position()


func _update_weather_position() -> void:
	rain_particles.global_position = Vector2(camera.global_position.x + 480, 80)
	fog_particles.global_position = Vector2(camera.global_position.x + 520, 460)
	rain_splashes.global_position = Vector2(camera.global_position.x + 540, 646)
