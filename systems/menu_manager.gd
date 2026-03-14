extends Node
class_name MenuManager

## Handles menu UI scene navigation with smooth fade transitions.
## Godot 4.4 compatible.

signal menu_changed(previous_menu: StringName, current_menu: StringName)

@export var transition_duration: float = 0.25
@export var ui_container_path: NodePath

@export_group("Menu Scenes")
@export var main_menu_scene: PackedScene
@export var shop_scene: PackedScene
@export var leaderboard_scene: PackedScene
@export var settings_scene: PackedScene

@export_group("Optional Overlay")
@export var fade_overlay_path: NodePath

var _ui_container: Node
var _fade_overlay: CanvasItem
var _current_menu_key: StringName = &""
var _current_menu_instance: Node
var _menu_scenes: Dictionary = {}
var _is_transitioning: bool = false

func _ready() -> void:
	_ui_container = get_node_or_null(ui_container_path)
	if _ui_container == null:
		push_error("MenuManager: ui_container_path is not assigned or invalid.")
		return

	_fade_overlay = get_node_or_null(fade_overlay_path) as CanvasItem
	if _fade_overlay != null:
		_fade_overlay.modulate.a = 0.0

	_menu_scenes = {
		&"main_menu": main_menu_scene,
		&"shop": shop_scene,
		&"leaderboard": leaderboard_scene,
		&"settings": settings_scene,
	}

	go_to_main_menu()

func go_to_main_menu() -> void:
	request_menu(&"main_menu")

func go_to_shop() -> void:
	request_menu(&"shop")

func go_to_leaderboard() -> void:
	request_menu(&"leaderboard")

func go_to_settings() -> void:
	request_menu(&"settings")


func get_current_menu_instance() -> Node:
	return _current_menu_instance

func request_menu(menu_key: StringName) -> void:
	if _is_transitioning:
		return
	if menu_key == _current_menu_key:
		return
	if AudioManager != null and _current_menu_key != &"":
		AudioManager.play_menu_transition()

	var target_scene: PackedScene = _menu_scenes.get(menu_key)
	if target_scene == null:
		push_error("MenuManager: Missing scene assignment for menu key '%s'." % menu_key)
		return

	_transition_to_menu(menu_key, target_scene)

func _transition_to_menu(menu_key: StringName, target_scene: PackedScene) -> void:
	_is_transitioning = true
	var previous_menu_key: StringName = _current_menu_key
	await _fade_out_current()
	await _unload_current_menu()
	_load_menu(previous_menu_key, menu_key, target_scene)
	await _fade_in_current()
	_is_transitioning = false

func _fade_out_current() -> void:
	if _fade_overlay != null:
		var tween: Tween = create_tween()
		tween.tween_property(_fade_overlay, "modulate:a", 1.0, transition_duration)
		await tween.finished
		return

	if _current_menu_instance is CanvasItem:
		var current_canvas: CanvasItem = _current_menu_instance
		current_canvas.modulate.a = 1.0
		var tween_canvas: Tween = create_tween()
		tween_canvas.tween_property(current_canvas, "modulate:a", 0.0, transition_duration)
		await tween_canvas.finished

func _fade_in_current() -> void:
	if _fade_overlay != null:
		var tween: Tween = create_tween()
		tween.tween_property(_fade_overlay, "modulate:a", 0.0, transition_duration)
		await tween.finished
		return

	if _current_menu_instance is CanvasItem:
		var current_canvas: CanvasItem = _current_menu_instance
		current_canvas.modulate.a = 0.0
		var tween_canvas: Tween = create_tween()
		tween_canvas.tween_property(current_canvas, "modulate:a", 1.0, transition_duration)
		await tween_canvas.finished

func _unload_current_menu() -> void:
	if _current_menu_instance == null:
		return

	if is_instance_valid(_current_menu_instance):
		_current_menu_instance.queue_free()
		await _current_menu_instance.tree_exited

	_current_menu_instance = null

func _load_menu(previous_menu_key: StringName, menu_key: StringName, menu_scene: PackedScene) -> void:
	_current_menu_instance = menu_scene.instantiate()
	_ui_container.add_child(_current_menu_instance)
	_current_menu_key = menu_key
	_connect_return_button(_current_menu_instance)
	menu_changed.emit(previous_menu_key, menu_key)

func _connect_return_button(root: Node) -> void:
	if _current_menu_key == &"main_menu":
		return

	var return_button: BaseButton = _find_return_button(root)
	if return_button == null:
		return

	if not return_button.pressed.is_connected(go_to_main_menu):
		return_button.pressed.connect(go_to_main_menu)

func _find_return_button(root: Node) -> BaseButton:
	if root is BaseButton and (root.name == "ReturnButton" or root.is_in_group("menu_return_button")):
		return root as BaseButton

	for child: Node in root.get_children():
		var found: BaseButton = _find_return_button(child)
		if found != null:
			return found

	return null
