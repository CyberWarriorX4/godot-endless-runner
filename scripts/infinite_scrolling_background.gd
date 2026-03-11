extends ParallaxBackground

## Reusable infinite scrolling system for endless-runner backgrounds.
## Attach this to a ParallaxBackground and add ParallaxLayer children.
## Each layer can define a `scroll_multiplier` metadata value.

@export var base_scroll_speed: float = 160.0

func _process(delta: float) -> void:
	for child in get_children():
		var layer := child as ParallaxLayer
		if layer == null:
			continue

		var multiplier := 1.0
		if layer.has_meta("scroll_multiplier"):
			multiplier = float(layer.get_meta("scroll_multiplier"))

		layer.motion_offset.x -= base_scroll_speed * multiplier * delta

func set_scroll_speed(speed: float) -> void:
	base_scroll_speed = speed

func get_scroll_speed() -> float:
	return base_scroll_speed
