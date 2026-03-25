extends Control

const SAVE_PATH := "user://leaderboard.save"
const SAVE_VERSION := 3
const MAX_ENTRIES := 10
const ENTRY_SOURCE_PLAYER := "player"
const MAIN_MENU_SCENE := "res://ui/main_menu.tscn"
const GAMEPLAY_SCENE := "res://gameplay.tscn"

const CATEGORY_SCORE := "score"
const CATEGORY_RUN_COIN := "run_coin"
const CATEGORY_DURATION := "duration"
const CATEGORY_ORDER := [
	CATEGORY_SCORE,
	CATEGORY_RUN_COIN,
	CATEGORY_DURATION,
]

const TOP_RANK_REWARDS := {
	CATEGORY_SCORE: {
		1: 1200,
		2: 900,
		3: 700,
		4: 550,
		5: 450,
		6: 350,
		7: 275,
		8: 220,
		9: 180,
		10: 150,
	},
	CATEGORY_RUN_COIN: {
		1: 800,
		2: 650,
		3: 520,
		4: 430,
		5: 360,
		6: 300,
		7: 240,
		8: 200,
		9: 165,
		10: 140,
	},
	CATEGORY_DURATION: {
		1: 1000,
		2: 800,
		3: 650,
		4: 540,
		5: 440,
		6: 360,
		7: 300,
		8: 240,
		9: 190,
		10: 150,
	},
}

const CATEGORY_LABELS := {
	CATEGORY_SCORE: "Score",
	CATEGORY_RUN_COIN: "Run Coin",
	CATEGORY_DURATION: "Duration",
}

@onready var title_label: Label = get_node_or_null("RootMargin/MainVBox/Header/Title")
@onready var back_button: Button = get_node_or_null("RootMargin/MainVBox/Header/BackButton")
@onready var score_tab_button: Button = get_node_or_null("RootMargin/MainVBox/TabRow/ScoreTabButton")
@onready var run_coin_tab_button: Button = get_node_or_null("RootMargin/MainVBox/TabRow/RunCoinTabButton")
@onready var duration_tab_button: Button = get_node_or_null("RootMargin/MainVBox/TabRow/DurationTabButton")
@onready var best_score_label: Label = get_node_or_null("RootMargin/MainVBox/TopHighlight/HighlightMargin/HighlightVBox/ScoreLabel")
@onready var best_rank_label: Label = get_node_or_null("RootMargin/MainVBox/TopHighlight/HighlightMargin/HighlightVBox/RankLabel")
@onready var leaderboard_list: VBoxContainer = get_node_or_null("RootMargin/MainVBox/ListPanel/ScrollContainer/LeaderboardList")
@onready var empty_state_label: Label = get_node_or_null("RootMargin/MainVBox/ListPanel/ScrollContainer/LeaderboardList/EmptyStateLabel")
@onready var play_again_button: Button = get_node_or_null("RootMargin/MainVBox/BottomBar/PlayAgainButton")
@onready var scroll_container: ScrollContainer = get_node_or_null("RootMargin/MainVBox/ListPanel/ScrollContainer")

var _button_tweens: Dictionary = {}
var _active_category: String = CATEGORY_SCORE
var _last_results: Dictionary = {}
var _current_entries: Dictionary = {}


func _ready() -> void:
	_connect_button(back_button, _on_back_pressed)
	_connect_button(play_again_button, _on_play_again_pressed)
	_connect_button(score_tab_button, _on_score_tab_pressed)
	_connect_button(run_coin_tab_button, _on_run_coin_tab_pressed)
	_connect_button(duration_tab_button, _on_duration_tab_pressed)
	_setup_button_feedback(back_button)
	_setup_button_feedback(play_again_button)
	_setup_tab_button_state()
	if scroll_container:
		scroll_container.scroll_deadzone = 32
	_refresh_view()


func save_score(score: int, player_name: String = "") -> Dictionary:
	var result := save_run_result(score, 0, player_name)
	return {
		"rank": int(result.get("score_rank", -1)),
		"reward": int(result.get("score_reward", 0)),
		"score": int(result.get("score", 0)),
	}


