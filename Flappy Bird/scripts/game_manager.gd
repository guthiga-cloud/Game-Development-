extends Node
## Central game state, scoring, difficulty scaling, and persistence manager.

enum GameState {
	MENU,
	READY,
	PLAYING,
	DYING,
	GAME_OVER,
}

signal state_changed(new_state: GameState)
signal score_changed(new_score: int)
signal best_score_changed(new_best_score: int)
signal new_best_achieved(best_score: int)

const SAVE_PATH := "user://save_data.cfg"
const SAVE_SECTION := "scores"
const SAVE_KEY_BEST := "best_score"

var current_state: GameState = GameState.MENU
var score: int = 0
var best_score: int = 0
var is_new_best_this_run: bool = false


func _ready() -> void:
	load_best_score()


func set_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	state_changed.emit(current_state)


func start_new_run() -> void:
	score = 0
	is_new_best_this_run = false
	score_changed.emit(score)
	set_state(GameState.READY)


func begin_playing() -> void:
	if current_state == GameState.READY:
		set_state(GameState.PLAYING)


func trigger_death() -> void:
	if current_state != GameState.PLAYING:
		return
	set_state(GameState.DYING)


func trigger_game_over() -> void:
	if current_state == GameState.GAME_OVER:
		return
	set_state(GameState.GAME_OVER)


func go_to_menu() -> void:
	score = 0
	is_new_best_this_run = false
	score_changed.emit(score)
	set_state(GameState.MENU)


func add_score(points: int = 1) -> void:
	if current_state != GameState.PLAYING:
		return
	score += points
	score_changed.emit(score)
	if score > best_score:
		best_score = score
		is_new_best_this_run = true
		save_best_score()
		best_score_changed.emit(best_score)
		new_best_achieved.emit(best_score)


func get_difficulty_factor() -> float:
	## Returns a smooth 0.0 -> 1.0 difficulty factor as score progresses from 0 to 40.
	return clampf(float(score) / 40.0, 0.0, 1.0)


func get_pipe_speed() -> float:
	return lerpf(165.0, 255.0, get_difficulty_factor())


func get_pipe_gap() -> float:
	return lerpf(168.0, 128.0, get_difficulty_factor())


func get_spawn_interval() -> float:
	return lerpf(1.65, 1.18, get_difficulty_factor())


func save_best_score() -> void:
	var config := ConfigFile.new()
	config.set_value(SAVE_SECTION, SAVE_KEY_BEST, best_score)
	var err := config.save(SAVE_PATH)
	if err != OK:
		push_warning("GameManager: Failed to save best score to %s (err=%d)" % [SAVE_PATH, err])


func load_best_score() -> void:
	var config := ConfigFile.new()
	var err := config.load(SAVE_PATH)
	if err == OK:
		best_score = int(config.get_value(SAVE_SECTION, SAVE_KEY_BEST, 0))
	else:
		best_score = 0
	best_score_changed.emit(best_score)
