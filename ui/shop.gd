extends Control
class_name ShopUI

signal back_requested

@onready var coin_balance_label: Label = %CoinBalanceLabel
@onready var skin_grid: GridContainer = %SkinGrid
@onready var preview_swatch: ColorRect = %PreviewSwatch
@onready var selected_skin_name: Label = %SelectedSkinName
@onready var status_label: Label = %StatusLabel
@onready var price_label: Label = %PriceLabel
@onready var buy_button: Button = %BuyButton
@onready var equip_button: Button = %EquipButton
@onready var equip_feedback: Label = %EquipFeedback
@onready var return_button: Button = %ReturnButton
@onready var legacy_shop_ui: ShopLegacyPanel = $LegacyShopUI as ShopLegacyPanel

var _selected_skin_id: String = "default"

func _ready() -> void:
	_selected_skin_id = ShopSystem.get_selected_skin()
	if not return_button.pressed.is_connected(_on_return_pressed):
		return_button.pressed.connect(_on_return_pressed)
	if legacy_shop_ui != null and not legacy_shop_ui.back_requested.is_connected(_on_return_pressed):
		legacy_shop_ui.back_requested.connect(_on_return_pressed)
	if not buy_button.pressed.is_connected(_on_buy_pressed):
		buy_button.pressed.connect(_on_buy_pressed)
	if not equip_button.pressed.is_connected(_on_equip_pressed):
		equip_button.pressed.connect(_on_equip_pressed)
	if not MonetizationManager.lifetime_coins_changed.is_connected(_refresh):
		MonetizationManager.lifetime_coins_changed.connect(_refresh)
	if not ShopSystem.skin_purchased.is_connected(_on_skin_purchased):
		ShopSystem.skin_purchased.connect(_on_skin_purchased)
	if not ShopSystem.skin_selected.is_connected(_on_skin_equipped):
		ShopSystem.skin_selected.connect(_on_skin_equipped)
	if not ShopSystem.purchase_failed.is_connected(_on_purchase_failed):
		ShopSystem.purchase_failed.connect(_on_purchase_failed)
	_build_skin_grid()
	_refresh()

func _on_return_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_button_click()
	back_requested.emit()

func _build_skin_grid() -> void:
	for child: Node in skin_grid.get_children():
		child.queue_free()

	for skin_id: String in ShopSystem.get_skin_ids():
		var skin_data: Dictionary = ShopSystem.get_skin_data(skin_id)
		var skin_button: Button = Button.new()
		skin_button.custom_minimum_size = Vector2(170.0, 56.0)
		skin_button.text = str(skin_data.get("display_name", skin_id))
		skin_button.clip_text = true
		skin_button.pressed.connect(func() -> void:
			_select_skin(skin_id)
		)
		skin_grid.add_child(skin_button)

func _select_skin(skin_id: String) -> void:
	_selected_skin_id = skin_id
	_refresh()

func _refresh() -> void:
	coin_balance_label.text = "Coins: %d" % MonetizationManager.lifetime_coins

	var skin_data: Dictionary = ShopSystem.get_skin_data(_selected_skin_id)
	if skin_data.is_empty():
		return

	selected_skin_name.text = str(skin_data.get("display_name", _selected_skin_id))
	preview_swatch.color = skin_data.get("color", Color.WHITE) as Color

	var unlocked: bool = ShopSystem.is_skin_unlocked(_selected_skin_id)
	var selected: bool = ShopSystem.get_selected_skin() == _selected_skin_id
	var cost: int = int(skin_data.get("cost", 0))

	status_label.text = "Status: %s" % ("Unlocked" if unlocked else "Locked")
	price_label.text = "Price: %d coins" % cost

	buy_button.visible = not unlocked
	buy_button.disabled = unlocked or not MonetizationManager.can_afford(cost)
	equip_button.visible = unlocked
	equip_button.disabled = selected

	if selected:
		equip_feedback.text = "Equipped"
	elif unlocked:
		equip_feedback.text = "Ready to equip"
	elif MonetizationManager.can_afford(cost):
		equip_feedback.text = "Available to buy"
	else:
		equip_feedback.text = "Not enough coins"

func _on_buy_pressed() -> void:
	ShopSystem.purchase_skin(_selected_skin_id)

func _on_equip_pressed() -> void:
	if ShopSystem.select_skin(_selected_skin_id):
		_play_equip_confirmation()

func _on_skin_purchased(skin_id: String, _cost: int) -> void:
	if skin_id == _selected_skin_id:
		_play_equip_confirmation()
	_refresh()

func _on_skin_equipped(skin_id: String) -> void:
	_selected_skin_id = skin_id
	_play_equip_confirmation()
	_refresh()

func _on_purchase_failed(_skin_id: String, reason: String) -> void:
	equip_feedback.text = reason
	_refresh()

func _play_equip_confirmation() -> void:
	equip_feedback.modulate = Color(1, 1, 1, 0.0)
	equip_feedback.text = "Equipped!"
	var tween: Tween = create_tween()
	tween.tween_property(equip_feedback, "modulate:a", 1.0, 0.15)
	tween.tween_interval(0.3)
	tween.tween_property(equip_feedback, "modulate:a", 0.65, 0.2)
