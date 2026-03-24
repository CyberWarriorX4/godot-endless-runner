extends Control

const CURRENCY_TAB := 3
const ACCENT_CYAN := Color(0.376, 0.941, 1.0, 1.0)
const ACCENT_PURPLE := Color(0.812, 0.529, 1.0, 1.0)
const CARD_BG := Color(0.082, 0.102, 0.149, 0.94)
const CARD_BG_HOVER := Color(0.11, 0.133, 0.192, 0.98)
const BORDER_NORMAL := Color(0.212, 0.278, 0.416, 0.95)
const BORDER_GLOW := Color(0.376, 0.941, 1.0, 1.0)
const TAG_BEST := Color(1.0, 0.8, 0.2, 1.0)
const TAG_HOT := Color(1.0, 0.3, 0.3, 1.0)
const TAG_NEW := Color(0.3, 0.7, 1.0, 1.0)
const BUY_POPUP_SCENE := preload("res://ui/buy_popup.tscn")

@onready var balance_label: Label = %BalanceLabel
@onready var daily_button: Button = %DailyButton
@onready var top_up_list: VBoxContainer = %TopUpList
@onready var tabs: TabBar = %Tabs
@onready var item_list: GridContainer = %ItemGrid
@onready var content_container: TabContainer = %ContentContainer
@onready var items_page: ScrollContainer = %ItemsPage
@onready var top_up_page: ScrollContainer = %TopUpPage
@onready var close_button: Button = %CloseButton

var pending_purchase_id: String = ""
var _buy_popup = null


func _ready() -> void:
	_style_static_ui()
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
	_ensure_buy_popup()
	_setup_interactive_button(close_button)
	_setup_interactive_button(daily_button)
	_refresh_view()


func _exit_tree() -> void:
	if CurrencyManager.coins_changed.is_connected(_refresh_view):
		CurrencyManager.coins_changed.disconnect(_refresh_view)
	if CurrencyManager.daily_reward_claimed.is_connected(_on_daily_reward_claimed):
		CurrencyManager.daily_reward_claimed.disconnect(_on_daily_reward_claimed)
	if CurrencyManager.top_up_completed.is_connected(_on_top_up_completed):
		CurrencyManager.top_up_completed.disconnect(_on_top_up_completed)
	if ShopSystem.purchase_completed.is_connected(_on_purchase_completed):
		ShopSystem.purchase_completed.disconnect(_on_purchase_completed)
	if ShopSystem.purchase_failed.is_connected(_on_purchase_failed):
		ShopSystem.purchase_failed.disconnect(_on_purchase_failed)
	if ShopSystem.inventory_changed.is_connected(_refresh_view):
		ShopSystem.inventory_changed.disconnect(_refresh_view)


func _style_static_ui() -> void:
	var title_label := get_node("MainPanel/InnerMargin/Content/Header/Title") as Label
	var background := $Background as ColorRect
	background.color = Color("0d0f15")
	title_label.add_theme_color_override("font_color", ACCENT_CYAN)
	balance_label.add_theme_color_override("font_color", ACCENT_PURPLE)

	var reward_panel := get_node("MainPanel/InnerMargin/Content/BottomRow/DailyRewardPanel") as PanelContainer
	reward_panel.add_theme_stylebox_override("panel", _create_panel_style(ACCENT_PURPLE, CARD_BG_HOVER, 18, 2, Color(0.51, 0.18, 0.72, 0.35)))

	var tabs_style := _create_panel_style(ACCENT_CYAN, Color(0.08, 0.1, 0.15, 1.0), 16, 1)
	tabs.add_theme_stylebox_override("tab_unselected", tabs_style)
	tabs.add_theme_stylebox_override("tab_selected", _create_panel_style(ACCENT_PURPLE, Color(0.14, 0.09, 0.2, 1.0), 16, 2, Color(0.4, 0.18, 0.65, 0.4)))
	tabs.add_theme_stylebox_override("tab_hovered", _create_panel_style(ACCENT_CYAN, Color(0.12, 0.15, 0.21, 1.0), 16, 1))
	tabs.add_theme_color_override("font_selected_color", Color.WHITE)
	tabs.add_theme_color_override("font_hovered_color", ACCENT_CYAN)
	tabs.add_theme_color_override("font_unselected_color", Color(0.66, 0.74, 0.88, 0.92))


func _build_top_up_buttons() -> void:
	for child in top_up_list.get_children():
		child.queue_free()

	for package_data in CurrencyManager.get_coin_packages():
		var card := _create_top_up_card(package_data)
		top_up_list.add_child(card)


