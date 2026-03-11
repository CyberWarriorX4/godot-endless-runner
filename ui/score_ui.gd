extends CanvasLayer

@export var game_manager_path: NodePath
@export var monetization_manager_path: NodePath
@export var score_label_path: NodePath
@export var currency_label_path: NodePath
@export var selected_skin_label_path: NodePath
@export var game_over_panel_path: NodePath
@export var final_score_label_path: NodePath
@export var watch_ad_button_path: NodePath
@export var restart_button_path: NodePath
@export var skin_option_button_path: NodePath
@export var skin_price_label_path: NodePath
@export var buy_skin_button_path: NodePath
@export var equip_skin_button_path: NodePath
@export var leaderboard_label_path: NodePath

@onready var _game_manager: Node = get_node_or_null(game_manager_path)
@onready var _monetization_manager: Node = get_node_or_null(monetization_manager_path)
@onready var _score_label: Label = get_node_or_null(score_label_path) as Label
@onready var _currency_label: Label = get_node_or_null(currency_label_path) as Label
@onready var _selected_skin_label: Label = get_node_or_null(selected_skin_label_path) as Label
@onready var _game_over_panel: Control = get_node_or_null(game_over_panel_path) as Control
@onready var _final_score_label: Label = get_node_or_null(final_score_label_path) as Label
@onready var _watch_ad_button: Button = get_node_or_null(watch_ad_button_path) as Button
@onready var _restart_button: Button = get_node_or_null(restart_button_path) as Button
@onready var _skin_option_button: OptionButton = get_node_or_null(skin_option_button_path) as OptionButton
@onready var _skin_price_label: Label = get_node_or_null(skin_price_label_path) as Label
@onready var _buy_skin_button: Button = get_node_or_null(buy_skin_button_path) as Button
@onready var _equip_skin_button: Button = get_node_or_null(equip_skin_button_path) as Button
@onready var _leaderboard_label: Label = get_node_or_null(leaderboard_label_path) as Label

var _skin_catalog: Array[Dictionary] = []

func _ready() -> void:
	if _game_manager and _game_manager.has_signal("score_changed"):
		_game_manager.score_changed.connect(_on_score_changed)
	if _game_manager and _game_manager.has_signal("game_over"):
		_game_manager.game_over.connect(_on_game_over)
	if _game_manager and _game_manager.has_signal("game_resumed"):
		_game_manager.game_resumed.connect(_on_game_resumed)

	if _monetization_manager and _monetization_manager.has_signal("currency_changed"):
		_monetization_manager.currency_changed.connect(_on_currency_changed)
	if _monetization_manager and _monetization_manager.has_signal("skins_updated"):
		_monetization_manager.skins_updated.connect(_on_skins_updated)
	if _monetization_manager and _monetization_manager.has_signal("leaderboard_updated"):
		_monetization_manager.leaderboard_updated.connect(_on_leaderboard_updated)
	if _monetization_manager and _monetization_manager.has_signal("rewarded_ad_availability_changed"):
		_monetization_manager.rewarded_ad_availability_changed.connect(_on_rewarded_ad_availability_changed)

	if _watch_ad_button:
		_watch_ad_button.pressed.connect(_on_watch_ad_pressed)
	if _restart_button:
		_restart_button.pressed.connect(_on_restart_pressed)
	if _buy_skin_button:
		_buy_skin_button.pressed.connect(_on_buy_skin_pressed)
	if _equip_skin_button:
		_equip_skin_button.pressed.connect(_on_equip_skin_pressed)
	if _skin_option_button:
		_skin_option_button.item_selected.connect(_on_skin_selection_changed)

	if _monetization_manager and _monetization_manager.has_method("get_skin_catalog"):
		_skin_catalog = _monetization_manager.get_skin_catalog()
		_populate_skin_options()

	if _game_over_panel:
		_game_over_panel.visible = false

	if _game_manager:
		_on_score_changed(int(_game_manager.score))

	if _monetization_manager:
		if _monetization_manager.has_method("get_leaderboard"):
			_on_leaderboard_updated(_monetization_manager.get_leaderboard())
		_on_currency_changed(int(_monetization_manager.balance))
		_on_skins_updated(_monetization_manager.unlocked_skin_ids, str(_monetization_manager.selected_skin_id))
		if _monetization_manager.has_method("can_show_rewarded_ad"):
			_on_rewarded_ad_availability_changed(_monetization_manager.can_show_rewarded_ad())

func _on_score_changed(score: int) -> void:
	if _score_label:
		_score_label.text = "Score: %d" % score

func _on_currency_changed(balance: int) -> void:
	if _currency_label:
		_currency_label.text = "Coins: %d" % balance
	_refresh_skin_actions()

