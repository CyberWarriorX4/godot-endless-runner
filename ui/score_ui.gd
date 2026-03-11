extends CanvasLayer

@export var game_manager_path: NodePath
@export var score_label_path: NodePath

@onready var _game_manager: Node = get_node_or_null(game_manager_path)
@onready var _score_label: Label = get_node_or_null(score_label_path) as Label

func _ready() -> void:
	if _game_manager and _game_manager.has_signal("score_changed"):
		_game_manager.score_changed.connect(_on_score_changed)

func _on_score_changed(score: int) -> void:
	if _score_label:
		_score_label.text = "Score: %d" % score
