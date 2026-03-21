extends Control

const SAVE_PATH := "user://leaderboard.save"
const MAX_ENTRIES := 10
const DEFAULT_PLAYER_NAME := "Player"
const FAKE_NAMES := [
	"ShadowX",
	"NeonRunner",
	"Void99",
	"CircuitFang",
	"NovaDrift",
	"GlitchAce",
	"PulseByte",
	"ZeroRush",
	"HexBolt",
	"ChromeViper",
]
const MAIN_MENU_SCENE := "res://ui/main_menu.tscn"
const GAMEPLAY_SCENE := "res://gameplay.tscn"

@onready var title_label: Label = get_node_or_null("RootMargin/MainVBox/Header/Title")
@onready var back_button: Button = get_node_or_null("RootMargin/MainVBox/Header/BackButton")
@onready var best_score_label: Label = get_node_or_null("RootMargin/MainVBox/TopHighlight/HighlightMargin/HighlightVBox/ScoreLabel")
@onready var best_rank_label: Label = get_node_or_null("RootMargin/MainVBox/TopHighlight/HighlightMargin/HighlightVBox/RankLabel")
@onready var leaderboard_list: VBoxContainer = get_node_or_null("RootMargin/MainVBox/ListPanel/ScrollContainer/LeaderboardList")
@onready var play_again_button: Button = get_node_or_null("RootMargin/MainVBox/BottomBar/PlayAgainButton")
@onready var scroll_container: ScrollContainer = get_node_or_null("RootMargin/MainVBox/ListPanel/ScrollContainer")

var _button_tweens: Dictionary = {}
var _last_saved_score: int = -1
var _last_player_rank: int = -1
var _current_entries: Array[Dictionary] = []


func _ready() -> void:
	_seed_fake_scores_if_needed()
	_connect_button(back_button, _on_back_pressed)
	_connect_button(play_again_button, _on_play_again_pressed)
	_setup_button_feedback(back_button)
	_setup_button_feedback(play_again_button)
	if scroll_container:
		scroll_container.scroll_deadzone = 32
	_refresh_view()


func save_score(score: int, player_name: String = DEFAULT_PLAYER_NAME) -> void:
	var entries := _load_entries()
	entries.append({
		"name": player_name,
		"score": maxi(0, score),
		"is_player": true,
		"timestamp": Time.get_unix_time_from_system(),
	})
	entries = _prepare_entries(entries)
	_store_entries(entries)
	_last_saved_score = maxi(0, score)
	_last_player_rank = _find_player_rank(entries)
	_current_entries = entries
	_refresh_view()


func get_leaderboard() -> Array[Dictionary]:
	var entries := _prepare_entries(_load_entries())
	_current_entries = entries
	if _last_player_rank == -1:
		_last_player_rank = _find_player_rank(entries)
	return entries


func _seed_fake_scores_if_needed() -> void:
	var existing := _load_entries()
	if not existing.is_empty():
		return

	var seeded: Array[Dictionary] = []
	var base_score := 1750
	for index in range(6):
		seeded.append({
			"name": FAKE_NAMES[index % FAKE_NAMES.size()],
			"score": base_score - index * 180,
			"is_player": false,
			"timestamp": Time.get_unix_time_from_system() - (index * 60),
		})
	_store_entries(_prepare_entries(seeded))


func _load_entries() -> Array[Dictionary]:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return []

	var raw_data: Variant = file.get_var()
	var entries: Array[Dictionary] = []
	if raw_data is Array:
		for item in raw_data:
			if item is Dictionary:
				entries.append(_sanitize_entry(item))
	return entries


func _store_entries(entries: Array[Dictionary]) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Unable to save leaderboard state.")
		return
	file.store_var(entries)


func _prepare_entries(entries: Array[Dictionary]) -> Array[Dictionary]:
	var sanitized: Array[Dictionary] = []
	var player_found := false
	for entry in entries:
		var clean := _sanitize_entry(entry)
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
	return {
		"name": str(entry.get("name", DEFAULT_PLAYER_NAME)),
		"score": maxi(0, int(entry.get("score", 0))),
		"is_player": bool(entry.get("is_player", false)),
		"timestamp": int(entry.get("timestamp", 0)),
	}


