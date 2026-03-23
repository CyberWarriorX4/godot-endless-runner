extends Control
class_name BuyPopup

signal purchase_confirmed(item_id: String)
signal popup_closed

const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.6)

@onready var overlay: ColorRect = %Overlay
@onready var title_label: Label = %TitleLabel
@onready var description_label: Label = %DescriptionLabel
@onready var price_label: Label = %PriceLabel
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

	if not confirm_button.pressed.is_connected(_on_confirm_pressed):
		confirm_button.pressed.connect(_on_confirm_pressed)
	if not cancel_button.pressed.is_connected(_on_cancel_pressed):
		cancel_button.pressed.connect(_on_cancel_pressed)


func open_popup(item_id: String) -> void:
	var item_data: Dictionary = ShopSystem.get_item(item_id)
	if item_data.is_empty():
		return

	_pending_item_id = item_id
	title_label.text = str(item_data.get("name", item_id))
	description_label.text = str(item_data.get("description", ""))
	price_label.text = "Cost: %d coin" % ShopSystem.get_price(item_id)
	visible = true
	confirm_button.grab_focus()


func close_popup() -> void:
	if not visible:
		return

	visible = false
	_pending_item_id = ""
	popup_closed.emit()


func _on_confirm_pressed() -> void:
	if _pending_item_id == "":
		return

	purchase_confirmed.emit(_pending_item_id)
	visible = false
	_pending_item_id = ""
	popup_closed.emit()


func _on_cancel_pressed() -> void:
	close_popup()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and visible:
		accept_event()
		close_popup()
