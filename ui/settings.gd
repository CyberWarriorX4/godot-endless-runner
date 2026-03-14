extends Control
class_name SettingsMenu

signal back_requested

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var return_button: Button = %ReturnButton

func _ready() -> void:
	_initialize_sliders()
	return_button.pressed.connect(func() -> void:
		if AudioManager != null:
			AudioManager.play_button_click()
		back_requested.emit()
	)
	master_slider.value_changed.connect(_on_master_slider_changed)
	music_slider.value_changed.connect(_on_music_slider_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)

func _initialize_sliders() -> void:
	master_slider.value = SettingsManager.get_master_volume()
	music_slider.value = SettingsManager.get_music_volume()
	sfx_slider.value = SettingsManager.get_sfx_volume()

func _on_master_slider_changed(value: float) -> void:
	SettingsManager.set_master_volume(value)

func _on_music_slider_changed(value: float) -> void:
	SettingsManager.set_music_volume(value)

func _on_sfx_slider_changed(value: float) -> void:
	SettingsManager.set_sfx_volume(value)
