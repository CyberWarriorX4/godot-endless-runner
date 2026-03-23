extends Control

const MAIN_MENU_SCENE := "res://ui/main_menu.tscn"
const CARD_IDLE_COLOR := Color(0.07, 0.09, 0.14, 0.96)
const CARD_HOVER_COLOR := Color(0.1, 0.14, 0.2, 0.98)
const BUTTON_HOVER_COLOR := Color(0.88, 0.98, 1.0, 1.0)

@onready var title_label: Label = get_node_or_null("RootMargin/CenterPanel/MainMargin/ContentVBox/TitleLabel")
@onready var description_label: Label = get_node_or_null("RootMargin/CenterPanel/MainMargin/ContentVBox/DescriptionLabel")
@onready var name_card: PanelContainer = get_node_or_null("RootMargin/CenterPanel/MainMargin/ContentVBox/NameCard")
@onready var name_input: LineEdit = get_node_or_null("RootMargin/CenterPanel/MainMargin/ContentVBox/NameCard/CardMargin/CardVBox/NameInput")
@onready var helper_label: Label = get_node_or_null("RootMargin/CenterPanel/MainMargin/ContentVBox/NameCard/CardMargin/CardVBox/HelperLabel")
@onready var confirm_button: Button = get_node_or_null("RootMargin/CenterPanel/MainMargin/ContentVBox/ConfirmButton")

var _hover_tweens: Dictionary = {}


func _ready() -> void:
	if PlayerProfile.has_player_name():
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
		return

	_apply_texts()
	_setup_feedback()

	if confirm_button and not confirm_button.pressed.is_connected(_on_confirm_pressed):
		confirm_button.pressed.connect(_on_confirm_pressed)
	if name_input and not name_input.text_submitted.is_connected(_on_name_submitted):
		name_input.text_submitted.connect(_on_name_submitted)
	if name_input and not name_input.text_changed.is_connected(_on_name_changed):
		name_input.text_changed.connect(_on_name_changed)
	if name_input:
		name_input.max_length = PlayerProfile.MAX_NAME_LENGTH
		name_input.grab_focus()
	_validate_name(false)


func _apply_texts() -> void:
	if title_label:
		title_label.text = "WELCOME RUNNER"
	if description_label:
		description_label.text = "Masukkan nama pemain asli untuk leaderboard. Nama ini bisa diubah lagi dari Settings."
	if helper_label:
		helper_label.text = "Gunakan 1-%d karakter." % PlayerProfile.MAX_NAME_LENGTH
	if confirm_button:
		confirm_button.text = "SIMPAN NAMA"


func _setup_feedback() -> void:
	_setup_hover_feedback(confirm_button)
	_setup_hover_feedback(name_input)
	if name_card:
		if not name_card.mouse_entered.is_connected(_on_card_hovered):
			name_card.mouse_entered.connect(_on_card_hovered)
		if not name_card.mouse_exited.is_connected(_on_card_unhovered):
			name_card.mouse_exited.connect(_on_card_unhovered)


func _setup_hover_feedback(control: Control) -> void:
	if not control:
		return
	if not control.mouse_entered.is_connected(_on_hovered.bind(control)):
		control.mouse_entered.connect(_on_hovered.bind(control))
	if not control.mouse_exited.is_connected(_on_unhovered.bind(control)):
		control.mouse_exited.connect(_on_unhovered.bind(control))


func _animate_control(control: Control, target_scale: Vector2, target_modulate: Color, duration: float = 0.12) -> void:
	if _hover_tweens.has(control) and is_instance_valid(_hover_tweens[control]):
		_hover_tweens[control].kill()
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", target_scale, duration)
	tween.parallel().tween_property(control, "modulate", target_modulate, duration)
	_hover_tweens[control] = tween


func _validate_name(show_error: bool) -> bool:
	var candidate := ""
	if name_input:
		candidate = PlayerProfile.sanitize_player_name(name_input.text)
	var is_valid := not candidate.is_empty()
	if helper_label:
		if is_valid:
			helper_label.text = "Nama akan tampil di leaderboard sebagai %s." % candidate
			helper_label.modulate = Color(0.55, 1.0, 0.84, 1.0)
		elif show_error:
			helper_label.text = "Nama pemain wajib diisi sebelum lanjut bermain."
			helper_label.modulate = Color(1.0, 0.55, 0.64, 1.0)
		else:
			helper_label.text = "Gunakan 1-%d karakter." % PlayerProfile.MAX_NAME_LENGTH
			helper_label.modulate = Color(0.72, 0.78, 0.9, 0.92)
	if confirm_button:
		confirm_button.disabled = not is_valid
	return is_valid


func _submit_name() -> void:
	if not _validate_name(true):
		if name_input:
			name_input.grab_focus()
		return
	if PlayerProfile.set_player_name(name_input.text):
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_confirm_pressed() -> void:
	_submit_name()


func _on_name_submitted(_new_text: String) -> void:
	_submit_name()


func _on_name_changed(_new_text: String) -> void:
	_validate_name(false)


func _on_hovered(control: Control) -> void:
	var modulate_color := BUTTON_HOVER_COLOR if control == confirm_button else Color.WHITE
	_animate_control(control, Vector2.ONE * 1.03, modulate_color)


func _on_unhovered(control: Control) -> void:
	_animate_control(control, Vector2.ONE, Color.WHITE)


func _on_card_hovered() -> void:
	if name_card:
		name_card.self_modulate = CARD_HOVER_COLOR


func _on_card_unhovered() -> void:
	if name_card:
		name_card.self_modulate = CARD_IDLE_COLOR