func _build_package_text(package_data: Dictionary) -> String:
	var text := "%s — %s coin — %s" % [
		str(package_data.get("title", "PACK")),
		str(package_data.get("final_amount", package_data.get("coin_amount", 0))),
		str(package_data.get("price_label", "")),
	]
	if bool(package_data.get("first_purchase_bonus", false)):
		text += " (+100% first top-up)"
	elif str(package_data.get("tag", "")) != "":
		text += " — %s" % str(package_data.get("tag", ""))
	return text


func _refresh_view(_value: Variant = null) -> void:
	balance_label.text = "COIN: %d" % CurrencyManager.get_balance()
	if CurrencyManager.can_claim_daily_reward():
		daily_button.text = "Claim Daily +%d" % CurrencyManager.DAILY_REWARD_AMOUNT
	else:
		daily_button.text = "Daily ready in %s" % _format_seconds(CurrencyManager.get_daily_reward_remaining_seconds())
	daily_button.disabled = not CurrencyManager.can_claim_daily_reward()
	_build_top_up_buttons()
	_rebuild_items()
	_on_tab_changed(tabs.current_tab)


func _rebuild_items() -> void:
	for child in item_list.get_children():
		child.queue_free()

	var current_tab := tabs.current_tab
	if current_tab == CURRENCY_TAB:
		return

	for item: Dictionary in ShopSystem.get_items_for_tab(current_tab):
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0, 240)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _create_panel_style(BORDER_NORMAL, CARD_BG, 22, 2, Color(0.08, 0.16, 0.27, 0.25)))

		var content_margin := MarginContainer.new()
		content_margin.add_theme_constant_override("margin_left", 16)
		content_margin.add_theme_constant_override("margin_top", 16)
		content_margin.add_theme_constant_override("margin_right", 16)
		content_margin.add_theme_constant_override("margin_bottom", 16)
		card.add_child(content_margin)

		var column := VBoxContainer.new()
		column.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 10)
		content_margin.add_child(column)

		var name_label := Label.new()
		name_label.text = str(item["name"])
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.add_theme_font_size_override("font_size", 22)
		name_label.add_theme_color_override("font_color", Color.WHITE)
		column.add_child(name_label)

		var description_label := Label.new()
		description_label.text = "%s\nLevel/Stock: %d%s" % [
			str(item["description"]),
			int(item["level"]),
			("/%d" % int(item["max_level"])) if int(item["max_level"]) < 99 else "",
		]
		description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		description_label.add_theme_color_override("font_color", Color(0.73, 0.8, 0.92, 0.92))
		column.add_child(description_label)

		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(spacer)

		var footer_row := HBoxContainer.new()
		footer_row.add_theme_constant_override("separation", 10)
		column.add_child(footer_row)

		var price_label := Label.new()
		price_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		price_label.text = "%d COIN" % int(item["price"])
		price_label.add_theme_font_size_override("font_size", 20)
		price_label.add_theme_color_override("font_color", ACCENT_CYAN)
		footer_row.add_child(price_label)

		var tag_label := Label.new()
		tag_label.visible = false
		tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag_label.custom_minimum_size = Vector2(110, 30)
		tag_label.add_theme_font_size_override("font_size", 12)
		footer_row.add_child(tag_label)

		var buy_button := Button.new()
		buy_button.text = "Buy"
		buy_button.custom_minimum_size = Vector2(0, 44)
		buy_button.disabled = int(item["level"]) >= ShopSystem.get_max_level(str(item["id"])) and current_tab != ShopSystem.INSTANT_USE_TAB
		buy_button.pressed.connect(_on_buy_pressed.bind(str(item["id"])))
		column.add_child(buy_button)

		_apply_item_tag(card, tag_label, item)
		_setup_interactive_card(card)
		_setup_interactive_button(buy_button)
		item_list.add_child(card)


func _apply_item_tag(card: PanelContainer, tag_label: Label, item: Dictionary) -> void:
	var tag_value := str(item.get("tag", _get_default_item_tag(str(item.get("id", "")))))
	match tag_value:
		"best":
			tag_label.text = "BEST VALUE"
			tag_label.modulate = TAG_BEST
			tag_label.visible = true
			card.scale = Vector2(1.05, 1.05)
			card.add_theme_stylebox_override("panel", _create_panel_style(TAG_BEST, CARD_BG_HOVER, 22, 2, Color(0.75, 0.55, 0.14, 0.35)))
		"hot":
			tag_label.text = "HOT"
			tag_label.modulate = TAG_HOT
			tag_label.visible = true
			card.add_theme_stylebox_override("panel", _create_panel_style(TAG_HOT, CARD_BG, 22, 2, Color(0.62, 0.12, 0.12, 0.28)))
		"new":
			tag_label.text = "NEW"
			tag_label.modulate = TAG_NEW
			tag_label.visible = true
			card.add_theme_stylebox_override("panel", _create_panel_style(TAG_NEW, CARD_BG, 22, 2, Color(0.08, 0.29, 0.51, 0.24)))


