extends Node2D
## Main game scene controller: manages scrolling world, input routing, collisions, and state transitions.

const VIEWPORT_WIDTH := 480.0
const GROUND_TILE_WIDTH := 96.0
const CLOUD_SPEEDS := [22.0, 34.0, 18.0]

var _ground_scroll_offset: float = 0.0
var _shake_intensity: float = 0.0
var _rng := RandomNumberGenerator.new()

@onready var camera: Camera2D = $Camera2D
@onready var clouds_container: Node2D = $Clouds
@onready var pipe_spawner: Node2D = $PipeSpawner
@onready var ground_sprite: Sprite2D = $Ground/GroundSprite
@onready var ground_area: Area2D = $Ground
@onready var ceiling_area: Area2D = $CeilingBoundary
@onready var bird: CharacterBody2D = $Bird
@onready var ui_manager: CanvasLayer = $UIManager


func _ready() -> void:
	_rng.randomize()

	bird.died.connect(_on_bird_died)
	bird.death_animation_finished.connect(_on_bird_death_animation_finished)

	pipe_spawner.pipe_hit.connect(_on_obstacle_hit)
	pipe_spawner.pipe_scored.connect(_on_pipe_scored)

	ground_area.body_entered.connect(_on_boundary_body_entered)
	ceiling_area.body_entered.connect(_on_boundary_body_entered)

	ui_manager.play_requested.connect(_on_play_requested)
	ui_manager.restart_requested.connect(_on_restart_requested)
	ui_manager.main_menu_requested.connect(_on_main_menu_requested)

	GameManager.go_to_menu()
	bird.reset_bird()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flap"):
		match GameManager.current_state:
			GameManager.GameState.READY:
				GameManager.begin_playing()
				pipe_spawner.start_spawning()
				bird.flap()
			GameManager.GameState.PLAYING:
				bird.flap()
	elif event.is_action_pressed("restart"):
		if GameManager.current_state == GameManager.GameState.GAME_OVER:
			_restart_game()


func _process(delta: float) -> void:
	_update_clouds(delta)
	_update_ground(delta)
	_update_camera_shake(delta)


func _update_clouds(delta: float) -> void:
	var cloud_nodes := clouds_container.get_children()
	for i in range(cloud_nodes.size()):
		var cloud := cloud_nodes[i] as Node2D
		if cloud == null:
			continue
		var speed: float = CLOUD_SPEEDS[i % CLOUD_SPEEDS.size()]
		# Slow clouds slightly during game over for polish
		if GameManager.current_state == GameManager.GameState.DYING or GameManager.current_state == GameManager.GameState.GAME_OVER:
			speed *= 0.35
		cloud.position.x -= speed * delta
		if cloud.position.x < -110.0:
			cloud.position.x = VIEWPORT_WIDTH + 110.0


func _update_ground(delta: float) -> void:
	var state := GameManager.current_state
	if state == GameManager.GameState.DYING or state == GameManager.GameState.GAME_OVER:
		return
	var scroll_speed := GameManager.get_pipe_speed() if state == GameManager.GameState.PLAYING else 110.0
	_ground_scroll_offset = fmod(_ground_scroll_offset + scroll_speed * delta, GROUND_TILE_WIDTH)
	ground_sprite.position.x = -_ground_scroll_offset


func _update_camera_shake(delta: float) -> void:
	if _shake_intensity > 0.01:
		camera.offset = Vector2(
			_rng.randf_range(-_shake_intensity, _shake_intensity),
			_rng.randf_range(-_shake_intensity, _shake_intensity)
		)
		_shake_intensity = maxf(0.0, _shake_intensity - delta * 42.0)
	else:
		camera.offset = Vector2.ZERO


func _start_game() -> void:
	pipe_spawner.clear_pipes()
	bird.reset_bird()
	GameManager.start_new_run()


func _restart_game() -> void:
	_start_game()


func _return_to_menu() -> void:
	pipe_spawner.clear_pipes()
	bird.reset_bird()
	GameManager.go_to_menu()


func _on_play_requested() -> void:
	_start_game()


func _on_restart_requested() -> void:
	_restart_game()


func _on_main_menu_requested() -> void:
	_return_to_menu()


func _on_obstacle_hit() -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	bird.die()


func _on_boundary_body_entered(body: Node2D) -> void:
	if body.is_in_group("bird") and GameManager.current_state == GameManager.GameState.PLAYING:
		bird.die()


func _on_bird_died() -> void:
	GameManager.trigger_death()
	pipe_spawner.stop_spawning()
	_shake_intensity = 9.0
	ui_manager.play_hit_flash()


func _on_bird_death_animation_finished() -> void:
	if GameManager.current_state == GameManager.GameState.DYING:
		GameManager.trigger_game_over()


func _on_pipe_scored() -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	GameManager.add_score(1)
	AudioManager.play_score()