func save_run_result(score: int, run_coin: int, player_name: String = "", duration_seconds: int = 0) -> Dictionary:
	var sanitized_name := PlayerProfile.sanitize_player_name(player_name)
	var all_entries := _load_all_entries()
	var score_entries := all_entries.get(CATEGORY_SCORE, []) as Array[Dictionary]
	var run_coin_entries := all_entries.get(CATEGORY_RUN_COIN, []) as Array[Dictionary]
	var duration_entries := all_entries.get(CATEGORY_DURATION, []) as Array[Dictionary]

	if not sanitized_name.is_empty():
		var now_timestamp := Time.get_unix_time_from_system()
		score_entries.append({
			"name": sanitized_name,
			"value": maxi(0, score),
			"is_player": true,
			"source": ENTRY_SOURCE_PLAYER,
			"timestamp": now_timestamp,
		})
		run_coin_entries.append({
			"name": sanitized_name,
			"value": maxi(0, run_coin),
			"is_player": true,
			"source": ENTRY_SOURCE_PLAYER,
			"timestamp": now_timestamp,
		})
		duration_entries.append({
			"name": sanitized_name,
			"value": maxi(0, duration_seconds),
			"is_player": true,
			"source": ENTRY_SOURCE_PLAYER,
			"timestamp": now_timestamp,
		})

	score_entries = _prepare_entries(score_entries)
	run_coin_entries = _prepare_entries(run_coin_entries)
	duration_entries = _prepare_entries(duration_entries)
	all_entries[CATEGORY_SCORE] = score_entries
	all_entries[CATEGORY_RUN_COIN] = run_coin_entries
	all_entries[CATEGORY_DURATION] = duration_entries
	_store_all_entries(all_entries)

	_current_entries = all_entries
	_last_results = {
		CATEGORY_SCORE: _build_category_result(CATEGORY_SCORE, score_entries, score),
		CATEGORY_RUN_COIN: _build_category_result(CATEGORY_RUN_COIN, run_coin_entries, run_coin),
		CATEGORY_DURATION: _build_category_result(CATEGORY_DURATION, duration_entries, duration_seconds),
	}
	_refresh_view()

	var score_result: Dictionary = _last_results.get(CATEGORY_SCORE, {})
	var run_coin_result: Dictionary = _last_results.get(CATEGORY_RUN_COIN, {})
	var duration_result: Dictionary = _last_results.get(CATEGORY_DURATION, {})
	var total_reward := int(score_result.get("reward", 0)) + int(run_coin_result.get("reward", 0)) + int(duration_result.get("reward", 0))
	return {
		"score": maxi(0, score),
		"run_coin": maxi(0, run_coin),
		"duration": maxi(0, duration_seconds),
		"score_rank": int(score_result.get("rank", -1)),
		"score_reward": int(score_result.get("reward", 0)),
		"run_coin_rank": int(run_coin_result.get("rank", -1)),
		"run_coin_reward": int(run_coin_result.get("reward", 0)),
		"duration_rank": int(duration_result.get("rank", -1)),
		"duration_reward": int(duration_result.get("reward", 0)),
		"total_reward": total_reward,
	}


func get_leaderboard(category: String = CATEGORY_SCORE) -> Array[Dictionary]:
	var all_entries := _load_all_entries()
	var category_entries := _prepare_entries(all_entries.get(category, []) as Array[Dictionary])
	all_entries[category] = category_entries
	_store_all_entries(all_entries)
	_current_entries = all_entries
	if not _last_results.has(category):
		_last_results[category] = _build_category_result(category, category_entries, -1)
	return category_entries


func get_reward_for_rank(rank: int, category: String = CATEGORY_SCORE) -> int:
	var category_rewards: Dictionary = TOP_RANK_REWARDS.get(category, {})
	return int(category_rewards.get(rank, 0))


func get_top_rank_rewards(category: String = CATEGORY_SCORE) -> Dictionary:
	var category_rewards: Dictionary = TOP_RANK_REWARDS.get(category, {})
	return category_rewards.duplicate(true)


func _load_all_entries() -> Dictionary:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return _create_empty_entries()

	var raw_data: Variant = file.get_var()
	var all_entries := _create_empty_entries()

	if raw_data is Array:
		# Backward compatibility from old single leaderboard format.
		all_entries[CATEGORY_SCORE] = _sanitize_entries(raw_data)
		all_entries[CATEGORY_RUN_COIN] = []
		all_entries[CATEGORY_DURATION] = []
		return all_entries

	if raw_data is Dictionary:
		var entries_value: Variant = raw_data.get("entries", {})
		if entries_value is Dictionary:
			for category in CATEGORY_ORDER:
				var category_raw: Variant = entries_value.get(category, [])
				if category_raw is Array:
					all_entries[category] = _sanitize_entries(category_raw)

	return all_entries


func _store_all_entries(all_entries: Dictionary) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Unable to save leaderboard state.")
		return

	file.store_var({
		"version": SAVE_VERSION,
		"entries": all_entries,
	})


func _sanitize_entries(entries: Array) -> Array[Dictionary]:
	var sanitized: Array[Dictionary] = []
	for item in entries:
		if item is Dictionary:
			var clean := _sanitize_entry(item)
			if not clean.is_empty():
				sanitized.append(clean)
	return sanitized


