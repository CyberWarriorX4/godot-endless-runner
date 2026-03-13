extends Node

signal daily_reward_claimed(amount: int, streak_days: int)

@export var monetization_manager_path: NodePath
@export var popup_path: NodePath
@export var save_file_path: String = "user://daily_reward.save"
@export var base_reward: int = 10
@export var reward_step: int = 5
@export_range(1, 30, 1) var max_streak_days: int = 7

var _last_claim_unix: int = 0
var _streak_days: int = 0

@onready var _monetization_manager: Node = get_node_or_null(monetization_manager_path)
@onready var _popup: CanvasLayer = get_node_or_null(popup_path) as CanvasLayer

func _ready() -> void:
	_load_state()
	try_claim_daily_reward()

func try_claim_daily_reward() -> bool:
	if not _can_claim_today():
		return false

	_update_streak()
	var reward := _get_reward_for_streak(_streak_days)
	_last_claim_unix = int(Time.get_unix_time_from_system())
	_save_state()

	if _monetization_manager and _monetization_manager.has_method("add_currency"):
		_monetization_manager.add_currency(reward)

	_show_popup(reward, _streak_days)
	emit_signal("daily_reward_claimed", reward, _streak_days)
	return true

func _can_claim_today() -> bool:
	if _last_claim_unix <= 0:
		return true
	return _current_day_index() > _day_index_from_unix(_last_claim_unix)

func _update_streak() -> void:
	if _last_claim_unix <= 0:
		_streak_days = 1
		return

	var day_delta := _current_day_index() - _day_index_from_unix(_last_claim_unix)
	if day_delta == 1:
		_streak_days = mini(_streak_days + 1, max_streak_days)
	else:
		_streak_days = 1

func _get_reward_for_streak(streak_days: int) -> int:
	var safe_streak := maxi(streak_days, 1)
	return base_reward + (safe_streak - 1) * reward_step

func _show_popup(reward: int, streak_days: int) -> void:
	if _popup == null:
		return

	var overlay := _popup.get_node_or_null("Overlay") as Control
	var reward_label := _popup.get_node_or_null("Overlay/PanelContainer/VBoxContainer/RewardLabel") as Label
	var streak_label := _popup.get_node_or_null("Overlay/PanelContainer/VBoxContainer/StreakLabel") as Label
	var close_button := _popup.get_node_or_null("Overlay/PanelContainer/VBoxContainer/CloseButton") as Button

	if reward_label:
		reward_label.text = "You received %d coins" % reward
	if streak_label:
		streak_label.text = "Streak Day %d" % streak_days
	if overlay:
		overlay.visible = true
	if close_button and not close_button.pressed.is_connected(_on_popup_close_pressed):
		close_button.pressed.connect(_on_popup_close_pressed)

func _on_popup_close_pressed() -> void:
	if _popup == null:
		return

	var overlay := _popup.get_node_or_null("Overlay") as Control
	if overlay:
		overlay.visible = false

func _day_index_from_unix(unix_time: int) -> int:
	return int(floor(float(unix_time) / 86400.0))

func _current_day_index() -> int:
	return _day_index_from_unix(int(Time.get_unix_time_from_system()))

func _save_state() -> void:
	var config := ConfigFile.new()
	config.set_value("daily_reward", "last_claim_unix", _last_claim_unix)
	config.set_value("daily_reward", "streak_days", _streak_days)
	config.save(save_file_path)

func _load_state() -> void:
	var config := ConfigFile.new()
	if config.load(save_file_path) != OK:
		return

	_last_claim_unix = int(config.get_value("daily_reward", "last_claim_unix", 0))
	_streak_days = maxi(int(config.get_value("daily_reward", "streak_days", 0)), 0)
