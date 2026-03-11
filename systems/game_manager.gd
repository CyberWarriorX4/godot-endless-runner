extends Node

signal score_changed(score: int)

@export var coin_spawner_path: NodePath

var score: int = 0

@onready var _coin_spawner: Node = get_node_or_null(coin_spawner_path)

func _ready() -> void:
	if _coin_spawner and _coin_spawner.has_signal("coin_spawned"):
		_coin_spawner.coin_spawned.connect(_on_coin_spawned)

	emit_signal("score_changed", score)

func _on_coin_spawned(coin: Area2D) -> void:
	if coin == null or not coin.has_signal("collected"):
		return

	coin.collected.connect(_on_coin_collected)

func _on_coin_collected(value: int) -> void:
	score += value
	emit_signal("score_changed", score)
