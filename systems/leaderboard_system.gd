extends Node
class_name LeaderboardSystem

signal leaderboard_updated(entries: Array)
signal online_sync_failed(message: String)

const SAVE_PATH: String = "user://leaderboard.cfg"
const MAX_LOCAL_ENTRIES: int = 10

@export var online_enabled: bool = false
@export var leaderboard_fetch_url: String = ""
@export var leaderboard_submit_url: String = ""

var _http: HTTPRequest
var _local_entries: Array = []

func _ready() -> void:
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	_load_local_entries()

func submit_score(player_name: String, score: int) -> void:
	_add_local_entry(player_name, score)
	if online_enabled and not leaderboard_submit_url.is_empty():
		var payload := JSON.stringify({"name": player_name, "score": score})
		var headers := PackedStringArray(["Content-Type: application/json"])
		var request_error: int = _http.request(leaderboard_submit_url, headers, HTTPClient.METHOD_POST, payload)
		if request_error != OK:
			online_sync_failed.emit("Failed to submit online score. Error code: %d" % request_error)

func fetch_online_leaderboard() -> void:
	if not online_enabled or leaderboard_fetch_url.is_empty():
		leaderboard_updated.emit(get_local_entries())
		return

	var request_error: int = _http.request(leaderboard_fetch_url)
	if request_error != OK:
		online_sync_failed.emit("Failed to fetch online leaderboard. Error code: %d" % request_error)
		leaderboard_updated.emit(get_local_entries())

func get_local_entries() -> Array:
	return _local_entries.duplicate(true)

func _add_local_entry(player_name: String, score: int) -> void:
	_local_entries.append({"name": player_name, "score": score})
	_local_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("score", 0)) > int(b.get("score", 0)))
	if _local_entries.size() > MAX_LOCAL_ENTRIES:
		_local_entries.resize(MAX_LOCAL_ENTRIES)
	_save_local_entries()
	leaderboard_updated.emit(get_local_entries())

func _load_local_entries() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		_local_entries = []
		return

	_local_entries = config.get_value("leaderboard", "entries", [])

func _save_local_entries() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("leaderboard", "entries", _local_entries)
	config.save(SAVE_PATH)

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		online_sync_failed.emit("Leaderboard request failed (%d / %d)." % [result, response_code])
		return

	if body.is_empty():
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Array:
		leaderboard_updated.emit(parsed)
