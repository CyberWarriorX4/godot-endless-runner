extends Node
class_name AdSystem

signal rewarded_ad_started(context: StringName)
signal rewarded_ad_finished(context: StringName, rewarded: bool)

@export var simulated_ad_duration: float = 1.5
@export var reward_amount: int = 25

var _active_context: StringName = &""
var _is_showing: bool = false

func request_rewarded_ad(context: StringName = &"default") -> bool:
	if _is_showing:
		return false

	_is_showing = true
	_active_context = context
	rewarded_ad_started.emit(context)

	var timer: SceneTreeTimer = get_tree().create_timer(simulated_ad_duration)
	timer.timeout.connect(_on_simulated_ad_complete)
	return true

func _on_simulated_ad_complete() -> void:
	var context: StringName = _active_context
	_is_showing = false
	_active_context = &""
	rewarded_ad_finished.emit(context, true)
