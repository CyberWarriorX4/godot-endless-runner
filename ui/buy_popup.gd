extends Control
class_name BuyPopup

signal purchase_confirmed(item_id: String, quantity: int)
signal popup_closed

const OVERLAY_COLOR := Color(0.01, 0.02, 0.05, 0.76)
const PANEL_BG := Color(0.06, 0.08, 0.13, 0.98)
const PANEL_BORDER := Color(0.812, 0.529, 1.0, 1.0)
const PANEL_SUCCESS := Color(0.376, 0.941, 1.0, 1.0)
const ACCENT_CYAN := Color(0.376, 0.941, 1.0, 1.0)
const ACCENT_PURPLE := Color(0.812, 0.529, 1.0, 1.0)
const BODY_TEXT := Color(0.84, 0.89, 1.0, 0.97)
const MUTED_TEXT := Color(0.67, 0.75, 0.88, 0.92)
const SUCCESS_BG := Color(0.08, 0.13, 0.18, 1.0)

@onready var overlay: ColorRect = %Overlay
@onready var dialog_panel: PanelContainer = %DialogPanel
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var item_name_label: Label = %ItemNameLabel
@onready var description_label: Label = %DescriptionLabel
@onready var price_chip_panel: PanelContainer = %PriceChipPanel
@onready var price_chip_label: Label = %PriceChipLabel
@onready var highlight_panel: PanelContainer = %HighlightPanel
@onready var success_icon: Label = %SuccessIcon
@onready var success_title_label: Label = %SuccessTitleLabel
@onready var success_body_label: Label = %SuccessBodyLabel
@onready var success_tag_label: Label = %SuccessTagLabel
@onready var quantity_row: HBoxContainer = %QuantityRow
@onready var minus_button: Button = %MinusButton
@onready var quantity_label: Label = %QuantityLabel
@onready var plus_button: Button = %PlusButton
@onready var cancel_button: Button = %CancelButton
@onready var confirm_button: Button = %ConfirmButton
@onready var done_button: Button = %DoneButton
@onready var confirm_view: VBoxContainer = %ConfirmView
@onready var success_view: VBoxContainer = %SuccessView

var _pending_item_id := ""
var _current_tab_index := 0
var _quantity := 1


enum BORDER_COLOR_STATE {
	NORMAL,
	PRIMARY,
	SUCCESS,
}


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = OVERLAY_COLOR
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog_panel.custom_minimum_size = Vector2(620, 420)
	dialog_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dialog_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dialog_panel.add_theme_stylebox_override("panel", _create_panel_style(PANEL_BORDER, PANEL_BG))

	title_label.add_theme_color_override("font_color", Color.WHITE)
	title_label.add_theme_font_size_override("font_size", 30)
	subtitle_label.add_theme_color_override("font_color", MUTED_TEXT)
	item_name_label.add_theme_color_override("font_color", ACCENT_CYAN)
	item_name_label.add_theme_font_size_override("font_size", 28)
	description_label.add_theme_color_override("font_color", BODY_TEXT)
	description_label.add_theme_font_size_override("font_size", 17)
	price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(PANEL_BORDER, Color(0.13, 0.11, 0.21, 1.0)))
	price_chip_label.add_theme_color_override("font_color", Color.WHITE)
	price_chip_label.add_theme_font_size_override("font_size", 16)
	highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(ACCENT_PURPLE, Color(0.1, 0.1, 0.18, 1.0), 20, 2, Color(0.32, 0.16, 0.48, 0.35)))
	quantity_label.add_theme_color_override("font_color", Color.WHITE)
	quantity_label.add_theme_font_size_override("font_size", 18)

	success_icon.add_theme_color_override("font_color", Color.WHITE)
	success_icon.add_theme_font_size_override("font_size", 44)
	success_title_label.add_theme_color_override("font_color", PANEL_SUCCESS)
	success_title_label.add_theme_font_size_override("font_size", 30)
	success_body_label.add_theme_color_override("font_color", BODY_TEXT)
	success_body_label.add_theme_font_size_override("font_size", 17)
	success_tag_label.add_theme_color_override("font_color", Color(0.03, 0.09, 0.13, 1.0))
	success_tag_label.add_theme_font_size_override("font_size", 14)

	_style_button(minus_button, BORDER_COLOR_STATE.NORMAL)
	_style_button(plus_button, BORDER_COLOR_STATE.NORMAL)
	_style_button(cancel_button, BORDER_COLOR_STATE.NORMAL)
	_style_button(confirm_button, BORDER_COLOR_STATE.PRIMARY)
	_style_button(done_button, BORDER_COLOR_STATE.SUCCESS)

	if not confirm_button.pressed.is_connected(_on_confirm_pressed):
		confirm_button.pressed.connect(_on_confirm_pressed, CONNECT_DEFERRED)
	if not cancel_button.pressed.is_connected(_on_cancel_pressed):
		cancel_button.pressed.connect(_on_cancel_pressed)
	if not done_button.pressed.is_connected(_on_done_pressed):
		done_button.pressed.connect(_on_done_pressed)
	if not plus_button.pressed.is_connected(_on_plus_pressed):
		plus_button.pressed.connect(_on_plus_pressed)
	if not minus_button.pressed.is_connected(_on_minus_pressed):
		minus_button.pressed.connect(_on_minus_pressed)

	_reset_state()
	dialog_panel.visible = false


