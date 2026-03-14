extends Control
class_name LeaderboardUI

signal back_requested

@onready var return_button: Button = %ReturnButton
@onready var entries_label: RichTextLabel = %EntriesLabel

func _ready() -> void:
	return_button.pressed.connect(func() -> void:
		if AudioManager != null:
			AudioManager.play_button_click()
		back_requested.emit()
	)
	LeaderboardSystem.leaderboard_updated.connect(_on_leaderboard_updated)
	LeaderboardSystem.fetch_online_leaderboard()
	_on_leaderboard_updated(LeaderboardSystem.get_local_entries())

func _on_leaderboard_updated(entries: Array) -> void:
	entries_label.clear()
	if entries.is_empty():
		entries_label.append_text("No scores yet.")
		return

	for index: int in range(entries.size()):
		var entry: Dictionary = entries[index]
		entries_label.append_text("%d. %s - %d\n" % [index + 1, str(entry.get("name", "Runner")), int(entry.get("score", 0))])