func _sort_entry_desc(a: Dictionary, b: Dictionary) -> bool:
	var score_a := int(a.get("score", 0))
	var score_b := int(b.get("score", 0))
	if score_a == score_b:
		return int(a.get("timestamp", 0)) > int(b.get("timestamp", 0))
	return score_a > score_b


func _find_player_rank(entries: Array[Dictionary]) -> int:
	for index in range(entries.size()):
		if bool(entries[index].get("is_player", false)):
			return index + 1
	return -1


func _refresh_view() -> void:
	if leaderboard_list == null:
		return

	_current_entries = get_leaderboard()
	for child in leaderboard_list.get_children():
		child.queue_free()

	for index in range(_current_entries.size()):
		var card := _build_entry_card(index + 1, _current_entries[index])
		leaderboard_list.add_child(card)

	var best_score := 0
	if _last_saved_score >= 0:
		best_score = _last_saved_score
	else:
		for entry in _current_entries:
			if bool(entry.get("is_player", false)):
				best_score = int(entry.get("score", 0))
				break

	if best_score_label:
		best_score_label.text = str(best_score)
	if best_rank_label:
		best_rank_label.text = ("Rank #%d" % _last_player_rank) if _last_player_rank > 0 else "No player score yet"

	if scroll_container:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(scroll_container, "scroll_vertical", 0, 0.18)


func _build_entry_card(rank: int, entry: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 72)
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

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	var rank_label := Label.new()
	rank_label.custom_minimum_size = Vector2(82, 0)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rank_label.text = "👑 #1" if rank == 1 else "#%d" % rank
	rank_label.modulate = rank_color
	rank_label.add_theme_font_size_override("font_size", 24 if rank <= 3 else 20)
	row.add_child(rank_label)

	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text = str(entry.get("name", DEFAULT_PLAYER_NAME))
	if bool(entry.get("is_player", false)):
		name_label.text += "  [YOU]"
	name_label.add_theme_font_size_override("font_size", 24 if rank <= 3 else 20)
	name_label.modulate = Color("#a6f7ff") if bool(entry.get("is_player", false)) else Color("#f3f7ff")
	row.add_child(name_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var score_label := Label.new()
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.text = str(int(entry.get("score", 0)))
	score_label.add_theme_font_size_override("font_size", 24 if rank <= 3 else 20)
	score_label.modulate = Color("#39f3ff") if bool(entry.get("is_player", false)) else Color("#d9e3ff")
	row.add_child(score_label)

	return panel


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
	if not button.button_down.is_connected(_on_button_pressed_visual.bind(button)):
		button.button_down.connect(_on_button_pressed_visual.bind(button))
	if not button.button_up.is_connected(_on_button_released_visual.bind(button)):
		button.button_up.connect(_on_button_released_visual.bind(button))


func _animate_button(button: Button, target_scale: Vector2, target_color: Color, duration: float, bounce: bool = false) -> void:
	if _button_tweens.has(button) and is_instance_valid(_button_tweens[button]):
		_button_tweens[button].kill()

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK if bounce else Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, duration)
	tween.parallel().tween_property(button, "modulate", target_color, duration)
	_button_tweens[button] = tween


func _on_button_hovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 1.05, Color(0.86, 0.98, 1.0, 1.0), 0.12)


func _on_button_unhovered(button: Button) -> void:
	_animate_button(button, Vector2.ONE, Color.WHITE, 0.12)


func _on_button_pressed_visual(button: Button) -> void:
	_animate_button(button, Vector2.ONE * 0.94, Color(0.74, 0.88, 1.0, 1.0), 0.06)


func _on_button_released_visual(button: Button) -> void:
	var target_scale := Vector2.ONE * (1.05 if _is_pointer_over_button(button) else 1.0)
	var target_color := Color(0.86, 0.98, 1.0, 1.0) if _is_pointer_over_button(button) else Color.WHITE
	_animate_button(button, target_scale, target_color, 0.16, true)


func _is_pointer_over_button(button: Button) -> bool:
	if button == null or not is_instance_valid(button) or not button.is_inside_tree():
		return false
	var viewport := button.get_viewport()
	if viewport == null:
		return false
	return button.get_global_rect().has_point(viewport.get_mouse_position())


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_play_again_pressed() -> void:
	get_tree().change_scene_to_file(GAMEPLAY_SCENE)