func open_popup(item_id: String, shop_tab_index: int = 0) -> void:
	if not is_inside_tree():
		await tree_entered

	_reset_state()
	_current_tab_index = shop_tab_index
	_set_item_data(item_id)
	_show_confirm_view()
	visible = true
	dialog_panel.visible = true
	confirm_button.grab_focus()


func open_for_item(item_id: String, shop_tab_index: int) -> void:
	await open_popup(item_id, shop_tab_index)


func show_purchase_success(item_id: String, price: int, quantity: int = 1) -> void:
	if not is_inside_tree():
		await tree_entered

	visible = true
	dialog_panel.visible = true
	_pending_item_id = item_id
	_populate_success_state(item_id, price, quantity)
	_show_success_view()
	done_button.grab_focus()


func show_top_up_success(package_id: String, total_amount: int, bonus_amount: int, price_label: String, package_title: String) -> void:
	if not is_inside_tree():
		await tree_entered

	_reset_state()
	visible = true
	dialog_panel.visible = true
	_pending_item_id = package_id
	_populate_top_up_success_state(package_id, total_amount, bonus_amount, price_label, package_title)
	_show_success_view()
	done_button.grab_focus()



func show_daily_reward_success(amount: int) -> void:
	if not is_inside_tree():
		await tree_entered

	_reset_state()
	visible = true
	dialog_panel.visible = true
	_pending_item_id = "daily_reward"
	title_label.text = "Daily Reward"
	subtitle_label.text = "Hadiah harian berhasil diklaim."
	item_name_label.text = "Daily Reward"
	description_label.text = "Login harian kamu memberi bonus coin tambahan."
	success_title_label.text = "Daily Reward Claimed"
	success_body_label.text = "Kamu mendapatkan +%d coin hari ini.\n\nCome back besok untuk klaim lagi." % amount
	success_tag_label.text = "STREAK BONUS"
	price_chip_label.text = "+%d COIN" % amount
	success_icon.text = "★"
	done_button.text = "Nice"
	highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(PANEL_SUCCESS, Color(0.07, 0.17, 0.2, 1.0), 20, 2, Color(0.08, 0.34, 0.42, 0.3)))
	price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(PANEL_SUCCESS, Color(0.07, 0.19, 0.23, 1.0)))
	_show_success_view()
	done_button.grab_focus()

func close_popup() -> void:
	if not visible and not dialog_panel.visible:
		return

	dialog_panel.visible = false
	visible = false
	_reset_state()
	popup_closed.emit()


func _reset_state() -> void:
	_pending_item_id = ""
	_quantity = 1
	title_label.text = "Confirm Purchase"
	subtitle_label.text = "Review the item before spending your coins."
	item_name_label.text = ""
	description_label.text = ""
	price_chip_label.text = ""
	success_title_label.text = "Purchase Complete"
	success_body_label.text = ""
	success_tag_label.text = ""
	success_icon.text = "✓"
	done_button.text = "Awesome"
	highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(ACCENT_PURPLE, Color(0.1, 0.1, 0.18, 1.0), 20, 2, Color(0.32, 0.16, 0.48, 0.35)))
	price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(PANEL_BORDER, Color(0.13, 0.11, 0.21, 1.0)))
	_update_quantity_display()
	_show_confirm_view()


func _set_item_data(item_id: String) -> void:
	var item_data: Dictionary = ShopSystem.get_item(item_id)
	if item_data.is_empty():
		return

	_pending_item_id = item_id
	var name: String = str(item_data.get("name", item_id))

	title_label.text = "Confirm Purchase"
	subtitle_label.text = "%s item • %s" % [_get_tab_name(_current_tab_index), _get_state_summary(item_id)]
	item_name_label.text = name
	_update_purchase_details()


func _update_purchase_details() -> void:
	if _pending_item_id.is_empty():
		return

	var item_data: Dictionary = ShopSystem.get_item(_pending_item_id)
	var desc: String = str(item_data.get("description", ""))
	var total_price := _get_total_price(_pending_item_id)
	var max_quantity := _get_max_quantity()
	var can_change_quantity := max_quantity > 1

	description_label.text = "%s\n\nQty: %d\nTotal: %d coin" % [desc, _quantity, total_price]
	price_chip_label.text = "%d COIN" % total_price
	quantity_row.visible = can_change_quantity
	plus_button.disabled = _quantity >= max_quantity
	minus_button.disabled = _quantity <= 1
	confirm_button.disabled = total_price <= 0
	_update_quantity_display()


