extends Node

const SAVE_PATH := "user://shop.save"
const INSTANT_USE_TAB := 0
const UPGRADE_TAB := 1
const UTILITY_TAB := 2

signal inventory_changed
signal purchase_completed(item_id: String, price: int, quantity: int)
signal purchase_failed(item_id: String, reason: String)

var inventory := {
	"shield": 0,
	"slowmo": 0,
	"magnet": 0,
	"ghost": 0,
	"shield_level": 1,
	"slowmo_level": 1,
	"magnet_level": 1,
	"ghost_level": 1,
	"shield_slot": 1,
	"revive_discount": 0,
	"coin_gain": 0,
}

var catalog := {
	"shield": {
		"name": "Shield",
		"tab": INSTANT_USE_TAB,
		"price": 150,
		"description": "Auto-revives once when you hit fatal danger (pit/out frame), stackable by capacity.",
	},
	"slowmo": {
		"name": "Slow Motion",
		"tab": INSTANT_USE_TAB,
		"price": 200,
		"description": "Short assist item that gives a wider reaction window.",
	},
	"magnet": {
		"name": "Magnet",
		"tab": INSTANT_USE_TAB,
		"price": 250,
		"description": "Attracts coins during a run to improve farming consistency.",
	},
	"ghost": {
		"name": "Ghost Mode",
		"tab": INSTANT_USE_TAB,
		"price": 500,
		"description": "Lets you phase through all obstacle collisions for a short duration.",
	},
	"shield_upgrade": {
		"name": "Shield Upgrade",
		"tab": UPGRADE_TAB,
		"base_price": 900,
		"max_level": 5,
		"description": "Increases shield pickup strength and sustain quality.",
	},
	"slowmo_upgrade": {
		"name": "Slow Motion Upgrade",
		"tab": UPGRADE_TAB,
		"base_price": 1300,
		"max_level": 5,
		"description": "Extends slow motion duration for safer obstacle windows.",
	},
	"magnet_upgrade": {
		"name": "Magnet Upgrade",
		"tab": UPGRADE_TAB,
		"base_price": 2000,
		"max_level": 5,
		"description": "Increases magnet duration from 8s up to 16s.",
	},
	"ghost_upgrade": {
		"name": "Ghost Upgrade",
		"tab": UPGRADE_TAB,
		"base_price": 2400,
		"max_level": 5,
		"description": "Increases ghost phase duration and emergency value.",
	},
	"shield_slot": {
		"name": "Extra Shield Slot",
		"tab": UTILITY_TAB,
		"price": 1800,
		"max_level": 2,
		"description": "Raises the maximum shield stack from 1 to 2.",
	},
	"revive_discount": {
		"name": "Revive Discount",
		"tab": UTILITY_TAB,
		"base_price": 1200,
		"max_level": 4,
		"description": "Reduces escalating revive costs for longer sessions.",
	},
	"coin_gain": {
		"name": "+Coin Gain %",
		"tab": UTILITY_TAB,
		"base_price": 1000,
		"max_level": 4,
		"description": "Boosts end-of-run coin rewards for steadier progression.",
	},
}


func _ready() -> void:
	_load_state()


func get_item(item_id: String) -> Dictionary:
	if not catalog.has(item_id):
		return {}
	var item_data: Dictionary = catalog[item_id]
	return item_data.duplicate(true)


func get_items_for_tab(tab_index: int) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for item_id: String in catalog.keys():
		var item: Dictionary = catalog[item_id].duplicate(true)
		if int(item.get("tab", -1)) != tab_index:
			continue
		item["id"] = item_id
		item["price"] = get_price(item_id)
		item["level"] = get_level(item_id)
		item["max_level"] = get_max_level(item_id)
		item["type"] = get_item_type(item_id)
		items.append(item)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["name"]) < str(b["name"]))
	return items


func get_item_type(item_id: String) -> String:
	if not catalog.has(item_id):
		return ""
	var item_data: Dictionary = catalog[item_id]
	match int(item_data.get("tab", -1)):
		INSTANT_USE_TAB:
			return "instant"
		UPGRADE_TAB:
			return "upgrade"
		UTILITY_TAB:
			return "utility"
		_:
			return ""


func get_price(item_id: String) -> int:
	match item_id:
		"shield_upgrade":
			return int(catalog[item_id]["base_price"]) + maxi(0, int(inventory["shield_level"]) - 1) * 500
		"slowmo_upgrade":
			return int(catalog[item_id]["base_price"]) + maxi(0, int(inventory["slowmo_level"]) - 1) * 650
		"magnet_upgrade":
			return int(catalog[item_id]["base_price"]) + maxi(0, int(inventory["magnet_level"]) - 1) * 700
		"ghost_upgrade":
			return int(catalog[item_id]["base_price"]) + maxi(0, int(inventory["ghost_level"]) - 1) * 900
		"revive_discount":
			return int(catalog[item_id]["base_price"]) + int(inventory["revive_discount"]) * 900
		"coin_gain":
			return int(catalog[item_id]["base_price"]) + int(inventory["coin_gain"]) * 1200
		_:
			return int(catalog[item_id].get("price", 0))


func get_level(item_id: String) -> int:
	match item_id:
		"shield_upgrade":
			return int(inventory["shield_level"])
		"slowmo_upgrade":
			return int(inventory["slowmo_level"])
		"magnet_upgrade":
			return int(inventory["magnet_level"])
		"ghost_upgrade":
			return int(inventory["ghost_level"])
		"shield_slot":
			return int(inventory["shield_slot"])
		"revive_discount":
			return int(inventory["revive_discount"])
		"coin_gain":
			return int(inventory["coin_gain"])
		"shield", "slowmo", "magnet", "ghost":
			return int(inventory[item_id])
		_:
			return 0