func _get_default_item_tag(item_id: String) -> String:
	match item_id:
		"ghost":
			return "hot"
		"magnet_upgrade":
			return "best"
		"coin_gain":
			return "new"
		_:
			return ""


func _create_top_up_card(package_data: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 210)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var tag_value := _normalize_package_tag(package_data)
	var border_color := BORDER_NORMAL
	var shadow_color := Color(0.08, 0.16, 0.27, 0.25)
	if tag_value == "best":
		border_color = TAG_BEST
		shadow_color = Color(0.82, 0.68, 0.18, 0.35)
		card.scale = Vector2(1.03, 1.03)
	elif tag_value == "hot":
		border_color = TAG_HOT
		shadow_color = Color(0.62, 0.14, 0.14, 0.28)
	elif tag_value == "new":
		border_color = TAG_NEW
		shadow_color = Color(0.11, 0.31, 0.52, 0.25)
	card.add_theme_stylebox_override("panel", _create_panel_style(border_color, CARD_BG, 22, 2, shadow_color))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	var title := Label.new()
	title.text = str(package_data.get("title", "PACK"))
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color.WHITE)
	column.add_child(title)

	var coin_amount := Label.new()
	coin_amount.text = "+%s COIN" % str(package_data.get("final_amount", package_data.get("coin_amount", 0)))
	coin_amount.add_theme_font_size_override("font_size", 26)
	coin_amount.add_theme_color_override("font_color", ACCENT_CYAN)
	column.add_child(coin_amount)

	var price := Label.new()
	price.text = str(package_data.get("price_label", ""))
	price.add_theme_font_size_override("font_size", 18)
	price.add_theme_color_override("font_color", Color(0.85, 0.82, 1.0, 0.96))
	column.add_child(price)

	var bonus_label := Label.new()
	bonus_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bonus_label.add_theme_color_override("font_color", _get_tag_color(tag_value if tag_value != "" else "new"))
	bonus_label.text = _build_top_up_bonus_text(package_data, tag_value)
	column.add_child(bonus_label)

	var buy_button := Button.new()
	buy_button.custom_minimum_size = Vector2(0, 46)
	buy_button.text = "Buy"
	buy_button.pressed.connect(_on_top_up_pressed.bind(str(package_data["id"])))
	column.add_child(buy_button)

	_setup_interactive_card(card)
	_setup_interactive_button(buy_button)
	return card


func _normalize_package_tag(package_data: Dictionary) -> String:
	var raw_tag := str(package_data.get("tag", "")).to_lower()
	if raw_tag.contains("best"):
		return "best"
	if raw_tag.contains("hot") or raw_tag.contains("deal"):
		return "hot"
	if raw_tag.contains("new") or raw_tag.contains("starter"):
		return "new"
	return ""


func _build_top_up_bonus_text(package_data: Dictionary, tag_value: String) -> String:
	if bool(package_data.get("first_purchase_bonus", false)):
		return "BONUS: +100% first top-up"
	if tag_value == "best":
		return "BEST VALUE"
	if tag_value == "hot":
		return "HOT DEAL"
	if tag_value == "new":
		return "NEW PICK"
	return _build_package_text(package_data)


func _get_tag_color(tag_value: String) -> Color:
	match tag_value:
		"best":
			return TAG_BEST
		"hot":
			return TAG_HOT
		"new":
			return TAG_NEW
		_:
			return ACCENT_CYAN


