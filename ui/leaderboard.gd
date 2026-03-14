extends Control
class_name LeaderboardMenu

signal back_requested

const PLAYER_HIGHLIGHT_COLOR: Color = Color(0.2, 0.5, 0.2, 0.35)

@onready var return_button: Button = %ReturnButton
@onready var current_score_label: Label = %CurrentScoreLabel
@onready var current_rank_label: Label = %CurrentRankLabel
@onready var list_container: VBoxContainer = %ListContainer

func _ready() -> void:
	return_button.pressed.connect(func() -> void:
		if AudioManager != null:
			AudioManager.play_button_click()
		back_requested.emit()
	)
	LeaderboardSystem.leaderboard_updated.connect(_on_leaderboard_updated)
	LeaderboardSystem.fetch_online_leaderboard()

func _on_leaderboard_updated(entries: Array, player_rank: int, player_score: int, player_name: String) -> void:
	current_score_label.text = "Current Score: %d" % player_score
	current_rank_label.text = "Rank: %s" % (str(player_rank) if player_rank > 0 else "Unranked")
	_refresh_entries(entries, player_rank, player_name, player_score)

func _refresh_entries(entries: Array, player_rank: int, player_name: String, player_score: int) -> void:
	for child: Node in list_container.get_children():
		child.queue_free()

	if entries.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No scores yet."
		list_container.add_child(empty_label)
		return

	for i: int in range(entries.size()):
		var rank: int = i + 1
		var entry: Dictionary = entries[i]
		var row: PanelContainer = _build_entry_row(rank, str(entry.get("name", "Runner")), int(entry.get("score", 0)))
		var is_current_player_row: bool = rank == player_rank \
			and str(entry.get("name", "")) == player_name \
			and int(entry.get("score", -1)) == player_score
		if is_current_player_row:
			row.self_modulate = PLAYER_HIGHLIGHT_COLOR
		list_container.add_child(row)

func _build_entry_row(rank: int, player_name: String, score: int) -> PanelContainer:
	var row := PanelContainer.new()
	row.custom_minimum_size = Vector2(0.0, 36.0)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	row.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox.add_theme_constant_override("separation", 16)
	margin.add_child(hbox)

	var rank_label := Label.new()
	rank_label.custom_minimum_size = Vector2(50, 0)
	rank_label.text = "#%d" % rank
	hbox.add_child(rank_label)

	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text = player_name
	hbox.add_child(name_label)

	var score_label := Label.new()
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.custom_minimum_size = Vector2(80, 0)
	score_label.text = str(score)
	hbox.add_child(score_label)

	return row