func get_max_level(item_id: String) -> int:
	if not catalog.has(item_id):
		return 99
	var item_data: Dictionary = catalog[item_id]
	return int(item_data.get("max_level", 99))


func get_upgrade_level_for_instant(item_id: String) -> int:
	match item_id:
		"shield":
			return int(inventory["shield_level"])
		"slowmo":
			return int(inventory["slowmo_level"])
		"magnet":
			return int(inventory["magnet_level"])
		"ghost":
			return int(inventory["ghost_level"])
		_:
			return 1


func get_spawnable_instant_items() -> Array[String]:
	var result: Array[String] = []
	for item_id in ["shield", "slowmo", "magnet", "ghost"]:
		if int(inventory[item_id]) > 0:
			result.append(item_id)
	return result


func consume_instant_item(item_id: String, amount: int = 1) -> bool:
	if not inventory.has(item_id):
		return false
	if get_item_type(item_id) != "instant":
		return false
	var consume_amount := maxi(1, amount)
	var current_stock := int(inventory[item_id])
	if current_stock < consume_amount:
		return false
	inventory[item_id] = current_stock - consume_amount
	_save_state()
	inventory_changed.emit()
	return true


func get_powerup_duration(item_id: String) -> float:
	var level := get_upgrade_level_for_instant(item_id)
	match item_id:
		"slowmo":
			return 3.2 + float(level - 1) * 0.9
		"magnet":
			return float(get_magnet_duration())
		"ghost":
			return 2.2 + float(level - 1) * 0.6
		"shield":
			return 0.0
		_:
			return 0.0


func buy_item(item_id: String) -> bool:
	return buy_item_bulk(item_id, 1)


func buy_item_bulk(item_id: String, quantity: int) -> bool:
	if not catalog.has(item_id):
		purchase_failed.emit(item_id, "Item not found")
		return false

	var sanitized_quantity := maxi(1, quantity)
	var item_type := get_item_type(item_id)
	var max_quantity := _get_max_bulk_quantity(item_id, item_type)
	sanitized_quantity = mini(sanitized_quantity, max_quantity)

	if sanitized_quantity <= 0:
		purchase_failed.emit(item_id, "Max level reached")
		return false

	var total_cost := get_price(item_id) * sanitized_quantity
	if not CurrencyManager.spend_coins(total_cost):
		purchase_failed.emit(item_id, "Not enough coin")
		return false

	match item_type:
		"instant":
			inventory[item_id] = int(inventory[item_id]) + sanitized_quantity
		"upgrade":
			_apply_upgrade_bulk_purchase(item_id, sanitized_quantity)
		"utility":
			_apply_utility_bulk_purchase(item_id, sanitized_quantity)
		_:
			purchase_failed.emit(item_id, "Unsupported item type")
			return false

	_save_state()
	inventory_changed.emit()
	purchase_completed.emit(item_id, total_cost, sanitized_quantity)
	return true


func _get_max_bulk_quantity(item_id: String, item_type: String) -> int:
	match item_type:
		"upgrade":
			return maxi(0, get_max_level(item_id) - get_level(item_id))
		"instant":
			return 99
		"utility":
			return 1
		_:
			return 0


func _apply_upgrade_bulk_purchase(item_id: String, quantity: int) -> void:
	match item_id:
		"shield_upgrade":
			inventory["shield_level"] = mini(get_max_level(item_id), int(inventory["shield_level"]) + quantity)
		"slowmo_upgrade":
			inventory["slowmo_level"] = mini(get_max_level(item_id), int(inventory["slowmo_level"]) + quantity)
		"magnet_upgrade":
			inventory["magnet_level"] = mini(get_max_level(item_id), int(inventory["magnet_level"]) + quantity)
		"ghost_upgrade":
			inventory["ghost_level"] = mini(get_max_level(item_id), int(inventory["ghost_level"]) + quantity)


func _apply_utility_bulk_purchase(item_id: String, quantity: int) -> void:
	match item_id:
		"shield_slot":
			inventory["shield_slot"] = mini(2, int(inventory["shield_slot"]) + quantity)
		"revive_discount":
			inventory["revive_discount"] = mini(get_max_level(item_id), int(inventory["revive_discount"]) + quantity)
		"coin_gain":
			inventory["coin_gain"] = mini(get_max_level(item_id), int(inventory["coin_gain"]) + quantity)


func get_revive_price(revive_count: int) -> int:
	var base_price := 500 * int(pow(2.0, float(maxi(0, revive_count - 1))))
	var discount_steps := int(inventory["revive_discount"])
	var discount_ratio := 1.0 - minf(0.3, 0.05 * float(discount_steps))
	return int(round(base_price * discount_ratio))


func get_coin_gain_multiplier() -> float:
	return 1.0 + float(inventory["coin_gain"]) * 0.15


func get_magnet_duration() -> int:
	return 8 + (int(inventory["magnet_level"]) - 1) * 2


func get_magnet_radius() -> float:
	return 200.0 + float(int(inventory["magnet_level"]) - 1) * 35.0


func get_magnet_pull_strength() -> float:
	return 520.0 + float(int(inventory["magnet_level"]) - 1) * 70.0


func get_shield_capacity() -> int:
	return int(inventory["shield_slot"])


func _load_state() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var data: Variant = file.get_var()
	if data is Dictionary:
		var saved: Dictionary = data
		for key: String in inventory.keys():
			if saved.has(key):
				inventory[key] = saved[key]


func _save_state() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Unable to save shop state.")
		return
	file.store_var(inventory)
