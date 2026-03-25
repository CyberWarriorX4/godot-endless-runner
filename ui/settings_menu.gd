extends Control

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION_AUDIO: String = "audio"
const SECTION_GAMEPLAY: String = "gameplay"
const SECTION_SETTINGS: String = "settings"
const LANGUAGE_KEY: String = "language"
const CONTROL_IDS: PackedStringArray = ["touch", "keyboard", "mouse"]
const CARD_IDLE_COLOR: Color = Color(0.05, 0.07, 0.12, 0.96)
const CARD_ACTIVE_COLOR: Color = Color(0.08, 0.12, 0.18, 0.98)
const CARD_HOVER_COLOR: Color = Color(0.11, 0.16, 0.24, 0.98)
const OPTION_ACTIVE_COLOR: Color = Color(0.38, 0.94, 1.0, 1.0)
const OPTION_IDLE_COLOR: Color = Color(0.88, 0.9, 1.0, 1.0)

const LANGUAGE_NAMES: PackedStringArray = [
	"English",
	"Bahasa Indonesia",
	"हिन्दी",
	"中文",
	"Filipino",
	"ไทย",
	"日本語",
	"한국어",
	"Português (Brasil)"
]

@onready var settings_title: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/Header/TitleBlock/SettingsTitle")
@onready var music_label: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/MusicCard/CardMargin/CardVBox/MusicControlRow/MusicLabel")
@onready var sfx_label: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/SFXCard/CardMargin/CardVBox/SFXControlRow/SFXLabel")
@onready var language_label: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/LanguageCard/CardMargin/CardVBox/LanguageLabel")
@onready var player_name_label: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/PlayerNameCard/CardMargin/CardVBox/PlayerNameLabel")
@onready var player_name_description: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/PlayerNameCard/CardMargin/CardVBox/PlayerNameDescription")
@onready var player_name_feedback: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/PlayerNameCard/CardMargin/CardVBox/PlayerNameRow/PlayerNameFeedback")
@onready var control_label: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/GameplayPage/GameplayContent/ControlCard/CardMargin/CardVBox/ControlLabel")

@onready var music_slider: HSlider = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/MusicCard/CardMargin/CardVBox/MusicControlRow/MusicSlider")
@onready var sfx_slider: HSlider = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/SFXCard/CardMargin/CardVBox/SFXControlRow/SFXSlider")
@onready var language_selector: OptionButton = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/LanguageCard/CardMargin/CardVBox/LanguageSelector")
@onready var player_name_input: LineEdit = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/PlayerNameCard/CardMargin/CardVBox/PlayerNameRow/PlayerNameInput")
@onready var control_selector: OptionButton = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/GameplayPage/GameplayContent/ControlCard/CardMargin/CardVBox/ControlSelector")
@onready var back_button: Button = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/BottomBar/ResetButton")
@onready var close_button: Button = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/Header/CloseButton")
@onready var tabs: TabBar = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/Tabs")
@onready var content_container: Control = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer")
@onready var center_panel: PanelContainer = get_node_or_null("RootMargin/CenterContainer/CenterPanel")
@onready var music_value_label: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/MusicCard/CardMargin/CardVBox/MusicControlRow/MusicValue")
@onready var sfx_value_label: Label = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/SFXCard/CardMargin/CardVBox/SFXControlRow/SFXValue")

@onready var audio_page: Control = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage")
@onready var gameplay_page: Control = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/GameplayPage")
@onready var system_page: Control = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage")

@onready var music_card: PanelContainer = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/MusicCard")
@onready var sfx_card: PanelContainer = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/AudioPage/AudioContent/SFXCard")
@onready var control_card: PanelContainer = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/GameplayPage/GameplayContent/ControlCard")
@onready var language_card: PanelContainer = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/LanguageCard")
@onready var player_name_card: PanelContainer = get_node_or_null("RootMargin/CenterContainer/CenterPanel/MainMargin/RootVBox/ContentContainer/SystemPage/SystemContent/PlayerNameCard")

