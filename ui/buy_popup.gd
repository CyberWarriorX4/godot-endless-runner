extends Control
class_name BuyPopup

signal purchase_confirmed(item_id: String)
signal popup_closed

const TAB_TITLES := ["Instant Use", "Currency", "Upgrade", "Utility"]
const TAB_INDEX_BY_SHOP := {
	ShopSystem.INSTANT_USE_TAB: 0,
	3: 1,
	ShopSystem.UPGRADE_TAB: 2,
	ShopSystem.UTILITY_TAB: 3,
}
const SHOP_TAB_BY_POPUP := {
	0: ShopSystem.INSTANT_USE_TAB,
	1: 3,
	2: ShopSystem.UPGRADE_TAB,
	3: ShopSystem.UTILITY_TAB,
}
const OVERLAY_COLOR := Color(0.01, 0.02, 0.05, 0.76)
const PANEL_BG := Color(0.06, 0.08, 0.13, 0.98)
const PANEL_BORDER := Color(0.812, 0.529, 1.0, 1.0)
const ACCENT_CYAN := Color(0.376, 0.941, 1.0, 1.0)

@onready var overlay: ColorRect = %Overlay
@onready var dialog_panel: PanelContainer = %DialogPanel
@onready var title_label: Label = %TitleLabel
@onready var description_label: Label = %DescriptionLabel
@onready var tab_bar: TabBar = %PopupTabs
@onready var tab_content: TabContainer = %PopupTabContent
@onready var confirm_button: Button = %ConfirmButton
@onready var cancel_button: Button = %CancelButton

var _pending_item_id := ""
var _pending_tab_index := ShopSystem.INSTANT_USE_TAB


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = OVERLAY_COLOR
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog_panel.custom_minimum_size = Vector2(560, 420)
	dialog_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dialog_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dialog_panel.add_theme_stylebox_override("panel", _create_panel_style())
	title_label.add_theme_color_override("font_color", ACCENT_CYAN)
	title_label.add_theme_font_size_override("font_size", 28)
	description_label.add_theme_color_override("font_color", Color(0.84, 0.89, 1.0, 0.97))
	description_label.add_theme_font_size_override("font_size", 17)
	confirm_button.add_theme_color_override("font_color", Color.WHITE)
	cancel_button.add_theme_color_override("font_color", Color.WHITE)

	for index in range(TAB_TITLES.size()):
		tab_bar.set_tab_title(index, TAB_TITLES[index])
		tab_content.set_tab_title(index, TAB_TITLES[index])

	if not tab_bar.tab_changed.is_connected(_on_tab_changed):
		tab_bar.tab_changed.connect(_on_tab_changed)
	if not confirm_button.pressed.is_connected(_on_confirm_pressed):
		confirm_button.pressed.connect(_on_confirm_pressed, CONNECT_DEFERRED)
	if not cancel_button.pressed.is_connected(_on_cancel_pressed):
		cancel_button.pressed.connect(_on_cancel_pressed)

	_reset_state()
	dialog_panel.visible = false


func open_popup(item_id: String) -> void:
	if not is_inside_tree():
		await tree_entered

	visible = false
	dialog_panel.visible = false
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	_reset_state()
	_set_item_data(item_id)
	await get_tree().process_frame
	await get_tree().process_frame
	visible = true
	dialog_panel.visible = true
	confirm_button.grab_focus()


func open_for_item(item_id: String, shop_tab_index: int) -> void:
	_pending_tab_index = shop_tab_index
	await open_popup(item_id)


func close_popup() -> void:
	if not visible and not dialog_panel.visible:
		return

	dialog_panel.visible = false
	visible = false
	_reset_state()
	popup_closed.emit()


func _reset_state() -> void:
	var popup_tab := int(TAB_INDEX_BY_SHOP.get(_pending_tab_index, 0))
	tab_bar.current_tab = popup_tab
	tab_content.current_tab = popup_tab
	title_label.text = "Confirm Purchase"
	description_label.text = "Select a category and confirm the purchase."
	confirm_button.text = "Confirm"
	cancel_button.text = "Cancel"


func _set_item_data(item_id: String) -> void:
	var item_data: Dictionary = ShopSystem.get_item(item_id)
	if item_data.is_empty():
		push_error("ITEM NOT FOUND: " + item_id)
		return

	_pending_item_id = item_id
	_pending_tab_index = int(item_data.get("tab", ShopSystem.INSTANT_USE_TAB))
	var popup_tab := int(TAB_INDEX_BY_SHOP.get(_pending_tab_index, 0))
	tab_bar.current_tab = popup_tab
	tab_content.current_tab = popup_tab
	_update_selected_item()


func _update_selected_item() -> void:
	var item_data: Dictionary = ShopSystem.get_item(_pending_item_id)
	var item_name := str(item_data.get("name", _pending_item_id.capitalize()))
	var item_price := ShopSystem.get_price(_pending_item_id)
	var description := str(item_data.get("description", ""))
	var popup_tab := int(TAB_INDEX_BY_SHOP.get(_pending_tab_index, 0))

	title_label.text = "%s Purchase" % TAB_TITLES[popup_tab]
	description_label.text = "%s\n\n%s\n\nCost: %d coin" % [
		item_name,
		description,
		item_price,
	]

	for tab_index in range(tab_content.get_child_count()):
		var tab_page := tab_content.get_child(tab_index)
		if tab_page.get_child_count() == 0:
			continue
		var tab_label := tab_page.get_child(0) as RichTextLabel
		if tab_label != null:
			tab_label.text = _build_tab_copy(tab_index, item_name, item_price, description)


func _build_tab_copy(tab_index: int, item_name: String, item_price: int, description: String) -> String:
	var shop_tab := int(SHOP_TAB_BY_POPUP.get(tab_index, ShopSystem.INSTANT_USE_TAB))
	if shop_tab == _pending_tab_index:
		return "[b]%s[/b]\nReady to buy for %d coin.\n\n%s" % [item_name, item_price, description]
	return "Browse [b]%s[/b] items in this category from the shop tabs.\n\nCurrent selection stays on [b]%s[/b]." % [TAB_TITLES[tab_index], item_name]


func _on_tab_changed(tab_index: int) -> void:
	tab_content.current_tab = tab_index
	_update_selected_item()


func _on_confirm_pressed() -> void:
	if _pending_item_id.is_empty():
		push_error("NO ITEM ID")
		return
	purchase_confirmed.emit(_pending_item_id)
	close_popup()


func _on_cancel_pressed() -> void:
	close_popup()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and visible:
		accept_event()
		close_popup()


func _create_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = PANEL_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0.19, 0.11, 0.35, 0.45)
	style.shadow_size = 12
	style.content_margin_left = 6
	style.content_margin_top = 6
	style.content_margin_right = 6
	style.content_margin_bottom = 6
	return style
