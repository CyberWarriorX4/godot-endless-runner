extends Node

const SAVE_PATH := "user://currency.save"
const DAILY_REWARD_AMOUNT := 120
const DAILY_REWARD_INTERVAL := 24 * 60 * 60

signal coins_changed(new_total: int)
signal daily_reward_claimed(amount: int)

var coins: int = 600
var total_spent: int = 0
var last_daily_reward_unix: int = 0


func _ready() -> void:
	_load_state()
	emit_signal("coins_changed", coins)


func get_balance() -> int:
	return coins


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	_save_state()
	emit_signal("coins_changed", coins)


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	total_spent += amount
	_save_state()
	emit_signal("coins_changed", coins)
	return true


func can_claim_daily_reward() -> bool:
	var now: int = Time.get_unix_time_from_system()
	return now - last_daily_reward_unix >= DAILY_REWARD_INTERVAL


func get_daily_reward_remaining_seconds() -> int:
	if can_claim_daily_reward():
		return 0
	var now: int = Time.get_unix_time_from_system()
	return maxi(0, DAILY_REWARD_INTERVAL - (now - last_daily_reward_unix))


func claim_daily_reward() -> bool:
	if not can_claim_daily_reward():
		return false
	last_daily_reward_unix = Time.get_unix_time_from_system()
	add_coins(DAILY_REWARD_AMOUNT)
	emit_signal("daily_reward_claimed", DAILY_REWARD_AMOUNT)
	return true


func add_top_up(package_amount: int) -> void:
	add_coins(package_amount)


func _load_state() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var data: Variant = file.get_var()
	if data is Dictionary:
		var saved: Dictionary = data
		coins = int(saved.get("coins", coins))
		total_spent = int(saved.get("total_spent", total_spent))
		last_daily_reward_unix = int(saved.get("last_daily_reward_unix", 0))


func _save_state() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Unable to save currency state.")
		return
	file.store_var({
		"coins": coins,
		"total_spent": total_spent,
		"last_daily_reward_unix": last_daily_reward_unix,
	})
