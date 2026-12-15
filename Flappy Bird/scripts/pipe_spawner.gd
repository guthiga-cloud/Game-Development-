extends Node2D
## Spawns pipe pairs on a Timer with fair vertical gap randomization and difficulty scaling.

signal pipe_hit
signal pipe_scored

const PIPE_SCENE: PackedScene = preload("res://scenes/Pipe.tscn")
const SPAWN_X := 540.0
const MIN_GAP_Y := 175.0
const MAX_GAP_Y := 495.0
const MAX_VERTICAL_STEP := 190.0

var _last_gap_y: float = 340.0
var _rng := RandomNumberGenerator.new()

@onready var spawn_timer: Timer = $SpawnTimer
@onready var pipes_container: Node2D = $PipesContainer


func _ready() -> void:
	_rng.randomize()
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)


func start_spawning() -> void:
	_last_gap_y = 340.0
	spawn_timer.stop()
	# Slight head start for the first pipe so action starts promptly
	spawn_timer.wait_time = 0.9
	spawn_timer.start()


func stop_spawning() -> void:
	spawn_timer.stop()
	for child in pipes_container.get_children():
		if child.has_method("stop_moving"):
			child.stop_moving()


func clear_pipes() -> void:
	spawn_timer.stop()
	for child in pipes_container.get_children():
		child.queue_free()


func spawn_pipe() -> Node2D:
	var pipe := PIPE_SCENE.instantiate() as Node2D
	var min_y := maxf(MIN_GAP_Y, _last_gap_y - MAX_VERTICAL_STEP)
	var max_y := minf(MAX_GAP_Y, _last_gap_y + MAX_VERTICAL_STEP)
	var gap_y := _rng.randf_range(min_y, max_y)
	_last_gap_y = gap_y

	pipe.position = Vector2(SPAWN_X, gap_y)
	pipes_container.add_child(pipe)
	pipe.setup(gap_y, GameManager.get_pipe_gap(), GameManager.get_pipe_speed())
	pipe.bird_hit.connect(_on_pipe_bird_hit)
	pipe.score_passed.connect(_on_pipe_score_passed)

	# Keep spawn cadence synced with current difficulty
	spawn_timer.wait_time = GameManager.get_spawn_interval()
	return pipe


func get_active_pipe_count() -> int:
	return pipes_container.get_child_count()


func _on_spawn_timer_timeout() -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		spawn_timer.stop()
		return
	spawn_pipe()


func _on_pipe_bird_hit() -> void:
	pipe_hit.emit()


func _on_pipe_score_passed() -> void:
	pipe_scored.emit()