func _populate_success_state(item_id: String, price: int, quantity: int) -> void:
	var item_data: Dictionary = ShopSystem.get_item(item_id)
	var item_name := str(item_data.get("name", item_id.capitalize()))
	var item_desc := str(item_data.get("description", ""))
	var highlight_text := _get_success_highlight(item_id)
	var level := ShopSystem.get_level(item_id)
	var item_type := ShopSystem.get_item_type(item_id)

	success_title_label.text = "%s Activated" % _get_tab_name(_current_tab_index)
	success_body_label.text = "%s berhasil dibeli.\n\n%s\n\nSpent: %d coin" % [item_name, item_desc, price]
	success_tag_label.text = highlight_text
	price_chip_label.text = "%d COIN" % price
	item_name_label.text = item_name if quantity <= 1 else "%s x%d" % [item_name, quantity]
	description_label.text = item_desc
	subtitle_label.text = "Your purchase is ready to use."

	if quantity > 1:
		match item_type:
			"upgrade":
				success_body_label.text = "%s\n\nUpgraded +%d levels\nNow Level %d\n\nSpent: %d coin" % [item_name, quantity, level, price]
			"instant":
				success_body_label.text = "%s\n\nUsed %d items\nCurrent stock %d\n\nSpent: %d coin" % [item_desc, quantity, level, price]
			"utility":
				success_body_label.text = "%s\n\nUnlocked successfully\nCurrent level %d\n\nSpent: %d coin" % [item_desc, level, price]

	match _current_tab_index:
		ShopSystem.INSTANT_USE_TAB:
			highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(ACCENT_CYAN, SUCCESS_BG, 20, 2, Color(0.1, 0.34, 0.44, 0.3)))
			price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(ACCENT_CYAN, Color(0.08, 0.19, 0.24, 1.0)))
		ShopSystem.UPGRADE_TAB:
			highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(ACCENT_PURPLE, SUCCESS_BG, 20, 2, Color(0.32, 0.16, 0.48, 0.35)))
			price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(ACCENT_PURPLE, Color(0.16, 0.1, 0.23, 1.0)))
		ShopSystem.UTILITY_TAB:
			highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(PANEL_SUCCESS, SUCCESS_BG, 20, 2, Color(0.18, 0.34, 0.46, 0.34)))
			price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(PANEL_SUCCESS, Color(0.08, 0.16, 0.21, 1.0)))
		_:
			highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(PANEL_BORDER, SUCCESS_BG, 20, 2, Color(0.18, 0.2, 0.34, 0.3)))
			price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(PANEL_BORDER, Color(0.13, 0.11, 0.21, 1.0)))


func _populate_top_up_success_state(package_id: String, total_amount: int, bonus_amount: int, price_label: String, package_title: String) -> void:
	var package_data := CurrencyManager.get_package_by_id(package_id)
	var title := package_title if not package_title.is_empty() else str(package_data.get("title", package_id))
	var base_amount := maxi(0, total_amount - bonus_amount)
	var package_tag := str(package_data.get("tag", "Top Up Success"))
	var body_lines := [
		"Coins sudah masuk ke balance kamu.",
		"",
		"Base coin: +%d" % base_amount,
	]

	if bonus_amount > 0:
		body_lines.append("Bonus first top-up: +%d" % bonus_amount)

	body_lines.append("Total diterima: +%d coin" % total_amount)
	body_lines.append("")
	body_lines.append("Siap dipakai untuk beli item shop favorit kamu.")

	title_label.text = "Top-Up Success"
	subtitle_label.text = "Pembelian coin package berhasil diproses."
	item_name_label.text = title
	description_label.text = "Top up berhasil dan coin langsung ditambahkan ke akun."
	success_title_label.text = "Coin Added Successfully"
	success_body_label.text = "\n".join(body_lines)
	success_tag_label.text = package_tag.to_upper()
	price_chip_label.text = price_label if not price_label.is_empty() else "+%d COIN" % total_amount
	success_icon.text = "◆"
	done_button.text = "Claimed"
	highlight_panel.add_theme_stylebox_override("panel", _create_panel_style(ACCENT_CYAN, Color(0.07, 0.16, 0.2, 1.0), 20, 2, Color(0.08, 0.34, 0.42, 0.28)))
	price_chip_panel.add_theme_stylebox_override("panel", _create_chip_style(ACCENT_CYAN, Color(0.07, 0.18, 0.24, 1.0)))


