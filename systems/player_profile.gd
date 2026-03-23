extends Node

signal player_name_changed(new_name: String)

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_PROFILE := "profile"
const PLAYER_NAME_KEY := "player_name"
const DEFAULT_PLAYER_NAME := ""
const MIN_NAME_LENGTH := 1
const MAX_NAME_LENGTH := 18

var _config := ConfigFile.new()
var _player_name: String = DEFAULT_PLAYER_NAME


func _ready() -> void:
	_load_profile()


func has_player_name() -> bool:
	return not _player_name.is_empty()


func get_player_name() -> String:
	return _player_name


func get_player_name_or_fallback(fallback: String = "Player") -> String:
	return _player_name if has_player_name() else fallback


func set_player_name(new_name: String) -> bool:
	var sanitized_name := sanitize_player_name(new_name)
	if sanitized_name.is_empty():
		return false

	if sanitized_name == _player_name:
		return true

	_player_name = sanitized_name
	_save_profile()
	player_name_changed.emit(_player_name)
	return true


func sanitize_player_name(raw_name: String) -> String:
	var sanitized_name := raw_name.strip_edges()
	sanitized_name = sanitized_name.replace("\n", " ").replace("\r", " ").replace("\t", " ")
	while sanitized_name.contains("  "):
		sanitized_name = sanitized_name.replace("  ", " ")
	if sanitized_name.length() > MAX_NAME_LENGTH:
		sanitized_name = sanitized_name.substr(0, MAX_NAME_LENGTH).strip_edges()
	if sanitized_name.length() < MIN_NAME_LENGTH:
		return ""
	return sanitized_name


func _load_profile() -> void:
	var load_result := _config.load(SETTINGS_PATH)
	if load_result != OK:
		_player_name = DEFAULT_PLAYER_NAME
		return
	_player_name = sanitize_player_name(str(_config.get_value(SECTION_PROFILE, PLAYER_NAME_KEY, DEFAULT_PLAYER_NAME)))


func _save_profile() -> void:
	_config.set_value(SECTION_PROFILE, PLAYER_NAME_KEY, _player_name)
	var save_result := _config.save(SETTINGS_PATH)
	if save_result != OK:
		push_warning("Failed to save player profile.")
