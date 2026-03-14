extends ParallaxBackground
class_name BackgroundController

@export var base_run_speed: float = 260.0
@export var speed_scale: float = 1.0

var _difficulty_multiplier: float = 1.0
var _current_speed: float = 260.0
var _active: bool = true

@onready var _difficulty_manager: DifficultyManager = get_node_or_null("../DifficultyManager") as DifficultyManager
@onready var _game_manager: GameManager = get_node_or_null("../GameManager") as GameManager
@onready var _player: RunnerPlayer = get_node_or_null("../Player") as RunnerPlayer

func _ready() -> void:
	if _player != null:
		base_run_speed = _player.forward_speed
	_current_speed = base_run_speed
	if _difficulty_manager != null:
		_difficulty_manager.difficulty_updated.connect(_on_difficulty_updated)
		_difficulty_multiplier = _difficulty_manager.multiplier
	if _game_manager != null:
		_game_manager.run_started.connect(_on_run_started)
		_game_manager.game_over.connect(_on_game_over)
		_game_manager.run_speed_changed.connect(_on_run_speed_changed)

func _process(delta: float) -> void:
	if not _active:
		return
	scroll_offset.x += (_current_speed * speed_scale) * delta

func _on_difficulty_updated(multiplier: float) -> void:
	_difficulty_multiplier = multiplier
	_current_speed = base_run_speed * _difficulty_multiplier

func _on_run_speed_changed(speed: float) -> void:
	_current_speed = speed

func _on_run_started() -> void:
	_active = true

func _on_game_over(_final_score: int, _coins: int) -> void:
	_active = false