func _get_success_highlight(item_id: String) -> String:
	var level := ShopSystem.get_level(item_id)
	var max_level := ShopSystem.get_max_level(item_id)
	if _current_tab_index == ShopSystem.UPGRADE_TAB or _current_tab_index == ShopSystem.UTILITY_TAB:
		if max_level < 99:
			return "LEVEL %d / %d" % [level, max_level]
		return "LEVEL %d" % level
	return "STOCK %d" % level


func _get_state_summary(item_id: String) -> String:
	var level := ShopSystem.get_level(item_id)
	var max_level := ShopSystem.get_max_level(item_id)
	if _current_tab_index == ShopSystem.INSTANT_USE_TAB:
		return "Stock after buy: %d" % (level + _quantity)
	if max_level < 99:
		return "Current level %d/%d" % [level, max_level]
	return "Current level %d" % level


func _get_tab_name(tab_index: int) -> String:
	match tab_index:
		ShopSystem.INSTANT_USE_TAB:
			return "Instant Use"
		ShopSystem.UPGRADE_TAB:
			return "Upgrade"
		ShopSystem.UTILITY_TAB:
			return "Utility"
		_:
			return "Shop"


func _update_quantity_display() -> void:
	quantity_label.text = str(_quantity)
	subtitle_label.text = "%s item • %s" % [_get_tab_name(_current_tab_index), _get_state_summary(_pending_item_id)]


func _on_plus_pressed() -> void:
	_quantity = mini(_quantity + 1, _get_max_quantity())
	_update_purchase_details()


func _on_minus_pressed() -> void:
	_quantity = maxi(_quantity - 1, 1)
	_update_purchase_details()


func _get_total_price(item_id: String) -> int:
	var price := ShopSystem.get_price(item_id)
	return price * _quantity


func _get_max_quantity() -> int:
	if _pending_item_id.is_empty():
		return 1

	var item_type := ShopSystem.get_item_type(_pending_item_id)
	match item_type:
		"upgrade":
			return maxi(1, ShopSystem.get_max_level(_pending_item_id) - ShopSystem.get_level(_pending_item_id))
		"instant":
			return 99
		"utility":
			return 1
		_:
			return 1


func _show_confirm_view() -> void:
	confirm_view.visible = true
	success_view.visible = false
	success_icon.visible = false


func _show_success_view() -> void:
	confirm_view.visible = false
	success_view.visible = true
	success_icon.visible = true


func _on_confirm_pressed() -> void:
	if _pending_item_id.is_empty():
		push_error("NO ITEM ID")
		return
	purchase_confirmed.emit(_pending_item_id, _quantity)


func _on_cancel_pressed() -> void:
	close_popup()


func _on_done_pressed() -> void:
	close_popup()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and visible:
		accept_event()
		close_popup()


func _create_panel_style(border_color: Color, bg_color: Color, radius: int = 24, border_width: int = 2, shadow_color: Color = Color(0.19, 0.11, 0.35, 0.45)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.shadow_color = shadow_color
	style.shadow_size = 12
	style.content_margin_left = 6
	style.content_margin_top = 6
	style.content_margin_right = 6
	style.content_margin_bottom = 6
	return style


func _create_chip_style(border_color: Color, bg_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 14
	style.content_margin_top = 8
	style.content_margin_right = 14
	style.content_margin_bottom = 8
	return style


func _style_button(button: Button, state: BORDER_COLOR_STATE) -> void:
	var border_color := PANEL_BORDER
	var bg_color := Color(0.1, 0.12, 0.18, 1.0)
	var hover_color := Color(0.13, 0.15, 0.23, 1.0)
	match state:
		BORDER_COLOR_STATE.NORMAL:
			border_color = Color(0.42, 0.49, 0.63, 0.95)
			bg_color = Color(0.09, 0.11, 0.16, 1.0)
			hover_color = Color(0.13, 0.15, 0.21, 1.0)
		BORDER_COLOR_STATE.PRIMARY:
			border_color = ACCENT_PURPLE
			bg_color = Color(0.16, 0.11, 0.23, 1.0)
			hover_color = Color(0.2, 0.14, 0.28, 1.0)
		BORDER_COLOR_STATE.SUCCESS:
			border_color = PANEL_SUCCESS
			bg_color = Color(0.08, 0.17, 0.22, 1.0)
			hover_color = Color(0.1, 0.22, 0.28, 1.0)

	button.add_theme_stylebox_override("normal", _create_panel_style(border_color, bg_color, 16, 2, Color(0.08, 0.12, 0.2, 0.25)))
	button.add_theme_stylebox_override("hover", _create_panel_style(border_color, hover_color, 16, 2, Color(0.14, 0.2, 0.32, 0.3)))
	button.add_theme_stylebox_override("pressed", _create_panel_style(border_color, bg_color.darkened(0.1), 16, 2, Color(0.08, 0.12, 0.2, 0.2)))
	button.add_theme_color_override("font_color", Color.WHITE)
