extends Node
class_name LeaderboardSystem

signal leaderboard_updated(entries: Array, player_rank: int, player_score: int, player_name: String)
signal online_sync_failed(message: String)

const SAVE_PATH: String = "user://leaderboard.cfg"
const MAX_LOCAL_ENTRIES: int = 10

@export var online_enabled: bool = false
@export var leaderboard_fetch_url: String = ""
@export var leaderboard_submit_url: String = ""

var _http: HTTPRequest
var _local_entries: Array[Dictionary] = []
var _last_player_name: String = "Runner"
var _last_player_score: int = 0
var _last_player_rank: int = -1

func _ready() -> void:
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	_load_local_entries()
	_emit_update()

func submit_score(player_name: String, score: int) -> int:
	_last_player_name = player_name
	_last_player_score = score
	_last_player_rank = _add_local_entry(player_name, score)
	if online_enabled and not leaderboard_submit_url.is_empty():
		var payload := JSON.stringify({"name": player_name, "score": score})
		var headers := PackedStringArray(["Content-Type: application/json"])
		var request_error: int = _http.request(leaderboard_submit_url, headers, HTTPClient.METHOD_POST, payload)
		if request_error != OK:
			online_sync_failed.emit("Failed to submit online score. Error code: %d" % request_error)
	return _last_player_rank

func fetch_online_leaderboard() -> void:
	if not online_enabled or leaderboard_fetch_url.is_empty():
		_emit_update()
		return

	var request_error: int = _http.request(leaderboard_fetch_url)
	if request_error != OK:
		online_sync_failed.emit("Failed to fetch online leaderboard. Error code: %d" % request_error)
		_emit_update()

func get_local_entries() -> Array:
	return _local_entries.duplicate(true)

func get_last_submission() -> Dictionary:
	return {
		"name": _last_player_name,
		"score": _last_player_score,
		"rank": _last_player_rank,
	}

func _add_local_entry(player_name: String, score: int) -> int:
	_local_entries.append({"name": player_name, "score": max(score, 0)})
	_sort_and_trim_entries(_local_entries)
	_save_local_entries()
	_last_player_rank = _find_rank_for_entry(_last_player_name, _last_player_score, _local_entries)
	_emit_update()
	return _last_player_rank

func _sort_and_trim_entries(entries: Array) -> void:
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
	if entries.size() > MAX_LOCAL_ENTRIES:
		entries.resize(MAX_LOCAL_ENTRIES)

func _find_rank_for_entry(player_name: String, score: int, entries: Array) -> int:
	for index: int in range(entries.size()):
		var entry: Dictionary = entries[index]
		if str(entry.get("name", "")) == player_name and int(entry.get("score", -1)) == score:
			return index + 1
	return -1

func _load_local_entries() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		_local_entries = []
		return

	var raw_entries: Variant = config.get_value("leaderboard", "entries", [])
	if raw_entries is Array:
		_local_entries.clear()
		for raw_entry: Variant in raw_entries:
			if raw_entry is Dictionary:
				_local_entries.append({
					"name": str(raw_entry.get("name", "Runner")),
					"score": int(raw_entry.get("score", 0)),
				})
	_sort_and_trim_entries(_local_entries)

func _save_local_entries() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("leaderboard", "entries", _local_entries)
	config.save(SAVE_PATH)

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		online_sync_failed.emit("Leaderboard request failed (%d / %d)." % [result, response_code])
		_emit_update()
		return

	if body.is_empty():
		_emit_update()
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Array:
		var online_entries: Array[Dictionary] = []
		for raw_entry: Variant in parsed:
			if raw_entry is Dictionary:
				online_entries.append({
					"name": str(raw_entry.get("name", "Runner")),
					"score": int(raw_entry.get("score", 0)),
				})
		_sort_and_trim_entries(online_entries)
		var online_rank: int = _find_rank_for_entry(_last_player_name, _last_player_score, online_entries)
		leaderboard_updated.emit(online_entries.duplicate(true), online_rank, _last_player_score, _last_player_name)
		return

	_emit_update()

func _emit_update() -> void:
	leaderboard_updated.emit(get_local_entries(), _last_player_rank, _last_player_score, _last_player_name)
