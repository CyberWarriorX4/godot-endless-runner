extends Control

@onready var balance_label: Label = %BalanceLabel
@onready var economy_label: Label = %EconomyLabel
@onready var message_label: Label = %MessageLabel
@onready var daily_button: Button = %DailyButton
@onready var top_up_list: VBoxContainer = %TopUpList
@onready var tabs: TabBar = %ShopTabs
@onready var item_list: VBoxContainer = %ItemList


func _ready() -> void:
	_build_top_up_buttons()
	if not tabs.tab_changed.is_connected(_on_tab_changed):
		tabs.tab_changed.connect(_on_tab_changed)
	if not CurrencyManager.coins_changed.is_connected(_refresh_view):
		CurrencyManager.coins_changed.connect(_refresh_view)
	if not CurrencyManager.daily_reward_claimed.is_connected(_on_daily_reward_claimed):
		CurrencyManager.daily_reward_claimed.connect(_on_daily_reward_claimed)
	if not CurrencyManager.top_up_completed.is_connected(_on_top_up_completed):
		CurrencyManager.top_up_completed.connect(_on_top_up_completed)
	if not ShopSystem.purchase_completed.is_connected(_on_purchase_completed):
		ShopSystem.purchase_completed.connect(_on_purchase_completed)
	if not ShopSystem.purchase_failed.is_connected(_on_purchase_failed):
		ShopSystem.purchase_failed.connect(_on_purchase_failed)
	if not ShopSystem.inventory_changed.is_connected(_refresh_view):
		ShopSystem.inventory_changed.connect(_refresh_view)
	_refresh_view()


func _build_top_up_buttons() -> void:
	for child in top_up_list.get_children():
		child.queue_free()

	for package_data in CurrencyManager.get_coin_packages():
		var button := Button.new()
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 54)
		button.text = _build_package_text(package_data)
		button.pressed.connect(_on_top_up_pressed.bind(String(package_data["id"])))
		top_up_list.add_child(button)


func _build_package_text(package_data: Dictionary) -> String:
	var text := "%s — %s coin — %s" % [
		String(package_data.get("title", "PACK")),
		String(package_data.get("final_amount", package_data.get("coin_amount", 0))),
		String(package_data.get("price_label", "")),
	]
	if bool(package_data.get("first_purchase_bonus", false)):
		text += " (+100% first top-up)"
	elif String(package_data.get("tag", "")) != "":
		text += " — %s" % String(package_data.get("tag", ""))
	return text


func _refresh_view(_value: Variant = null) -> void:
	balance_label.text = "COIN: %d" % CurrencyManager.get_balance()
	var summary: Dictionary = ShopSystem.get_shop_summary()
	economy_label.text = "Run avg %d coin | Shield %d | Revive %d/%d/%d | Magnet %ss" % [
		int(summary["avg_run_reward"]),
		int(summary["shield_price"]),
		int(summary["revive_1"]),
		int(summary["revive_2"]),
		int(summary["revive_3"]),
		int(summary["magnet_duration"]),
	]
	if CurrencyManager.can_claim_daily_reward():
		daily_button.text = "Claim Daily +%d" % CurrencyManager.DAILY_REWARD_AMOUNT
	else:
		daily_button.text = "Daily ready in %s" % _format_seconds(CurrencyManager.get_daily_reward_remaining_seconds())
	daily_button.disabled = not CurrencyManager.can_claim_daily_reward()
	_build_top_up_buttons()
	_rebuild_items()


func _rebuild_items() -> void:
	for child in item_list.get_children():
		child.queue_free()

	var current_tab := tabs.current_tab
	for item: Dictionary in ShopSystem.get_items_for_tab(current_tab):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 10)
		card.add_child(margin)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 12)
		margin.add_child(row)

		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = "%s\n%s\nPrice: %d coin | Level/Stock: %d" % [
			String(item["name"]),
			String(item["description"]),
			int(item["price"]),
			int(item["level"]),
		]
		if int(item["max_level"]) < 99:
			label.text += "/%d" % int(item["max_level"])
		row.add_child(label)

		var buy_button := Button.new()
		buy_button.text = "Buy"
		buy_button.custom_minimum_size = Vector2(96, 42)
		buy_button.disabled = int(item["level"]) >= ShopSystem.get_max_level(String(item["id"])) and current_tab != ShopSystem.INSTANT_USE_TAB
		buy_button.pressed.connect(_on_buy_pressed.bind(String(item["id"])))
		row.add_child(buy_button)

		item_list.add_child(card)


func _format_seconds(total_seconds: int) -> String:
	var minutes := total_seconds / 60
	var seconds := total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func _on_tab_changed(_tab: int) -> void:
	_rebuild_items()


func _on_buy_pressed(item_id: String) -> void:
	ShopSystem.buy_item(item_id)


func _on_top_up_pressed(package_id: String) -> void:
	var result: Dictionary = CurrencyManager.purchase_coin_package(package_id)
	if not bool(result.get("success", false)):
		message_label.text = String(result.get("message", "Top-up failed"))


func _on_top_up_completed(package_id: String, total_amount: int, bonus_amount: int) -> void:
	var purchase_text := "Bought %s: +%d coin" % [package_id, total_amount]
	if bonus_amount > 0:
		purchase_text += " (first top-up bonus +%d)" % bonus_amount
	message_label.text = purchase_text
	_refresh_view()


func _on_daily_reward_claimed(amount: int) -> void:
	message_label.text = "Daily reward claimed: +%d coin" % amount
	_refresh_view()


func _on_purchase_completed(item_id: String, price: int) -> void:
	message_label.text = "Bought %s for %d coin" % [item_id.capitalize(), price]
	_refresh_view()


func _on_purchase_failed(_item_id: String, reason: String) -> void:
	message_label.text = "%s\nNot enough coin? Top-up tersedia." % reason


func _on_DailyButton_pressed() -> void:
	CurrencyManager.claim_daily_reward()
