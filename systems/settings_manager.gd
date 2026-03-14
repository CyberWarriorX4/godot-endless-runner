extends Node
class_name SettingsManager

const SAVE_PATH: String = "user://settings.cfg"

const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"

const DEFAULT_MASTER_VOLUME: float = 1.0
const DEFAULT_MUSIC_VOLUME: float = 1.0
const DEFAULT_SFX_VOLUME: float = 1.0

var _master_volume: float = DEFAULT_MASTER_VOLUME
var _music_volume: float = DEFAULT_MUSIC_VOLUME
var _sfx_volume: float = DEFAULT_SFX_VOLUME

func _ready() -> void:
	_load_settings()
	_apply_all_bus_volumes()

func get_master_volume() -> float:
	return _master_volume

func get_music_volume() -> float:
	return _music_volume

func get_sfx_volume() -> float:
	return _sfx_volume

func set_master_volume(volume: float) -> void:
	_master_volume = clampf(volume, 0.0, 1.0)
	_apply_volume_to_bus(BUS_MASTER, _master_volume)
	_save_settings()

func set_music_volume(volume: float) -> void:
	_music_volume = clampf(volume, 0.0, 1.0)
	_apply_volume_to_bus(BUS_MUSIC, _music_volume)
	_save_settings()

func set_sfx_volume(volume: float) -> void:
	_sfx_volume = clampf(volume, 0.0, 1.0)
	_apply_volume_to_bus(BUS_SFX, _sfx_volume)
	_save_settings()

func _apply_all_bus_volumes() -> void:
	_apply_volume_to_bus(BUS_MASTER, _master_volume)
	_apply_volume_to_bus(BUS_MUSIC, _music_volume)
	_apply_volume_to_bus(BUS_SFX, _sfx_volume)

func _apply_volume_to_bus(bus_name: StringName, volume: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(volume, 0.0001)))

func _load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return

	_master_volume = clampf(float(config.get_value("audio", "master_volume", DEFAULT_MASTER_VOLUME)), 0.0, 1.0)
	_music_volume = clampf(float(config.get_value("audio", "music_volume", DEFAULT_MUSIC_VOLUME)), 0.0, 1.0)
	_sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", DEFAULT_SFX_VOLUME)), 0.0, 1.0)

func _save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "master_volume", _master_volume)
	config.set_value("audio", "music_volume", _music_volume)
	config.set_value("audio", "sfx_volume", _sfx_volume)
	config.save(SAVE_PATH)
