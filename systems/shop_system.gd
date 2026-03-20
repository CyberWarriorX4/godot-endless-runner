extends Node

 codex/define-single-currency-system-for-game-exs2tg
const SAVE_PATH := "user://shop.save"
const INSTANT_USE_TAB := 0
const UPGRADE_TAB := 1
const UTILITY_TAB := 2
const UPGRADE_PRICE_STEPS := [500, 1000, 2000, 4000]


signal inventory_changed
signal purchase_completed(item_id: String, price: int)
signal purchase_failed(item_id: String, reason: String)

var inventory := {
	"shield": 0,
	"slowmo": 0,

codex/define-single-currency-system-for-game-exs2tg
	"magnet": 0,
	"ghost": 0,
	"magnet_level": 1,
	"shield_slot": 1,
	"revive_discount": 0,
	"coin_gain": 0
}

var catalog := {
	"shield": {
		"name": "Shield",
		"tab": INSTANT_USE_TAB,
		"price": 150,

codex/define-single-currency-system-for-game-exs2tg
		"description": "Core item, tahan 1 hit, stack ikut slot"

	},
	"slowmo": {
		"name": "Slow Motion",
		"tab": INSTANT_USE_TAB,

codex/define-single-currency-system-for-game-exs2tg
		"price": 200,
		"description": "Skill assist singkat untuk reaction window"
	},
	"magnet": {
		"name": "Magnet",
		"tab": INSTANT_USE_TAB,
		"price": 250,
		"description": "Tarik coin dan boost farming loop"

		"price": 300,
		"description": "Bantu reaksi singkat, tetap skill-based"


	},
	"ghost": {
		"name": "Ghost Mode",
		"tab": INSTANT_USE_TAB,

codex/define-single-currency-system-for-game-exs2tg
		"price": 500,
		"description": "Premium panic button, tembus obstacle sekejap"

	},
	"magnet_upgrade": {
		"name": "Magnet Upgrade",
		"tab": UPGRADE_TAB,

codex/define-single-currency-system-for-game-exs2tg
		"max_level": 5,
		"description": "Progression trap: 8s → 15s, cost naik 500/1000/2000/4000"
		"base_price": 2000,

	},
	"shield_slot": {
		"name": "Extra Shield Slot",
		"tab": UTILITY_TAB,
		"price": 1800,
		"max_level": 2,
codex/define-single-currency-system-for-game-exs2tg
		"description": "Naikkan max stack shield dari 1 ke 2"

	},
	"revive_discount": {
		"name": "Revive Discount",
		"tab": UTILITY_TAB,

codex/define-single-currency-system-for-game-exs2tg
		"base_price": 1200,
		"max_level": 4,
		"description": "Potong biaya revive scaling"


	},
	"coin_gain": {
		"name": "+Coin Gain %",
		"tab": UTILITY_TAB,

codex/define-single-currency-system-for-game-exs2tg
		"base_price": 1000,
		"max_level": 4,
		"description": "Tambah hasil run untuk free player grind lebih stabil"
	}
}


func _ready() -> void:
	_load_state()



func get_items_for_tab(tab_index: int) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for item_id: String in catalog.keys():
		var item: Dictionary = catalog[item_id].duplicate(true)
		if int(item.get("tab", -1)) != tab_index:
			continue
		item["id"] = item_id
		item["price"] = get_price(item_id)
		item["level"] = get_level(item_id)

codex/define-single-currency-system-for-game-exs2tg
		item["max_level"] = get_max_level(item_id)

		items.append(item)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["name"]) < String(b["name"]))
	return items


func get_price(item_id: String) -> int:
	match item_id:
		"magnet_upgrade":

codex/define-single-currency-system-for-game-exs2tg


			return int(catalog[item_id]["base_price"]) + maxi(0, inventory["magnet_level"] - 1) * 700
		"revive_discount":
			return int(catalog[item_id]["base_price"]) + inventory["revive_discount"] * 900
		"coin_gain":
			return int(catalog[item_id]["base_price"]) + inventory["coin_gain"] * 1200
 
		_:
			return int(catalog[item_id].get("price", 0))


func get_level(item_id: String) -> int:
	match item_id:
		"magnet_upgrade":
			return inventory["magnet_level"]
		"shield_slot":
			return inventory["shield_slot"]
		"revive_discount":
			return inventory["revive_discount"]
		"coin_gain":
			return inventory["coin_gain"]

codex/define-single-currency-system-for-game-exs2tg
		"shield", "slowmo", "magnet", "ghost":


			return inventory[item_id]
		_:
			return 0


func get_max_level(item_id: String) -> int:
	return int(catalog.get(item_id, {}).get("max_level", 99))


func buy_item(item_id: String) -> bool:
	if not catalog.has(item_id):
		emit_signal("purchase_failed", item_id, "Item not found")
		return false

codex/define-single-currency-system-for-game-exs2tg
	var is_upgrade := item_id in ["magnet_upgrade", "shield_slot", "revive_discount", "coin_gain"]
	if is_upgrade and get_level(item_id) >= get_max_level(item_id):

		emit_signal("purchase_failed", item_id, "Max level reached")
		return false

	var price := get_price(item_id)
	if not CurrencyManager.spend_coins(price):
		emit_signal("purchase_failed", item_id, "Not enough coin")
		return false

	match item_id:
codex/define-single-currency-system-for-game-exs2tg
		"shield", "slowmo", "magnet", "ghost":
			inventory[item_id] += 1
		"magnet_upgrade":
			inventory["magnet_level"] += 1
		"shield_slot":
			inventory["shield_slot"] = mini(2, inventory["shield_slot"] + 1)
		"revive_discount":
			inventory["revive_discount"] += 1
		"coin_gain":
			inventory["coin_gain"] += 1


codex/define-single-currency-system-for-game-exs2tg
	_save_state()


	emit_signal("inventory_changed")
	emit_signal("purchase_completed", item_id, price)
	return true


func get_revive_price(revive_count: int) -> int:
	var base_price := 500 * int(pow(2.0, float(maxi(0, revive_count - 1))))
	var discount_steps: int = inventory["revive_discount"]

codex/define-single-currency-system-for-game-exs2tg
	var discount_ratio := 1.0 - minf(0.3, 0.05 * float(discount_steps))
	return int(round(base_price * discount_ratio))


func get_coin_gain_multiplier() -> float:
	return 1.0 + float(inventory["coin_gain"]) * 0.15


func get_magnet_duration() -> int:
	return 8 + (inventory["magnet_level"] - 1) * 2


func get_shield_capacity() -> int:
	return inventory["shield_slot"]


func get_shop_summary() -> Dictionary:
	return {
		"avg_run_reward": "80",
		"shield_price": get_price("shield"),
		"slowmo_price": get_price("slowmo"),
		"magnet_price": get_price("magnet"),
		"ghost_price": get_price("ghost"),
		"revive_1": get_revive_price(1),
		"revive_2": get_revive_price(2),
		"revive_3": get_revive_price(3),
		"magnet_duration": get_magnet_duration(),
		"shield_capacity": get_shield_capacity(),
		"coin_gain_multiplier": get_coin_gain_multiplier()
	}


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