@onready var background_music: AudioStreamPlayer = get_node_or_null("BackgroundMusic")
@onready var button_sfx: AudioStreamPlayer = get_node_or_null("ButtonSFX")

var _config: ConfigFile = ConfigFile.new()
var _hover_tweens: Dictionary = {}
var _panel_tween: Tween
var _active_tab: int = 0


func _ready() -> void:
	TranslationManager.load_translations()
	TranslationManager.apply_saved_language()

	_setup_sliders()
	_setup_player_name_input()
	_setup_selectors()
	_setup_tabs()
	_load_settings()
	_connect_signals()
	_setup_feedback()
	_apply_translations()
	_apply_current_tab_visuals()
	_play_background_music()
	_fade_in_panel()


func _tr(key: String) -> String:
	return TranslationManager.get_translation(TranslationServer.get_locale(), key)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_apply_translations()


func _setup_sliders() -> void:
	if music_slider:
		music_slider.min_value = 0.0
		music_slider.max_value = 1.0
		music_slider.step = 0.01
	if sfx_slider:
		sfx_slider.min_value = 0.0
		sfx_slider.max_value = 1.0
		sfx_slider.step = 0.01


func _setup_player_name_input() -> void:
	if player_name_input:
		player_name_input.max_length = PlayerProfile.MAX_NAME_LENGTH


func _setup_selectors() -> void:
	if language_selector:
		language_selector.clear()
		for language_name: String in LANGUAGE_NAMES:
			language_selector.add_item(language_name)

	if control_selector:
		control_selector.clear()
		control_selector.add_item(_tr("control_touch"))
		control_selector.add_item(_tr("control_keyboard"))
		control_selector.add_item(_tr("control_mouse"))


func _setup_tabs() -> void:
	if not tabs:
		return

	tabs.clear_tabs()
	tabs.add_tab(_tr("music_volume").replace(" Volume", ""))
	tabs.add_tab(_tr("control"))
	tabs.add_tab(_tr("language"))
	tabs.current_tab = 0
	_on_tab_changed(0)


func _connect_signals() -> void:
	if music_slider and not music_slider.value_changed.is_connected(_on_music_slider_value_changed):
		music_slider.value_changed.connect(_on_music_slider_value_changed)
	if sfx_slider and not sfx_slider.value_changed.is_connected(_on_sfx_slider_value_changed):
		sfx_slider.value_changed.connect(_on_sfx_slider_value_changed)
	if language_selector and not language_selector.item_selected.is_connected(_on_language_selected):
		language_selector.item_selected.connect(_on_language_selected)
	if control_selector and not control_selector.item_selected.is_connected(_on_control_selector_item_selected):
		control_selector.item_selected.connect(_on_control_selector_item_selected)
	if back_button and not back_button.pressed.is_connected(_on_back_button_pressed):
		back_button.pressed.connect(_on_back_button_pressed)
	if close_button and not close_button.pressed.is_connected(_on_close_button_pressed):
		close_button.pressed.connect(_on_close_button_pressed)
	if tabs and not tabs.tab_changed.is_connected(_on_tab_changed):
		tabs.tab_changed.connect(_on_tab_changed)
	if player_name_input and not player_name_input.text_changed.is_connected(_on_player_name_input_changed):
		player_name_input.text_changed.connect(_on_player_name_input_changed)
	if player_name_input and not player_name_input.text_submitted.is_connected(_on_player_name_input_submitted):
		player_name_input.text_submitted.connect(_on_player_name_input_submitted)


func _setup_feedback() -> void:
	for button: Button in [back_button, close_button]:
		_setup_button_feedback(button)

	for slider: Range in [music_slider, sfx_slider]:
		_setup_hover_feedback(slider)

	for selector: Control in [language_selector, control_selector, player_name_input]:
		_setup_hover_feedback(selector)

	for card: PanelContainer in [music_card, sfx_card, control_card, language_card, player_name_card]:
		_setup_card_feedback(card)