func _create_panel_style(border_color: Color, bg_color: Color, radius: int = 18, border_width: int = 1, shadow_color: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.shadow_color = shadow_color
	style.shadow_size = 10
	style.content_margin_left = 4
	style.content_margin_top = 4
	style.content_margin_right = 4
	style.content_margin_bottom = 4
	return style


func _setup_interactive_card(card: Control) -> void:
	card.pivot_offset = card.custom_minimum_size * 0.5
	card.set_meta("base_scale", card.scale)
	card.mouse_entered.connect(_animate_scale.bind(card, card.scale, card.scale * 1.05))
	card.mouse_exited.connect(_animate_scale.bind(card, card.scale, card.get_meta("base_scale") as Vector2))


func _setup_interactive_button(button: Button) -> void:
	button.pivot_offset = button.custom_minimum_size * 0.5
	button.add_theme_stylebox_override("normal", _create_panel_style(BORDER_GLOW, Color(0.09, 0.13, 0.2, 1.0), 14, 1, Color(0.12, 0.38, 0.5, 0.3)))
	button.add_theme_stylebox_override("hover", _create_panel_style(ACCENT_PURPLE, Color(0.13, 0.11, 0.23, 1.0), 14, 2, Color(0.3, 0.12, 0.52, 0.35)))
	button.add_theme_stylebox_override("pressed", _create_panel_style(ACCENT_CYAN, Color(0.07, 0.1, 0.18, 1.0), 14, 2, Color(0.1, 0.32, 0.46, 0.25)))
	button.add_theme_color_override("font_color", Color.WHITE)
	button.mouse_entered.connect(_animate_scale.bind(button, button.scale, Vector2.ONE * 1.05))
	button.mouse_exited.connect(_animate_scale.bind(button, button.scale, Vector2.ONE))
	button.button_down.connect(_animate_scale.bind(button, button.scale, Vector2.ONE * 0.97))
	button.button_up.connect(_on_interactive_button_released.bind(button))


func _animate_scale(target: Control, _from_scale: Vector2, to_scale: Vector2) -> void:
	if not is_instance_valid(target):
		return
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(target, "scale", to_scale, 0.14)


func _on_interactive_button_released(button: Button) -> void:
	var target_scale := Vector2.ONE * 1.05 if _is_pointer_over_control(button) else Vector2.ONE
	_animate_scale(button, button.scale, target_scale)


func _is_pointer_over_control(control: Control) -> bool:
	if control == null or not is_instance_valid(control) or not control.is_inside_tree():
		return false

	var viewport := control.get_viewport()
	if viewport == null:
		return false

	return control.get_global_rect().has_point(viewport.get_mouse_position())


func _format_seconds(total_seconds: int) -> String:
	var minutes := total_seconds / 60
	var seconds := total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func _on_tab_changed(tab: int) -> void:
	var show_currency := tab == CURRENCY_TAB
	content_container.current_tab = 1 if show_currency else 0
	items_page.visible = not show_currency
	top_up_page.visible = show_currency
	if not show_currency:
		_rebuild_items()


func _on_buy_pressed(item_id: String) -> void:
	pending_purchase_id = item_id
	_ensure_buy_popup()
	await get_tree().process_frame
	_buy_popup.open_for_item(item_id, tabs.current_tab)


func _on_top_up_pressed(package_id: String) -> void:
	var result: Dictionary = CurrencyManager.purchase_coin_package(package_id)
	if not bool(result.get("success", false)):
		_show_notice("Purchase Failed", str(result.get("message", "Error")))


func _ensure_buy_popup() -> void:
	if is_instance_valid(_buy_popup):
		return

	_buy_popup = BUY_POPUP_SCENE.instantiate()
	var popup_host := _get_popup_host()
	popup_host.add_child(_buy_popup)
	if not _buy_popup.purchase_confirmed.is_connected(_on_buy_popup_purchase_confirmed):
		_buy_popup.purchase_confirmed.connect(_on_buy_popup_purchase_confirmed)
	if not _buy_popup.popup_closed.is_connected(_on_buy_popup_closed):
		_buy_popup.popup_closed.connect(_on_buy_popup_closed)


func _get_popup_host() -> Node:
	var node: Node = self
	while node != null:
		if node is CanvasLayer:
			return node
		node = node.get_parent()
	return self


func _show_notice(title: String, description: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = title
	dialog.dialog_text = description
	dialog.unresizable = true
	add_child(dialog)
	dialog.popup_centered_clamped(Vector2i(420, 180), 0.6)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.close_requested.connect(dialog.queue_free)


func _clear_pending_purchase() -> void:
	pending_purchase_id = ""


func _on_buy_popup_purchase_confirmed(item_id: String, quantity: int) -> void:
	print("BUY CONFIRMED:", item_id, quantity)
	ShopSystem.buy_item_bulk(item_id, quantity)
	await get_tree().process_frame
	_refresh_view()


func _on_buy_popup_closed() -> void:
	_clear_pending_purchase()


func _on_top_up_completed(package_id: String, total_amount: int, bonus_amount: int) -> void:
	var package_data := CurrencyManager.get_package_by_id(package_id)
	_ensure_buy_popup()
	_buy_popup.show_top_up_success(
		package_id,
		total_amount,
		bonus_amount,
		str(package_data.get("price_label", "")),
		str(package_data.get("title", package_id))
	)
	_refresh_view()


func _on_daily_reward_claimed(amount: int) -> void:
	_ensure_buy_popup()
	_buy_popup.show_daily_reward_success(amount)
	_refresh_view()


func _on_purchase_completed(item_id: String, _price: int, quantity: int) -> void:
	_ensure_buy_popup()
	_buy_popup.show_purchase_success(item_id, _price, quantity)
	_refresh_view()
	_clear_pending_purchase()


func _on_purchase_failed(_item_id: String, reason: String) -> void:
	_show_notice("Failed", reason)
	_clear_pending_purchase()


func _on_DailyButton_pressed() -> void:
	if not CurrencyManager.claim_daily_reward():
		_show_notice("Daily Reward", "Belum bisa claim. Coba lagi dalam %s." % _format_seconds(CurrencyManager.get_daily_reward_remaining_seconds()))


func _on_close_pressed() -> void:
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")