func _on_skins_updated(_unlocked_skins: PackedStringArray, selected_skin_id: String) -> void:
	if _selected_skin_label:
		_selected_skin_label.text = "Skin: %s" % _skin_name_from_id(selected_skin_id)
	_select_skin_option(selected_skin_id)
	_refresh_skin_actions()

func _on_leaderboard_updated(entries: Array) -> void:
	if _leaderboard_label == null:
		return

	if entries.is_empty():
		_leaderboard_label.text = "No leaderboard scores yet."
		return

	var lines: PackedStringArray = ["Leaderboard"]
	for index in entries.size():
		var entry := entries[index] as Dictionary
		lines.append("%d. %d" % [index + 1, int(entry.get("score", 0))])
	_leaderboard_label.text = "\n".join(lines)

func _on_rewarded_ad_availability_changed(available: bool) -> void:
	if _watch_ad_button:
		_watch_ad_button.disabled = not available

func _on_game_over(final_score: int) -> void:
	if _game_over_panel:
		_game_over_panel.visible = true
	if _final_score_label:
		_final_score_label.text = "Final Score: %d" % final_score

func _on_game_resumed() -> void:
	if _game_over_panel:
		_game_over_panel.visible = false

	if _game_manager:
		_on_score_changed(int(_game_manager.score))

	if _monetization_manager:
		if _monetization_manager.has_method("get_leaderboard"):
			_on_leaderboard_updated(_monetization_manager.get_leaderboard())
		_on_currency_changed(int(_monetization_manager.balance))
		_on_skins_updated(_monetization_manager.unlocked_skin_ids, str(_monetization_manager.selected_skin_id))
		if _monetization_manager.has_method("can_show_rewarded_ad"):
			_on_rewarded_ad_availability_changed(_monetization_manager.can_show_rewarded_ad())

func _on_watch_ad_pressed() -> void:
	if _game_manager and _game_manager.has_method("request_rewarded_revive"):
		var started := _game_manager.request_rewarded_revive()
		if _watch_ad_button and not started:
			_watch_ad_button.disabled = true

func _on_restart_pressed() -> void:
	if _game_manager and _game_manager.has_method("restart_run"):
		_game_manager.restart_run()

func _populate_skin_options() -> void:
	if _skin_option_button == null:
		return

	_skin_option_button.clear()
	for skin in _skin_catalog:
		_skin_option_button.add_item(str(skin.get("name", "Unknown")))

func _select_skin_option(selected_skin_id: String) -> void:
	if _skin_option_button == null:
		return

	for index in _skin_catalog.size():
		if str(_skin_catalog[index].get("id", "")) == selected_skin_id:
			_skin_option_button.select(index)
			return

func _on_skin_selection_changed(_index: int) -> void:
	_refresh_skin_actions()

func _refresh_skin_actions() -> void:
	if _monetization_manager == null or _skin_option_button == null or _skin_catalog.is_empty():
		return

	var selected_index := _skin_option_button.selected
	if selected_index < 0 or selected_index >= _skin_catalog.size():
		return

	var skin := _skin_catalog[selected_index]
	var skin_id := str(skin.get("id", ""))
	var skin_price := int(skin.get("price", 0))
	var unlocked := _monetization_manager.is_skin_unlocked(skin_id)
	var active := str(_monetization_manager.selected_skin_id) == skin_id

	if _skin_price_label:
		_skin_price_label.text = "Owned" if unlocked else "Price: %d" % skin_price
	if _buy_skin_button:
		_buy_skin_button.disabled = unlocked
	if _equip_skin_button:
		_equip_skin_button.disabled = (not unlocked) or active

func _on_buy_skin_pressed() -> void:
	if _monetization_manager == null or _skin_option_button == null:
		return

	var selected_index := _skin_option_button.selected
	if selected_index < 0 or selected_index >= _skin_catalog.size():
		return

	var skin_id := str(_skin_catalog[selected_index].get("id", ""))
	_monetization_manager.purchase_skin(skin_id)

func _on_equip_skin_pressed() -> void:
	if _monetization_manager == null or _skin_option_button == null:
		return

	var selected_index := _skin_option_button.selected
	if selected_index < 0 or selected_index >= _skin_catalog.size():
		return

	var skin_id := str(_skin_catalog[selected_index].get("id", ""))
	_monetization_manager.select_skin(skin_id)

func _skin_name_from_id(skin_id: String) -> String:
	for skin in _skin_catalog:
		if str(skin.get("id", "")) == skin_id:
			return str(skin.get("name", skin_id))
	return skin_id