func _load_settings() -> void:
	var load_result: int = _config.load(SETTINGS_PATH)
	if load_result != OK:
		_set_default_settings()

	var music_value: float = float(_config.get_value(SECTION_AUDIO, "music_volume", 0.7))
	var sfx_value: float = float(_config.get_value(SECTION_AUDIO, "sfx_volume", 0.8))
	var language: String = str(_config.get_value(SECTION_SETTINGS, LANGUAGE_KEY, TranslationManager.DEFAULT_LOCALE))
	var control: String = _normalize_control_id(str(_config.get_value(SECTION_GAMEPLAY, "control_method", "touch")))

	if music_slider:
		music_slider.value = clampf(music_value, 0.0, 1.0)
	if sfx_slider:
		sfx_slider.value = clampf(sfx_value, 0.0, 1.0)
	_update_value_label(music_value_label, music_value)
	_update_value_label(sfx_value_label, sfx_value)
	_set_language_by_locale(language)
	_set_control_by_id(control)
	_sync_player_name_input()

	_apply_music_volume(clampf(music_value, 0.0, 1.0))
	_apply_sfx_volume(clampf(sfx_value, 0.0, 1.0))
	_update_selector_visual(language_selector)
	_update_selector_visual(control_selector)
	_update_player_name_feedback(false)


func _set_default_settings() -> void:
	_config.set_value(SECTION_AUDIO, "music_volume", 0.7)
	_config.set_value(SECTION_AUDIO, "sfx_volume", 0.8)
	_config.set_value(SECTION_SETTINGS, LANGUAGE_KEY, TranslationManager.DEFAULT_LOCALE)
	_config.set_value(SECTION_GAMEPLAY, "control_method", "touch")
	_config.save(SETTINGS_PATH)


func _set_control_by_id(control_id: String) -> void:
	if not control_selector:
		return

	var index: int = CONTROL_IDS.find(_normalize_control_id(control_id))
	if index == -1:
		index = 0
	control_selector.select(index)


func _set_language_by_locale(locale: String) -> void:
	if not language_selector:
		return

	var index: int = TranslationManager.SUPPORTED_LOCALES.find(locale)
	if index == -1:
		index = 0
	language_selector.select(index)


func _apply_translations() -> void:
	if settings_title:
		settings_title.text = _tr("settings").to_upper()
	if music_label:
		music_label.text = _tr("music_volume")
	if sfx_label:
		sfx_label.text = _tr("sfx_volume")
	if language_label:
		language_label.text = _tr("language")
	if player_name_label:
		player_name_label.text = "Player Name"
	if player_name_description:
		player_name_description.text = "Nama yang tampil di leaderboard dan bisa diubah kapan saja."
	if control_label:
		control_label.text = _tr("control")
	if back_button:
		back_button.text = "RESET SETTINGS"

	if control_selector:
		var selected_control: int = control_selector.selected
		control_selector.set_item_text(0, _tr("control_touch"))
		control_selector.set_item_text(1, _tr("control_keyboard"))
		control_selector.set_item_text(2, _tr("control_mouse"))
		if selected_control >= 0:
			control_selector.select(selected_control)

	if tabs:
		tabs.set_tab_title(0, "Audio")
		tabs.set_tab_title(1, "Gameplay")
		tabs.set_tab_title(2, "System")

	_update_selector_visual(language_selector)
	_update_selector_visual(control_selector)
	_update_player_name_feedback(false)


func _apply_music_volume(value: float) -> void:
	if background_music:
		background_music.volume_db = linear_to_db(max(value, 0.001))


func _apply_sfx_volume(value: float) -> void:
	if button_sfx:
		button_sfx.volume_db = linear_to_db(max(value, 0.001))


func _play_background_music() -> void:
	if background_music and not background_music.playing and background_music.stream != null:
		background_music.play()


func _save_settings() -> void:
	_config.save(SETTINGS_PATH)


func _normalize_control_id(control_id: String) -> String:
	match control_id:
		"tap", "swipe":
			return "touch"
		"keyboard", "mouse", "touch":
			return control_id
		_:
			return "touch"


func _update_value_label(value_label: Label, value: float) -> void:
	if value_label:
		value_label.text = "%d%%" % int(roundf(clampf(value, 0.0, 1.0) * 100.0))


