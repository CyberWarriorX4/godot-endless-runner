extends Node
class_name MonetizationManager

signal coins_changed(total: int)
signal skin_shop_opened

var run_coins: int = 0
var lifetime_coins: int = 0

func reset_run() -> void:
	run_coins = 0
	emit_signal("coins_changed", run_coins)

func add_coin(amount: int) -> void:
	run_coins += amount
	lifetime_coins += amount
	emit_signal("coins_changed", run_coins)

func open_skin_shop() -> void:
	emit_signal("skin_shop_opened")
