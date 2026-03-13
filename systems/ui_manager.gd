extends Control

const GAMEPLAY_SCENE_PATH := "res://scenes/gameplay.tscn"
const SHOP_SCENE_PATH := "res://ui/shop_ui.tscn"
const LEADERBOARD_SCENE_PATH := "res://ui/leaderboard_ui.tscn"
const SETTINGS_SCENE_PATH := "res://ui/settings_ui.tscn"

@onready var main_menu: Control = %MainMenu
@onready var ui_layer: Control = %UILayer

var current_ui: Control

func _ready() -> void:
	main_menu.play_pressed.connect(_on_play_pressed)
	main_menu.shop_pressed.connect(func() -> void: _open_ui_scene(SHOP_SCENE_PATH))
	main_menu.leaderboard_pressed.connect(func() -> void: _open_ui_scene(LEADERBOARD_SCENE_PATH))
	main_menu.settings_pressed.connect(func() -> void: _open_ui_scene(SETTINGS_SCENE_PATH))

func _on_play_pressed() -> void:
	_clear_current_ui()
	get_tree().change_scene_to_file(GAMEPLAY_SCENE_PATH)

func _open_ui_scene(scene_path: String) -> void:
	_clear_current_ui()
	var ui_scene: PackedScene = load(scene_path)
	if ui_scene == null:
		push_error("Could not load UI scene: %s" % scene_path)
		return

	current_ui = ui_scene.instantiate() as Control
	if current_ui == null:
		push_error("UI scene is not a Control: %s" % scene_path)
		return

	ui_layer.add_child(current_ui)
	if current_ui.has_signal("close_requested"):
		current_ui.close_requested.connect(_clear_current_ui)

func _clear_current_ui() -> void:
	if current_ui == null:
		return

	current_ui.queue_free()
	current_ui = null
