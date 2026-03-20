extends Node

const INSTANT_USE_TAB := 0
const UPGRADE_TAB := 1
const UTILITY_TAB := 2

signal inventory_changed
signal purchase_completed(item_id: String, price: int)
signal purchase_failed(item_id: String, reason: String)

var inventory := {
	"shield": 0,
	"slowmo": 0,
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
		"description": "+1 block hit, stack sampai 2"
	},
	"slowmo": {
		"name": "Slow Motion",
		"tab": INSTANT_USE_TAB,
		"price": 300,
		"description": "Bantu reaksi singkat, tetap skill-based"
	},
	"ghost": {
		"name": "Ghost Mode",
		"tab": INSTANT_USE_TAB,
		"price": 900,
		"description": "Panic button premium, tembus obstacle sekejap"
	},
	"magnet_upgrade": {
		"name": "Magnet Upgrade",
		"tab": UPGRADE_TAB,
		"base_price": 2000,
		"max_level": 5,
		"description": "Lv1 8s → Lv5 15s, bantu farming coin"
	},
	"shield_slot": {
		"name": "Extra Shield Slot",
		"tab": UTILITY_TAB,
		"price": 1800,
		"max_level": 2,
		"description": "Tambah kapasitas shield sampai 2"
	},
	"revive_discount": {
		"name": "Revive Discount",
		"tab": UTILITY_TAB,
		"base_price": 2200,
		"max_level": 3,
		"description": "Potong biaya revive scaling"
	},
	"coin_gain": {
		"name": "+Coin Gain %",
		"tab": UTILITY_TAB,
		"base_price": 2600,
		"max_level": 4,
		"description": "Perbesar hasil farming untuk grind lebih cepat"
	}
}


func get_items_for_tab(tab_index: int) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for item_id: String in catalog.keys():
		var item: Dictionary = catalog[item_id].duplicate(true)
		if int(item.get("tab", -1)) != tab_index:
			continue
		item["id"] = item_id
		item["price"] = get_price(item_id)
		item["level"] = get_level(item_id)
		items.append(item)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["name"]) < String(b["name"]))
	return items


func get_price(item_id: String) -> int:
	match item_id:
		"magnet_upgrade":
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
		"shield", "slowmo", "ghost":
			return inventory[item_id]
		_:
			return 0


func get_max_level(item_id: String) -> int:
	return int(catalog.get(item_id, {}).get("max_level", 99))


func buy_item(item_id: String) -> bool:
	if not catalog.has(item_id):
		emit_signal("purchase_failed", item_id, "Item not found")
		return false

	if get_level(item_id) >= get_max_level(item_id) and item_id in ["magnet_upgrade", "shield_slot", "revive_discount", "coin_gain"]:
		emit_signal("purchase_failed", item_id, "Max level reached")
		return false

	var price := get_price(item_id)
	if not CurrencyManager.spend_coins(price):
		emit_signal("purchase_failed", item_id, "Not enough coin")
		return false

	match item_id:
		"shield", "slowmo", "ghost":
			inventory[item_id] += 1
		"magnet_upgrade":
			inventory["magnet_level"] += 1
		"shield_slot":
			inventory["shield_slot"] = mini(2, inventory["shield_slot"] + 1)
		"revive_discount":
			inventory["revive_discount"] += 1
		"coin_gain":
			inventory["coin_gain"] += 1

	emit_signal("inventory_changed")
	emit_signal("purchase_completed", item_id, price)
	return true


func get_revive_price(revive_count: int) -> int:
	var base_price := 500 * int(pow(2.0, float(maxi(0, revive_count - 1))))
	var discount_steps: int = inventory["revive_discount"]
	var discount_ratio := 1.0 - minf(0.3, 0.08 * float(discount_steps))
	return int(round(base_price * discount_ratio))


func get_shop_summary() -> Dictionary:
	return {
		"avg_run_reward": "50-120",
		"shield_price": get_price("shield"),
		"revive_1": get_revive_price(1),
		"revive_2": get_revive_price(2),
		"revive_3": get_revive_price(3),
		"magnet_duration": 8 + (inventory["magnet_level"] - 1) * 2
	}
