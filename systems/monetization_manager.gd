extends Node

signal currency_changed(balance: int)
signal skins_updated(unlocked_skins: PackedStringArray, selected_skin_id: String)
signal leaderboard_updated(entries: Array)
signal rewarded_ad_availability_changed(available: bool)
signal rewarded_ad_finished(reward_type: StringName, success: bool)

@export var save_file_path: String = "user://monetization.save"
@export var rewarded_ad_cooldown_seconds: float = 45.0

var _skin_catalog: Array[Dictionary] = [
	{"id": "default", "name": "Default", "price": 0, "color": Color("40e5ff")},
	{"id": "sunset", "name": "Sunset", "price": 10, "color": Color("ff8a3d")},
	{"id": "neon", "name": "Neon", "price": 25, "color": Color("69ff9a")},
	{"id": "royal", "name": "Royal", "price": 40, "color": Color("a884ff")}
]

var balance: int = 0
var selected_skin_id: String = "default"
var unlocked_skin_ids: PackedStringArray = PackedStringArray(["default"])
var leaderboard_entries: Array[Dictionary] = []
var _last_rewarded_ad_time: float = -1000.0

func _ready() -> void:
	_load_state()
	_emit_all_state()

func add_currency(amount: int) -> void:
	if amount <= 0:
		return
	balance += amount
	_save_state()
	emit_signal("currency_changed", balance)

func spend_currency(amount: int) -> bool:
	if amount <= 0 or amount > balance:
		return false
	balance -= amount
	_save_state()
	emit_signal("currency_changed", balance)
	return true

func get_skin_catalog() -> Array[Dictionary]:
	return _skin_catalog.duplicate(true)

func get_skin_data(skin_id: String) -> Dictionary:
	for skin in _skin_catalog:
		if str(skin.get("id", "")) == skin_id:
			return skin
	return {}

func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skin_ids.has(skin_id)

func purchase_skin(skin_id: String) -> bool:
	if is_skin_unlocked(skin_id):
		return true

	var skin := get_skin_data(skin_id)
	if skin.is_empty():
		return false

	var price := int(skin.get("price", 0))
	if not spend_currency(price):
		return false

	unlocked_skin_ids.append(skin_id)
	_save_state()
	emit_signal("skins_updated", unlocked_skin_ids, selected_skin_id)
	return true

func select_skin(skin_id: String) -> bool:
	if not is_skin_unlocked(skin_id):
		return false
	selected_skin_id = skin_id
	_save_state()
	emit_signal("skins_updated", unlocked_skin_ids, selected_skin_id)
	return true

func get_selected_skin_color() -> Color:
	var skin := get_skin_data(selected_skin_id)
	if skin.is_empty():
		return Color.WHITE
	return skin.get("color", Color.WHITE) as Color

func submit_score(score: int) -> void:
	leaderboard_entries.append({
		"score": max(score, 0),
		"timestamp": Time.get_datetime_string_from_system(true, true)
	})
	leaderboard_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("score", 0)) > int(b.get("score", 0)))
	if leaderboard_entries.size() > 10:
		leaderboard_entries = leaderboard_entries.slice(0, 10)
	_save_state()
	emit_signal("leaderboard_updated", get_leaderboard())

func get_leaderboard() -> Array[Dictionary]:
	return leaderboard_entries.duplicate(true)

func can_show_rewarded_ad() -> bool:
	var now := Time.get_unix_time_from_system()
	return now - _last_rewarded_ad_time >= rewarded_ad_cooldown_seconds

func show_rewarded_ad(reward_type: StringName = &"revive") -> bool:
	if not can_show_rewarded_ad():
		return false

	var ad_timer := get_tree().create_timer(1.5)
	ad_timer.timeout.connect(_on_rewarded_ad_timeout.bind(reward_type), CONNECT_ONE_SHOT)
	return true

func _on_rewarded_ad_timeout(reward_type: StringName) -> void:
	_last_rewarded_ad_time = Time.get_unix_time_from_system()
	emit_signal("rewarded_ad_finished", reward_type, true)
	emit_signal("rewarded_ad_availability_changed", can_show_rewarded_ad())
	_save_state()

func _emit_all_state() -> void:
	emit_signal("currency_changed", balance)
	emit_signal("skins_updated", unlocked_skin_ids, selected_skin_id)
	emit_signal("leaderboard_updated", get_leaderboard())
	emit_signal("rewarded_ad_availability_changed", can_show_rewarded_ad())

func _save_state() -> void:
	var config := ConfigFile.new()
	config.set_value("economy", "balance", balance)
	config.set_value("skins", "selected_skin_id", selected_skin_id)
	config.set_value("skins", "unlocked_skin_ids", unlocked_skin_ids)
	config.set_value("leaderboard", "entries", leaderboard_entries)
	config.set_value("ads", "last_rewarded_ad_time", _last_rewarded_ad_time)
	config.save(save_file_path)

func _load_state() -> void:
	var config := ConfigFile.new()
	if config.load(save_file_path) != OK:
		return

	balance = int(config.get_value("economy", "balance", 0))
	selected_skin_id = str(config.get_value("skins", "selected_skin_id", "default"))
	unlocked_skin_ids = config.get_value("skins", "unlocked_skin_ids", PackedStringArray(["default"])) as PackedStringArray
	if unlocked_skin_ids.is_empty():
		unlocked_skin_ids = PackedStringArray(["default"])
	if not unlocked_skin_ids.has(selected_skin_id):
		selected_skin_id = "default"
	leaderboard_entries.clear()
	var raw_entries := config.get_value("leaderboard", "entries", []) as Array
	for entry in raw_entries:
		if entry is Dictionary:
			leaderboard_entries.append(entry)
	_last_rewarded_ad_time = float(config.get_value("ads", "last_rewarded_ad_time", -1000.0))