func _prepare_entries(entries: Array[Dictionary]) -> Array[Dictionary]:
	var sanitized: Array[Dictionary] = []
	var player_found := false
	for entry in entries:
		var clean := _sanitize_entry(entry)
		if clean.is_empty():
			continue
		if bool(clean.get("is_player", false)):
			if player_found:
				clean["is_player"] = false
			else:
				player_found = true
		sanitized.append(clean)

	sanitized.sort_custom(_sort_entry_desc)
	if sanitized.size() > MAX_ENTRIES:
		sanitized = sanitized.slice(0, MAX_ENTRIES)

	var has_player_after_trim := false
	for entry in sanitized:
		if bool(entry.get("is_player", false)):
			has_player_after_trim = true
			break
	if not has_player_after_trim:
		for entry in sanitized:
			entry["is_player"] = false

	return sanitized


func _sanitize_entry(entry: Dictionary) -> Dictionary:
	var sanitized_name := PlayerProfile.sanitize_player_name(str(entry.get("name", "")))
	if sanitized_name.is_empty() or sanitized_name.to_lower() == "player":
		return {}
	var source := str(entry.get("source", ""))
	if not source.is_empty() and source != ENTRY_SOURCE_PLAYER:
		return {}

	var value := int(entry.get("value", entry.get("score", 0)))
	return {
		"name": sanitized_name,
		"value": maxi(0, value),
		"is_player": bool(entry.get("is_player", false)),
		"source": ENTRY_SOURCE_PLAYER,
		"timestamp": int(entry.get("timestamp", 0)),
	}


func _sort_entry_desc(a: Dictionary, b: Dictionary) -> bool:
	var value_a := int(a.get("value", 0))
	var value_b := int(b.get("value", 0))
	if value_a == value_b:
		return int(a.get("timestamp", 0)) > int(b.get("timestamp", 0))
	return value_a > value_b


func _find_player_rank(entries: Array[Dictionary]) -> int:
	for index in range(entries.size()):
		if bool(entries[index].get("is_player", false)):
			return index + 1
	return -1


func _build_category_result(category: String, entries: Array[Dictionary], value: int) -> Dictionary:
	var rank := _find_player_rank(entries)
	return {
		"value": maxi(0, value),
		"rank": rank,
		"reward": get_reward_for_rank(rank, category),
	}


func _refresh_view() -> void:
	if leaderboard_list == null:
		return

	_setup_tab_button_state()
	var entries := get_leaderboard(_active_category)
	for child in leaderboard_list.get_children():
		if child != empty_state_label:
			child.queue_free()

	if empty_state_label:
		empty_state_label.visible = entries.is_empty()

	for index in range(entries.size()):
		var card := _build_entry_card(index + 1, entries[index], _active_category)
		leaderboard_list.add_child(card)

	var result: Dictionary = _last_results.get(_active_category, _build_category_result(_active_category, entries, -1))
	var current_value := int(result.get("value", 0))
	if current_value <= 0:
		for entry in entries:
			if bool(entry.get("is_player", false)):
				current_value = int(entry.get("value", 0))
				break

	if best_score_label:
		best_score_label.text = "%s: %s" % [_get_category_label(_active_category), _format_value_for_category(_active_category, current_value)]

	var rank := int(result.get("rank", -1))
	var reward := int(result.get("reward", 0))
	if best_rank_label:
		if rank > 0:
			best_rank_label.text = "%s Rank #%d • Reward +%d coin" % [_get_category_label(_active_category), rank, reward]
		elif entries.is_empty():
			best_rank_label.text = "Leaderboard kosong • Belum ada pemain"
		else:
			best_rank_label.text = "No player entry yet • Top 10 rewards ready"

	if scroll_container:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(scroll_container, "scroll_vertical", 0, 0.18)


