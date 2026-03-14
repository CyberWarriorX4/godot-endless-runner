extends Node
class_name ShopSystem

signal skin_selected(skin_id: String)
signal skin_purchased(skin_id: String, cost: int)
signal purchase_failed(skin_id: String, reason: String)

const SAVE_PATH: String = "user://shop_system.cfg"

var _skins: Dictionary = {
	"default": {"display_name": "Default", "cost": 0, "color": Color(0.95, 0.95, 1.0), "unlocked_by_default": true},
	"sunset": {"display_name": "Sunset", "cost": 120, "color": Color(1.0, 0.45, 0.3), "unlocked_by_default": false},
	"neon": {"display_name": "Neon", "cost": 220, "color": Color(0.1, 1.0, 0.85), "unlocked_by_default": false},
	"royal": {"display_name": "Royal", "cost": 360, "color": Color(0.55, 0.4, 1.0), "unlocked_by_default": false},
	"midnight": {"display_name": "Midnight", "cost": 480, "color": Color(0.2, 0.24, 0.4), "unlocked_by_default": false},
	"gold": {"display_name": "Gold", "cost": 640, "color": Color(1.0, 0.84, 0.2), "unlocked_by_default": false},
}

var _unlocked_skins: Dictionary = {}
var _selected_skin: String = "default"

func _ready() -> void:
	_load_state()

func get_skins() -> Dictionary:
	return _skins.duplicate(true)

func get_skin_ids() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray(_skins.keys())
	ids.sort()
	if ids.has("default"):
		ids.remove_at(ids.find("default"))
		ids.insert(0, "default")
	return ids

func get_selected_skin() -> String:
	return _selected_skin

func get_skin_data(skin_id: String) -> Dictionary:
	return _skins.get(skin_id, {}).duplicate(true)

func is_skin_unlocked(skin_id: String) -> bool:
	return _unlocked_skins.has(skin_id)

func purchase_skin(skin_id: String) -> bool:
	var skin_data: Dictionary = _skins.get(skin_id, {})
	if skin_data.is_empty():
		purchase_failed.emit(skin_id, "Unknown skin")
		return false

	if is_skin_unlocked(skin_id):
		return select_skin(skin_id)

	var cost: int = int(skin_data.get("cost", 0))
	if not MonetizationManager.can_afford(cost):
		purchase_failed.emit(skin_id, "Not enough coins")
		return false

	if not MonetizationManager.spend_lifetime_coins(cost):
		purchase_failed.emit(skin_id, "Purchase failed")
		return false

	_unlocked_skins[skin_id] = true
	skin_purchased.emit(skin_id, cost)
	_save_state()
	return select_skin(skin_id)

func select_skin(skin_id: String) -> bool:
	if not is_skin_unlocked(skin_id):
		purchase_failed.emit(skin_id, "Skin is locked")
		return false
	_selected_skin = skin_id
	skin_selected.emit(skin_id)
	_save_state()
	return true

func get_skin_color(skin_id: String) -> Color:
	var skin_data: Dictionary = _skins.get(skin_id, _skins["default"])
	return skin_data.get("color", Color.WHITE) as Color

func _load_state() -> void:
	_unlocked_skins.clear()
	for skin_id: String in _skins.keys():
		var skin_data: Dictionary = _skins[skin_id]
		if bool(skin_data.get("unlocked_by_default", false)):
			_unlocked_skins[skin_id] = true

	var config: ConfigFile = ConfigFile.new()
	var load_result: int = config.load(SAVE_PATH)
	if load_result != OK:
		_selected_skin = "default"
		_save_state()
		return

	var loaded_unlocked: PackedStringArray = config.get_value("shop", "unlocked_skins", PackedStringArray(["default"]))
	for skin_id: String in loaded_unlocked:
		if _skins.has(skin_id):
			_unlocked_skins[skin_id] = true

	var loaded_selected: String = config.get_value("shop", "selected_skin", "default")
	_selected_skin = loaded_selected if _unlocked_skins.has(loaded_selected) else "default"

func _save_state() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("shop", "unlocked_skins", PackedStringArray(_unlocked_skins.keys()))
	config.set_value("shop", "selected_skin", _selected_skin)
	config.save(SAVE_PATH)
