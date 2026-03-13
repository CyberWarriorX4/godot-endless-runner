extends Node
class_name DifficultyManager

signal difficulty_updated(multiplier: float)

@export var ramp_per_second: float = 0.045
@export var max_multiplier: float = 3.0

var multiplier: float = 1.0

func reset() -> void:
	multiplier = 1.0
	emit_signal("difficulty_updated", multiplier)

func tick(delta: float) -> void:
	var previous: float = multiplier
	multiplier = minf(max_multiplier, multiplier + (ramp_per_second * delta))
	if not is_equal_approx(previous, multiplier):
		emit_signal("difficulty_updated", multiplier)
