extends Node
class_name CurrencyManager

signal coins_changed(total: int)
signal lifetime_coins_changed(total: int)
signal skin_shop_opened

const SAVE_PATH: String = "user://monetization.cfg"

var run_coins: int = 0
var lifetime_coins: int = 0

func _ready() -> void:
	_load_state()

func reset_run() -> void:
	run_coins = 0
	coins_changed.emit(run_coins)

func add_coin(amount: int) -> void:
	if amount <= 0:
		return
	run_coins += amount
	lifetime_coins += amount
	coins_changed.emit(run_coins)
	lifetime_coins_changed.emit(lifetime_coins)
	_save_state()

func spend_lifetime_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	if lifetime_coins < amount:
		return false
	lifetime_coins -= amount
	lifetime_coins_changed.emit(lifetime_coins)
	_save_state()
	return true

func can_afford(amount: int) -> bool:
	return lifetime_coins >= max(amount, 0)

func open_skin_shop() -> void:
	skin_shop_opened.emit()

func _load_state() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	lifetime_coins = int(config.get_value("monetization", "lifetime_coins", 0))

func _save_state() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("monetization", "lifetime_coins", lifetime_coins)
	config.save(SAVE_PATH)
