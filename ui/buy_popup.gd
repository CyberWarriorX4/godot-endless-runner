extends Control

signal confirmed(item_id: String)
signal closed

const TAB_INSTANT_USE := 0
const TAB_CURRENCY := 1
const TAB_UPGRADE := 2
const TAB_UTILITY := 3

@onready var overlay: ColorRect = %Overlay
@onready var panel: PopupPanel = %Panel
@onready var title_label: Label = %TitleLabel
@onready var description_label: Label = %DescriptionLabel
@onready var tabs: TabBar = %TypeTabs
@onready var content_container: TabContainer = %ContentContainer
@onready var instant_label: Label = %InstantLabel
@onready var currency_label: Label = %CurrencyLabel
@onready var upgrade_label: Label = %UpgradeLabel
@onready var utility_label: Label = %UtilityLabel
@onready var confirm_button: Button = %ConfirmButton
@onready var cancel_button: Button = %CancelButton

var _pending_item_id := ""
var _showing_result := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	_reset_state()

	if not tabs.tab_changed.is_connected(_on_tab_changed):
		tabs.tab_changed.connect(_on_tab_changed)
	if not confirm_button.pressed.is_connected(_on_confirm_pressed):
		confirm_button.pressed.connect(_on_confirm_pressed)
	if not cancel_button.pressed.is_connected(_on_cancel_pressed):
		cancel_button.pressed.connect(_on_cancel_pressed)
	if not overlay.gui_input.is_connected(_on_overlay_gui_input):
		overlay.gui_input.connect(_on_overlay_gui_input)


func open_for_item(item_id: String, item_data: Dictionary) -> void:
	open_for_purchase(
		item_id,
		"Confirm Purchase",
		"Buy %s for %d coin?" % [
			str(item_data.get("name", item_id.capitalize())),
			ShopSystem.get_price(item_id),
		],
		_map_shop_tab_to_popup_tab(int(item_data.get("tab", ShopSystem.INSTANT_USE_TAB)))
	)


func open_for_purchase(item_id: String, title: String, description: String, popup_tab: int = TAB_INSTANT_USE) -> void:
	_reset_state()
	_pending_item_id = item_id
	_showing_result = false
	title_label.text = title
	description_label.text = description
	confirm_button.text = "Confirm"
	cancel_button.text = "Cancel"
	cancel_button.show()
	_select_tab(popup_tab)
	show()
	panel.popup_centered_clamped(Vector2i(720, 520), 0.82)


func show_result(title: String, description: String, popup_tab: int = TAB_INSTANT_USE) -> void:
	_reset_state()
	_showing_result = true
	title_label.text = title
	description_label.text = description
	confirm_button.text = "OK"
	cancel_button.hide()
	_select_tab(popup_tab)
	show()
	panel.popup_centered_clamped(Vector2i(720, 520), 0.82)


func close_popup() -> void:
	_pending_item_id = ""
	_showing_result = false
	panel.hide()
	hide()
	closed.emit()


func _reset_state() -> void:
	_pending_item_id = ""
	_showing_result = false
	title_label.text = "Confirm Purchase"
	description_label.text = ""
	confirm_button.text = "Confirm"
	cancel_button.text = "Cancel"
	cancel_button.show()
	_select_tab(TAB_INSTANT_USE)


func _select_tab(tab_index: int) -> void:
	tabs.current_tab = clampi(tab_index, 0, tabs.tab_count - 1)
	content_container.current_tab = tabs.current_tab


func _map_shop_tab_to_popup_tab(shop_tab: int) -> int:
	match shop_tab:
		ShopSystem.INSTANT_USE_TAB:
			return TAB_INSTANT_USE
		ShopSystem.UPGRADE_TAB:
			return TAB_UPGRADE
		ShopSystem.UTILITY_TAB:
			return TAB_UTILITY
		_:
			return TAB_CURRENCY


func _on_tab_changed(tab: int) -> void:
	content_container.current_tab = tab


func _on_confirm_pressed() -> void:
	if _showing_result:
		close_popup()
		return

	var item_id := _pending_item_id
	close_popup()
	if item_id != "":
		confirmed.emit(item_id)


func _on_cancel_pressed() -> void:
	close_popup()


func _on_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_popup()