func _build_entry_card(rank: int, entry: Dictionary, category: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 84)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#171b27")
	style.border_color = Color("#2dd4ff")
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_right = 16
	style.corner_radius_bottom_left = 16
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 8
	style.content_margin_left = 14
	style.content_margin_top = 12
	style.content_margin_right = 14
	style.content_margin_bottom = 12

	var rank_color := Color("#8aa0b8")
	match rank:
		1:
			style.bg_color = Color("#2b2110")
			style.border_color = Color("#f6c55c")
			rank_color = Color("#ffd76b")
			panel.scale = Vector2.ONE * 1.1
		2:
			style.border_color = Color("#c9d3df")
			rank_color = Color("#dbe7f5")
		3:
			style.border_color = Color("#c57e48")
			rank_color = Color("#f0a66b")

	if bool(entry.get("is_player", false)):
		style.bg_color = Color("#11293a")
		style.border_color = Color("#39f3ff")
		style.shadow_color = Color(0.223529, 0.952941, 1.0, 0.35)
		style.shadow_size = 14
		panel.scale = Vector2.ONE * 1.05

	panel.add_theme_stylebox_override("panel", style)

	var row := VBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)

	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 14)
	row.add_child(top_row)

	var rank_label := Label.new()
	rank_label.custom_minimum_size = Vector2(82, 0)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rank_label.text = "👑 #1" if rank == 1 else "#%d" % rank
	rank_label.modulate = rank_color
	rank_label.add_theme_font_size_override("font_size", 24 if rank <= 3 else 20)
	top_row.add_child(rank_label)

	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text = str(entry.get("name", ""))
	if bool(entry.get("is_player", false)):
		name_label.text += "  [YOU]"
	name_label.add_theme_font_size_override("font_size", 24 if rank <= 3 else 20)
	name_label.modulate = Color("#a6f7ff") if bool(entry.get("is_player", false)) else Color("#f3f7ff")
	top_row.add_child(name_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	var value_label := Label.new()
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.text = _format_value_for_category(category, int(entry.get("value", 0)))
	value_label.add_theme_font_size_override("font_size", 24 if rank <= 3 else 20)
	value_label.modulate = Color("#39f3ff") if bool(entry.get("is_player", false)) else Color("#d9e3ff")
	top_row.add_child(value_label)

	var reward_label := Label.new()
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reward_label.text = "%s bonus: +%d coin" % [_get_category_label(category), get_reward_for_rank(rank, category)]
	reward_label.add_theme_font_size_override("font_size", 16)
	reward_label.modulate = Color("#7af6aa") if rank <= MAX_ENTRIES else Color("#8aa0b8")
	row.add_child(reward_label)

	return panel


func _create_empty_entries() -> Dictionary:
	return {
		CATEGORY_SCORE: [],
		CATEGORY_RUN_COIN: [],
		CATEGORY_DURATION: [],
	}


func _get_category_label(category: String) -> String:
	return str(CATEGORY_LABELS.get(category, category.capitalize()))


func _connect_button(button: Button, callback: Callable) -> void:
	if button and not button.pressed.is_connected(callback):
		button.pressed.connect(callback)


func _setup_button_feedback(button: Button) -> void:
	if button == null:
		return
	if not button.mouse_entered.is_connected(_on_button_hovered.bind(button)):
		button.mouse_entered.connect(_on_button_hovered.bind(button))
	if not button.mouse_exited.is_connected(_on_button_unhovered.bind(button)):
		button.mouse_exited.connect(_on_button_unhovered.bind(button))


func _setup_tab_button_state() -> void:
	if score_tab_button:
		score_tab_button.disabled = _active_category == CATEGORY_SCORE
		score_tab_button.text = "SCORE ✓" if _active_category == CATEGORY_SCORE else "SCORE"
	if run_coin_tab_button:
		run_coin_tab_button.disabled = _active_category == CATEGORY_RUN_COIN
		run_coin_tab_button.text = "RUN COIN ✓" if _active_category == CATEGORY_RUN_COIN else "RUN COIN"
	if duration_tab_button:
		duration_tab_button.disabled = _active_category == CATEGORY_DURATION
		duration_tab_button.text = "DURATION ✓" if _active_category == CATEGORY_DURATION else "DURATION"


func _on_button_hovered(button: Button) -> void:
	if button == null:
		return
	if _button_tweens.has(button):
		_button_tweens[button].kill()
	var tween := create_tween()
	_button_tweens[button] = tween
	tween.tween_property(button, "scale", Vector2.ONE * 1.03, 0.12)


func _on_button_unhovered(button: Button) -> void:
	if button == null:
		return
	if _button_tweens.has(button):
		_button_tweens[button].kill()
	var tween := create_tween()
	_button_tweens[button] = tween
	tween.tween_property(button, "scale", Vector2.ONE, 0.12)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_play_again_pressed() -> void:
	get_tree().change_scene_to_file(GAMEPLAY_SCENE)


func _on_score_tab_pressed() -> void:
	_active_category = CATEGORY_SCORE
	_refresh_view()


func _on_run_coin_tab_pressed() -> void:
	_active_category = CATEGORY_RUN_COIN
	_refresh_view()


func _on_duration_tab_pressed() -> void:
	_active_category = CATEGORY_DURATION
	_refresh_view()


func _format_value_for_category(category: String, raw_value: int) -> String:
	if category == CATEGORY_DURATION:
		var total_seconds := maxi(0, raw_value)
		var minutes := int(total_seconds / 60)
		var seconds := total_seconds % 60
		return "%02d:%02d" % [minutes, seconds]
	return str(maxi(0, raw_value))