func _update_selector_visual(selector: OptionButton) -> void:
	if selector:
		selector.modulate = OPTION_ACTIVE_COLOR if selector.selected >= 0 else OPTION_IDLE_COLOR


func _set_card_state(card: PanelContainer, is_active: bool, is_hovered: bool = false) -> void:
	if not card:
		return

	var target_color: Color = CARD_IDLE_COLOR
	if is_active:
		target_color = CARD_ACTIVE_COLOR
	if is_hovered:
		target_color = CARD_HOVER_COLOR

	card.self_modulate = target_color


func _is_card_active(card: PanelContainer) -> bool:
	return (card == music_card or card == sfx_card) and _active_tab == 0 \
		or card == control_card and _active_tab == 1 \
		or (card == language_card or card == player_name_card) and _active_tab == 2


func _apply_current_tab_visuals() -> void:
	_set_card_state(music_card, _is_card_active(music_card))
	_set_card_state(sfx_card, _is_card_active(sfx_card))
	_set_card_state(control_card, _is_card_active(control_card))
	_set_card_state(language_card, _is_card_active(language_card))
	_set_card_state(player_name_card, _is_card_active(player_name_card))


func _setup_button_feedback(button: Button) -> void:
	if not button:
		return
	if not button.mouse_entered.is_connected(_on_hovered.bind(button)):
		button.mouse_entered.connect(_on_hovered.bind(button))
	if not button.mouse_exited.is_connected(_on_unhovered.bind(button)):
		button.mouse_exited.connect(_on_unhovered.bind(button))
	if not button.button_down.is_connected(_on_button_down_visual.bind(button)):
		button.button_down.connect(_on_button_down_visual.bind(button))
	if not button.button_up.is_connected(_on_button_up_visual.bind(button)):
		button.button_up.connect(_on_button_up_visual.bind(button))


func _setup_hover_feedback(control: Control) -> void:
	if not control:
		return
	if not control.mouse_entered.is_connected(_on_hovered.bind(control)):
		control.mouse_entered.connect(_on_hovered.bind(control))
	if not control.mouse_exited.is_connected(_on_unhovered.bind(control)):
		control.mouse_exited.connect(_on_unhovered.bind(control))


func _setup_card_feedback(card: PanelContainer) -> void:
	if not card:
		return
	if not card.mouse_entered.is_connected(_on_card_hovered.bind(card)):
		card.mouse_entered.connect(_on_card_hovered.bind(card))
	if not card.mouse_exited.is_connected(_on_card_unhovered.bind(card)):
		card.mouse_exited.connect(_on_card_unhovered.bind(card))


func _animate_control_scale(control: Control, target_scale: Vector2, target_modulate: Color = Color.WHITE, duration: float = 0.12) -> void:
	if _hover_tweens.has(control) and is_instance_valid(_hover_tweens[control]):
		_hover_tweens[control].kill()

	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", target_scale, duration)
	tween.parallel().tween_property(control, "modulate", target_modulate, duration)
	_hover_tweens[control] = tween



func _sync_player_name_input() -> void:
	if player_name_input:
		player_name_input.text = PlayerProfile.get_player_name()
	_update_player_name_feedback(false)


func _update_player_name_feedback(show_error: bool) -> void:
	if not player_name_feedback:
		return
	var sanitized_name := PlayerProfile.sanitize_player_name(player_name_input.text if player_name_input else "")
	if sanitized_name.is_empty():
		player_name_feedback.text = "Nama pemain wajib diisi." if show_error else "Isi nama 1-%d karakter." % PlayerProfile.MAX_NAME_LENGTH
		player_name_feedback.modulate = Color(1.0, 0.55, 0.64, 1.0) if show_error else Color(0.72, 0.78, 0.9, 0.92)
	else:
		player_name_feedback.text = "Leaderboard akan memakai nama: %s" % sanitized_name
		player_name_feedback.modulate = Color(0.55, 1.0, 0.84, 1.0)


