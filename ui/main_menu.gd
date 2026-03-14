extends Control

@onready var menu_manager: MenuManager = $MenuManager

func _ready() -> void:
	menu_manager.menu_changed.connect(_on_menu_changed)
	_connect_menu_signals(menu_manager.get_current_menu_instance())
	if AudioManager != null:
		AudioManager.play_menu_music()

func _on_menu_changed(_previous_menu: StringName, _current_menu: StringName) -> void:
	_connect_menu_signals(menu_manager.get_current_menu_instance())

func _connect_menu_signals(menu_node: Node) -> void:
	if menu_node == null:
		return

	if menu_node is MenuHomeUI:
		var home_ui: MenuHomeUI = menu_node
		if not home_ui.play_requested.is_connected(_on_play_requested):
			home_ui.play_requested.connect(_on_play_requested)
		if not home_ui.shop_requested.is_connected(menu_manager.go_to_shop):
			home_ui.shop_requested.connect(menu_manager.go_to_shop)
		if not home_ui.leaderboard_requested.is_connected(menu_manager.go_to_leaderboard):
			home_ui.leaderboard_requested.connect(menu_manager.go_to_leaderboard)
		if not home_ui.settings_requested.is_connected(menu_manager.go_to_settings):
			home_ui.settings_requested.connect(menu_manager.go_to_settings)
		if not home_ui.exit_requested.is_connected(_on_exit_requested):
			home_ui.exit_requested.connect(_on_exit_requested)
		return

	if menu_node is ShopUI:
		var shop_ui: ShopUI = menu_node
		if not shop_ui.back_requested.is_connected(menu_manager.go_to_main_menu):
			shop_ui.back_requested.connect(menu_manager.go_to_main_menu)
	elif menu_node is LeaderboardMenu:
		var leaderboard_ui: LeaderboardMenu = menu_node
		if not leaderboard_ui.back_requested.is_connected(menu_manager.go_to_main_menu):
			leaderboard_ui.back_requested.connect(menu_manager.go_to_main_menu)
	elif menu_node is SettingsMenu:
		var settings_ui: SettingsMenu = menu_node
		if not settings_ui.back_requested.is_connected(menu_manager.go_to_main_menu):
			settings_ui.back_requested.connect(menu_manager.go_to_main_menu)

func _on_play_requested() -> void:
	if AudioManager != null:
		AudioManager.stop_menu_music()
	get_tree().change_scene_to_file("res://systems/game.tscn")

func _on_exit_requested() -> void:
	get_tree().quit()
