extends Control
class_name BuyPopup

signal purchase_confirmed(item_id: String)
signal popup_closed

const OVERLAY_COLOR := Color(0.01, 0.02, 0.05, 0.76)
const PANEL_BG := Color(0.06, 0.08, 0.13, 0.98)
const PANEL_BORDER := Color(0.812, 0.529, 1.0, 1.0)
const ACCENT_CYAN := Color(0.376, 0.941, 1.0, 1.0)

@onready var overlay: ColorRect = %Overlay
@onready var dialog_panel: PanelContainer = %DialogPanel
@onready var title_label: Label = %TitleLabel
@onready var description_label: Label = %DescriptionLabel
@onready var confirm_button: Button = %ConfirmButton
@onready var cancel_button: Button = %CancelButton

var _pending_item_id := ""


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = OVERLAY_COLOR
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog_panel.custom_minimum_size = Vector2(560, 260)
	dialog_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dialog_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dialog_panel.add_theme_stylebox_override("panel", _create_panel_style())
	title_label.add_theme_color_override("font_color", ACCENT_CYAN)
	title_label.add_theme_font_size_override("font_size", 28)
	description_label.add_theme_color_override("font_color", Color(0.84, 0.89, 1.0, 0.97))
	description_label.add_theme_font_size_override("font_size", 17)
	confirm_button.add_theme_color_override("font_color", Color.WHITE)
	cancel_button.add_theme_color_override("font_color", Color.WHITE)

	if not confirm_button.pressed.is_connected(_on_confirm_pressed):
		confirm_button.pressed.connect(_on_confirm_pressed, CONNECT_DEFERRED)
	if not cancel_button.pressed.is_connected(_on_cancel_pressed):
		cancel_button.pressed.connect(_on_cancel_pressed)

	_reset_state()
	dialog_panel.visible = false


func open_popup(item_id: String) -> void:
	if not is_inside_tree():
		await tree_entered

	_reset_state()
	_set_item_data(item_id)
	visible = true
	dialog_panel.visible = true
	confirm_button.grab_focus()


func open_for_item(item_id: String, _shop_tab_index: int) -> void:
	await open_popup(item_id)


func close_popup() -> void:
	if not visible and not dialog_panel.visible:
		return

	dialog_panel.visible = false
	visible = false
	_reset_state()
	popup_closed.emit()


func _reset_state() -> void:
	title_label.text = "Confirm Purchase"
	description_label.text = ""
	confirm_button.text = "Confirm"
	cancel_button.text = "Cancel"


func _set_item_data(item_id: String) -> void:
	var item_data: Dictionary = ShopSystem.get_item(item_id)
	if item_data.is_empty():
		return

	_pending_item_id = item_id
	var name = item_data.get("name", item_id)
	var desc = item_data.get("description", "")
	var price = ShopSystem.get_price(item_id)

	title_label.text = name
	description_label.text = "%s\n\nCost: %d coin" % [desc, price]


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