func _save_player_name() -> void:
	if not player_name_input:
		return
	if PlayerProfile.set_player_name(player_name_input.text):
		_sync_player_name_input()
		_play_button_sfx()
	else:
		_update_player_name_feedback(true)

func _fade_in_panel() -> void:
	if not center_panel:
		return
	center_panel.modulate.a = 0.0
	center_panel.scale = Vector2.ONE * 0.96
	if _panel_tween and _panel_tween.is_running():
		_panel_tween.kill()
	_panel_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_panel_tween.tween_property(center_panel, "modulate:a", 1.0, 0.28)
	_panel_tween.parallel().tween_property(center_panel, "scale", Vector2.ONE, 0.28)


func _on_music_slider_value_changed(value: float) -> void:
	_update_value_label(music_value_label, value)
	_apply_music_volume(value)
	_config.set_value(SECTION_AUDIO, "music_volume", value)
	_save_settings()
	_play_button_sfx()


func _on_sfx_slider_value_changed(value: float) -> void:
	_update_value_label(sfx_value_label, value)
	_apply_sfx_volume(value)
	_config.set_value(SECTION_AUDIO, "sfx_volume", value)
	_save_settings()
	_play_button_sfx()


func _on_language_selected(index: int) -> void:
	if index < 0 or index >= TranslationManager.SUPPORTED_LOCALES.size():
		return

	var locale: String = TranslationManager.SUPPORTED_LOCALES[index]
	TranslationManager.set_locale(locale)
	_update_selector_visual(language_selector)
	_play_button_sfx()


func _on_player_name_input_changed(_new_text: String) -> void:
	_update_player_name_feedback(false)


func _on_player_name_input_submitted(_new_text: String) -> void:
	_save_player_name()


func _on_control_selector_item_selected(index: int) -> void:
	if index < 0 or index >= CONTROL_IDS.size():
		return

	_config.set_value(SECTION_GAMEPLAY, "control_method", CONTROL_IDS[index])
	_save_settings()
	_update_selector_visual(control_selector)
	_play_button_sfx()


func _on_back_button_pressed() -> void:
	var current_player_name := PlayerProfile.get_player_name()
	_set_default_settings()
	if not current_player_name.is_empty():
		PlayerProfile.set_player_name(current_player_name)
	_load_settings()
	TranslationManager.apply_saved_language()
	_apply_translations()
	_play_button_sfx()


func _on_close_button_pressed() -> void:
	_save_player_name()
	_play_button_sfx()
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _on_tab_changed(tab_index: int) -> void:
	_active_tab = tab_index
	if content_container:
		var visible_index: int = clampi(tab_index, 0, max(content_container.get_child_count() - 1, 0))
		for child_index: int in range(content_container.get_child_count()):
			var page := content_container.get_child(child_index) as Control
			if page:
				page.visible = child_index == visible_index
	_apply_current_tab_visuals()
	_play_button_sfx()


func _on_hovered(control: Control) -> void:
	_animate_control_scale(control, Vector2.ONE * 1.05, Color(1.0, 1.0, 1.0, 1.0))
	_play_button_sfx()


func _on_unhovered(control: Control) -> void:
	var modulate_color: Color = Color.WHITE
	if control == language_selector or control == control_selector:
		modulate_color = OPTION_ACTIVE_COLOR
	_animate_control_scale(control, Vector2.ONE, modulate_color)


func _on_button_down_visual(button: Button) -> void:
	_animate_control_scale(button, Vector2.ONE * 0.96, button.modulate, 0.06)


func _on_button_up_visual(button: Button) -> void:
	_animate_control_scale(button, Vector2.ONE * 1.05, button.modulate, 0.08)


func _on_card_hovered(card: PanelContainer) -> void:
	_set_card_state(card, _is_card_active(card), true)
	_animate_control_scale(card, Vector2.ONE * 1.01, Color.WHITE, 0.12)


func _on_card_unhovered(card: PanelContainer) -> void:
	_apply_current_tab_visuals()
	_animate_control_scale(card, Vector2.ONE, Color.WHITE, 0.12)


func _play_button_sfx() -> void:
	if button_sfx and button_sfx.stream != null:
		button_sfx.play()
