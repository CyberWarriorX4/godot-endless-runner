extends Node

const SAVE_PATH := "user://currency.save"
const DAILY_REWARD_AMOUNT := 120
const DAILY_REWARD_INTERVAL := 24 * 60 * 60

codex/define-single-currency-system-for-game-exs2tg
const DAILY_DEAL_ID := "daily_deal"
const COIN_PACKAGES := [
	{"id": "small_pack", "title": "SMALL PACK", "coin_amount": 1000, "price_label": "RM4.90", "tag": "Casual buyer"},
	{"id": "starter_pack", "title": "STARTER PACK", "coin_amount": 2500, "price_label": "RM9.90", "tag": "Starter value"},
	{"id": "value_pack", "title": "VALUE PACK", "coin_amount": 6000, "price_label": "RM19.90", "tag": "Value"},
	{"id": "pro_pack", "title": "PRO PACK", "coin_amount": 15000, "price_label": "RM39.90", "tag": "Pro"},
	{"id": "mega_pack", "title": "MEGA PACK", "coin_amount": 40000, "price_label": "RM79.90", "tag": "BEST VALUE"}
]
const DAILY_DEAL := {"id": DAILY_DEAL_ID, "title": "TODAY ONLY", "coin_amount": 3000, "price_label": "RM7.90", "tag": "Daily Deal"}

signal coins_changed(new_total: int)
signal daily_reward_claimed(amount: int)
signal top_up_completed(package_id: String, total_amount: int, bonus_amount: int)


var coins: int = 600
var total_spent: int = 0
var last_daily_reward_unix: int = 0

codex/define-single-currency-system-for-game-exs2tg
var has_claimed_first_top_up_bonus := false
var purchased_pack_ids: Array[String] = []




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



codex/define-single-currency-system-for-game-exs2tg
func get_coin_packages() -> Array[Dictionary]:
	var packages: Array[Dictionary] = []
	for package_data in COIN_PACKAGES:
		var entry: Dictionary = package_data.duplicate(true)
		entry["first_purchase_bonus"] = not has_claimed_first_top_up_bonus
		entry["final_amount"] = int(entry["coin_amount"]) * (2 if not has_claimed_first_top_up_bonus else 1)
		entry["owned"] = purchased_pack_ids.has(String(entry["id"]))
		packages.append(entry)
	packages.append(get_daily_deal())
	return packages


func get_daily_deal() -> Dictionary:
	var entry: Dictionary = DAILY_DEAL.duplicate(true)
	entry["first_purchase_bonus"] = false
	entry["final_amount"] = int(entry["coin_amount"])
	entry["owned"] = false
	return entry


func purchase_coin_package(package_id: String) -> Dictionary:
	var package_data := _find_package_by_id(package_id)
	if package_data.is_empty():
		return {"success": false, "message": "Package not found"}

	var base_amount: int = int(package_data.get("coin_amount", 0))
	var bonus_amount := 0
	if not has_claimed_first_top_up_bonus and package_id != DAILY_DEAL_ID:
		bonus_amount = base_amount
		has_claimed_first_top_up_bonus = true

	var total_amount := base_amount + bonus_amount
	add_coins(total_amount)
	if not purchased_pack_ids.has(package_id):
		purchased_pack_ids.append(package_id)
	_save_state()
	emit_signal("top_up_completed", package_id, total_amount, bonus_amount)
	return {
		"success": true,
		"base_amount": base_amount,
		"bonus_amount": bonus_amount,
		"total_amount": total_amount,
		"price_label": String(package_data.get("price_label", "")),
		"title": String(package_data.get("title", package_id))
	}


func _find_package_by_id(package_id: String) -> Dictionary:
	for package_data in COIN_PACKAGES:
		if String(package_data.get("id", "")) == package_id:
			return package_data.duplicate(true)
	if package_id == DAILY_DEAL_ID:
		return DAILY_DEAL.duplicate(true)
	return {}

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

codex/define-single-currency-system-for-game-exs2tg
		has_claimed_first_top_up_bonus = bool(saved.get("has_claimed_first_top_up_bonus", false))
		purchased_pack_ids.clear()
		for package_id_variant in saved.get("purchased_pack_ids", []):
			purchased_pack_ids.append(String(package_id_variant))



func _save_state() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Unable to save currency state.")
		return
	file.store_var({
		"coins": coins,
		"total_spent": total_spent,
		"last_daily_reward_unix": last_daily_reward_unix,

codex/define-single-currency-system-for-game-exs2tg
		"has_claimed_first_top_up_bonus": has_claimed_first_top_up_bonus,
		"purchased_pack_ids": purchased_pack_ids,
