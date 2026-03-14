extends Control
class_name ShopUI

signal back_requested

@onready var wallet_label: Label = %WalletLabel
@onready var skin_list: VBoxContainer = %SkinList
@onready var return_button: Button = %ReturnButton

func _ready() -> void:
	return_button.pressed.connect(func() -> void:
		if AudioManager != null:
			AudioManager.play_button_click()
		back_requested.emit()
	)
	ShopSystem.skin_selected.connect(_refresh)
	ShopSystem.skin_purchased.connect(func(_skin_id: String, _cost: int) -> void: _refresh())
	ShopSystem.purchase_failed.connect(func(_skin_id: String, _reason: String) -> void: _refresh())
	MonetizationManager.lifetime_coins_changed.connect(func(_coins: int) -> void: _refresh())
	_refresh()

func _refresh() -> void:
	wallet_label.text = "Wallet: %d coins" % MonetizationManager.lifetime_coins
	for child: Node in skin_list.get_children():
		child.queue_free()

	var skins: Dictionary = ShopSystem.get_skins()
	for skin_id: String in skins.keys():
		var current_skin_id: String = skin_id
		var skin_data: Dictionary = skins[current_skin_id]
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var name_label: Label = Label.new()
		name_label.text = "%s (%d)" % [skin_data.get("display_name", skin_id), int(skin_data.get("cost", 0))]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)

		var action_button: Button = Button.new()
		var unlocked: bool = ShopSystem.is_skin_unlocked(current_skin_id)
		var selected: bool = ShopSystem.get_selected_skin() == current_skin_id
		if selected:
			action_button.text = "Selected"
			action_button.disabled = true
		elif unlocked:
			action_button.text = "Select"
			action_button.pressed.connect(func() -> void: ShopSystem.select_skin(current_skin_id))
		else:
			action_button.text = "Buy"
			action_button.pressed.connect(func() -> void: ShopSystem.purchase_skin(current_skin_id))
		row.add_child(action_button)

		skin_list.add_child(row)
