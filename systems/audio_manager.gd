extends Node
class_name AudioManager

const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const SAMPLE_RATE: int = 44100

const SOUND_BUTTON_CLICK: StringName = &"button_click"
const SOUND_MENU_TRANSITION: StringName = &"menu_transition"
const SOUND_COIN: StringName = &"coin_collect"
const SOUND_JUMP: StringName = &"player_jump"
const SOUND_HIT: StringName = &"player_hit"
const SOUND_GAME_OVER: StringName = &"game_over"

var _sfx_streams: Dictionary = {}
var _sfx_cooldowns: Dictionary = {
	SOUND_BUTTON_CLICK: 0.06,
	SOUND_MENU_TRANSITION: 0.1,
	SOUND_COIN: 0.04,
	SOUND_JUMP: 0.08,
	SOUND_HIT: 0.2,
	SOUND_GAME_OVER: 0.25,
}
var _last_sfx_time: Dictionary = {}

var _music_player: AudioStreamPlayer
var _music_active: bool = false

func _ready() -> void:
	_setup_audio_buses()
	_create_players()
	_build_sfx_library()
	_build_menu_music()
	_apply_saved_volumes()

func play_button_click() -> void:
	play_sfx(SOUND_BUTTON_CLICK)

func play_menu_transition() -> void:
	play_sfx(SOUND_MENU_TRANSITION)

func play_coin_collect() -> void:
	play_sfx(SOUND_COIN)

func play_jump() -> void:
	play_sfx(SOUND_JUMP)

func play_hit_obstacle() -> void:
	play_sfx(SOUND_HIT)

func play_game_over() -> void:
	play_sfx(SOUND_GAME_OVER)

func play_menu_music() -> void:
	if _music_player == null or _music_player.stream == null:
		return
	if _music_active:
		return
	_music_active = true
	_music_player.play()

func stop_menu_music() -> void:
	_music_active = false
	if _music_player != null:
		_music_player.stop()

func play_sfx(sound_key: StringName) -> void:
	var stream: AudioStream = _sfx_streams.get(sound_key)
	if stream == null:
		return
	if _is_on_cooldown(sound_key):
		return

	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = BUS_SFX
	add_child(player)
	player.finished.connect(player.queue_free)
	_last_sfx_time[sound_key] = Time.get_ticks_msec() * 0.001
	player.play()

func _is_on_cooldown(sound_key: StringName) -> bool:
	var now: float = Time.get_ticks_msec() * 0.001
	var last_time: float = float(_last_sfx_time.get(sound_key, -1000.0))
	var cooldown: float = float(_sfx_cooldowns.get(sound_key, 0.0))
	return now - last_time < cooldown

func _setup_audio_buses() -> void:
	_ensure_bus_exists(BUS_MUSIC)
	_ensure_bus_exists(BUS_SFX)

func _ensure_bus_exists(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus(AudioServer.bus_count)
	var new_index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(new_index, bus_name)
	AudioServer.set_bus_send(new_index, &"Master")

func _create_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)

func _build_sfx_library() -> void:
	_sfx_streams[SOUND_BUTTON_CLICK] = _create_tone_stream(930.0, 0.07, 0.27, 0.018)
	_sfx_streams[SOUND_MENU_TRANSITION] = _create_dual_tone_stream(520.0, 780.0, 0.16, 0.22)
	_sfx_streams[SOUND_COIN] = _create_dual_tone_stream(1180.0, 1560.0, 0.08, 0.25)
	_sfx_streams[SOUND_JUMP] = _create_dual_tone_stream(460.0, 690.0, 0.11, 0.22)
	_sfx_streams[SOUND_HIT] = _create_tone_stream(140.0, 0.2, 0.35, 0.02)
	_sfx_streams[SOUND_GAME_OVER] = _create_descend_stream([520.0, 390.0, 260.0], 0.42, 0.23)

func _build_menu_music() -> void:
	var melody: Array[float] = [440.0, 523.25, 659.25, 523.25, 392.0, 440.0, 523.25, 659.25]
	_music_player.stream = _create_loop_stream(melody, 0.24, 0.08)

func _apply_saved_volumes() -> void:
	if SettingsManager == null:
		return
	SettingsManager.set_music_volume(SettingsManager.get_music_volume())
	SettingsManager.set_sfx_volume(SettingsManager.get_sfx_volume())

func _create_tone_stream(freq: float, duration: float, amplitude: float, attack: float) -> AudioStreamWAV:
	var tones: Array[float] = [freq]
	return _create_sequence_stream(tones, duration, amplitude, attack)

func _create_dual_tone_stream(freq_a: float, freq_b: float, duration: float, amplitude: float) -> AudioStreamWAV:
	var tones: Array[float] = [freq_a, freq_b]
	return _create_sequence_stream(tones, duration * 0.5, amplitude, 0.01)

func _create_descend_stream(notes: Array[float], total_duration: float, amplitude: float) -> AudioStreamWAV:
	var per_note: float = total_duration / maxf(1.0, float(notes.size()))
	return _create_sequence_stream(notes, per_note, amplitude, 0.02)

func _create_loop_stream(notes: Array[float], note_duration: float, amplitude: float) -> AudioStreamWAV:
	var wav: AudioStreamWAV = _create_sequence_stream(notes, note_duration, amplitude, 0.02)
	var sample_count: int = int(notes.size() * note_duration * SAMPLE_RATE)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	return wav

func _create_sequence_stream(notes: Array[float], note_duration: float, amplitude: float, attack: float) -> AudioStreamWAV:
	var total_samples: int = int(maxf(1.0, float(notes.size()) * note_duration * SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)

	for i: int in range(total_samples):
		var time: float = float(i) / float(SAMPLE_RATE)
		var note_index: int = mini(int(time / note_duration), notes.size() - 1)
		var local_time: float = fmod(time, note_duration)
		var frequency: float = maxf(1.0, float(notes[note_index]))
		var envelope: float = _envelope(local_time, note_duration, attack)
		var sample: float = sin(TAU * frequency * local_time) * amplitude * envelope
		var clamped: float = clampf(sample, -1.0, 1.0)
		var sample_int: int = int(round(clamped * 32767.0))
		var byte_index: int = i * 2
		data[byte_index] = sample_int & 0xFF
		data[byte_index + 1] = (sample_int >> 8) & 0xFF

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.mix_rate = SAMPLE_RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	wav.data = data
	return wav

func _envelope(local_time: float, duration: float, attack: float) -> float:
	var attack_t: float = maxf(0.001, attack)
	var release_t: float = maxf(0.01, minf(0.06, duration * 0.35))
	if local_time < attack_t:
		return local_time / attack_t
	if local_time > duration - release_t:
		return maxf(0.0, (duration - local_time) / release_t)
	return 1.0
