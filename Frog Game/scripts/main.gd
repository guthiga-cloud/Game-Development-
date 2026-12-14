extends Node2D

const FROG_SCENE: PackedScene = preload("res://scenes/Frog.tscn")

const GAME_DURATION: int = 30
const STARTING_LIVES: int = 3
const POINTS_PER_HIT: int = 10

const INITIAL_SPAWN_INTERVAL: float = 0.95
const MIN_SPAWN_INTERVAL: float = 0.55
const INITIAL_FROG_LIFETIME: float = 1.9
const MIN_FROG_LIFETIME: float = 1.25
const MAX_CONCURRENT_FROGS: int = 5
const FROG_MARGIN_X: float = 82.0
const FROG_MARGIN_BOTTOM: float = 84.0
const HUD_SAFE_TOP: float = 112.0
const MIN_FROG_SPACING: float = 115.0

const BGM_PATH := "res://assets/sounds/bgm.wav"
const HIT_SFX_PATH := "res://assets/sounds/frog_hit.wav"
const CLICK_SFX_PATH := "res://assets/sounds/button_click.wav"
const GAME_OVER_SFX_PATH := "res://assets/sounds/game_over.wav"
const MISS_SFX_PATH := "res://assets/sounds/miss.wav"

const HEART_FULL_PATH := "res://assets/images/heart_full.png"
const HEART_EMPTY_PATH := "res://assets/images/heart_empty.png"

@onready var frog_container: Node2D = $PlayArea/FrogContainer
@onready var feedback_container: Node2D = $PlayArea/FeedbackContainer
@onready var spawn_timer: Timer = $SpawnTimer
@onready var game_timer: Timer = $GameTimer

@onready var top_bar_margin: MarginContainer = $HUDLayer/TopBarMargin
@onready var score_label: Label = $HUDLayer/TopBarMargin/TopBarPanel/TopBarHBox/ScorePanel/ScoreLabel
@onready var timer_label: Label = $HUDLayer/TopBarMargin/TopBarPanel/TopBarHBox/TimerPanel/TimerLabel
@onready var lives_container: HBoxContainer = $HUDLayer/TopBarMargin/TopBarPanel/TopBarHBox/LivesPanel/LivesHBox
@onready var heart_icons: Array[TextureRect] = [
	$HUDLayer/TopBarMargin/TopBarPanel/TopBarHBox/LivesPanel/LivesHBox/Heart1,
	$HUDLayer/TopBarMargin/TopBarPanel/TopBarHBox/LivesPanel/LivesHBox/Heart2,
	$HUDLayer/TopBarMargin/TopBarPanel/TopBarHBox/LivesPanel/LivesHBox/Heart3,
]

@onready var start_overlay: ColorRect = $HUDLayer/StartOverlay
@onready var start_button: Button = $HUDLayer/StartOverlay/CenterContainer/StartCard/VBoxContainer/StartButton
@onready var game_over_overlay: ColorRect = $HUDLayer/GameOverOverlay
@onready var game_over_title: Label = $HUDLayer/GameOverOverlay/CenterContainer/GameOverCard/VBoxContainer/GameOverTitle
@onready var reason_label: Label = $HUDLayer/GameOverOverlay/CenterContainer/GameOverCard/VBoxContainer/ReasonLabel
@onready var final_score_label: Label = $HUDLayer/GameOverOverlay/CenterContainer/GameOverCard/VBoxContainer/FinalScorePanel/FinalScoreLabel
@onready var stats_label: Label = $HUDLayer/GameOverOverlay/CenterContainer/GameOverCard/VBoxContainer/StatsLabel
@onready var restart_button: Button = $HUDLayer/GameOverOverlay/CenterContainer/GameOverCard/VBoxContainer/RestartButton

@onready var bgm_player: AudioStreamPlayer = $Audio/BgmPlayer
@onready var hit_player: AudioStreamPlayer = $Audio/HitPlayer
@onready var click_player: AudioStreamPlayer = $Audio/ClickPlayer
@onready var game_over_player: AudioStreamPlayer = $Audio/GameOverPlayer
@onready var miss_player: AudioStreamPlayer = $Audio/MissPlayer

var score: int = 0
var best_score: int = 0
var lives: int = STARTING_LIVES
var time_remaining: int = GAME_DURATION
var frogs_hit_count: int = 0
var is_game_active: bool = false

var _heart_full_tex: Texture2D = null
var _heart_empty_tex: Texture2D = null
var _last_touch_ms: int = -1000
var _control_tweens: Dictionary = {}


func _ready() -> void:
	randomize()
	_load_textures_safe()
	_load_audio_assets()

	start_button.pressed.connect(_on_start_button_pressed)
	restart_button.pressed.connect(_on_restart_button_pressed)
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	game_timer.timeout.connect(_on_game_timer_timeout)
	bgm_player.finished.connect(_on_bgm_finished)

	_reset_state()
	start_overlay.visible = true
	game_over_overlay.visible = false
	_update_hud()


func _load_textures_safe() -> void:
	if ResourceLoader.exists(HEART_FULL_PATH):
		_heart_full_tex = load(HEART_FULL_PATH)
	if ResourceLoader.exists(HEART_EMPTY_PATH):
		_heart_empty_tex = load(HEART_EMPTY_PATH)


func _load_audio_assets() -> void:
	_load_audio_safe(bgm_player, BGM_PATH, true)
	_load_audio_safe(hit_player, HIT_SFX_PATH)
	_load_audio_safe(click_player, CLICK_SFX_PATH)
	_load_audio_safe(game_over_player, GAME_OVER_SFX_PATH)
	_load_audio_safe(miss_player, MISS_SFX_PATH)


func _load_audio_safe(player: AudioStreamPlayer, path: String, enable_loop: bool = false) -> void:
	if player == null:
		return
	if ResourceLoader.exists(path):
		var stream := load(path) as AudioStream
		if stream != null:
			if enable_loop and stream is AudioStreamWAV:
				var wav := stream.duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.get_length() * wav.mix_rate)
				player.stream = wav
			else:
				player.stream = stream


func _play_sound_safe(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null:
		player.play()


func _on_bgm_finished() -> void:
	if is_game_active and bgm_player.stream != null:
		bgm_player.play()


func _on_start_button_pressed() -> void:
	_play_sound_safe(click_player)
	start_game()


func _on_restart_button_pressed() -> void:
	_play_sound_safe(click_player)
	start_game()


func start_game() -> void:
	_clear_all_frogs()
	_clear_all_feedback()
	_reset_state()

	is_game_active = true
	start_overlay.visible = false
	game_over_overlay.visible = false
	_update_hud()

	spawn_timer.wait_time = INITIAL_SPAWN_INTERVAL
	spawn_timer.start()
	game_timer.wait_time = 1.0
	game_timer.start()

	if bgm_player.stream != null and not bgm_player.playing:
		bgm_player.play()

	# Spawn first frog right away so gameplay feels immediately responsive
	_spawn_frog()


func _reset_state() -> void:
	score = 0
	lives = STARTING_LIVES
	time_remaining = GAME_DURATION
	frogs_hit_count = 0
	is_game_active = false
	spawn_timer.stop()
	game_timer.stop()


func _unhandled_input(event: InputEvent) -> void:
	if not is_game_active:
		return

	var click_pos: Vector2
	var is_tap := false

	if event is InputEventScreenTouch and event.pressed:
		_last_touch_ms = Time.get_ticks_msec()
		click_pos = event.position
		is_tap = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# Avoid duplicate trigger if a touch event also emulated a mouse click
		if Time.get_ticks_msec() - _last_touch_ms < 120:
			return
		click_pos = event.position
		is_tap = true

	if not is_tap:
		return

	get_viewport().set_input_as_handled()
	var world_pos := get_canvas_transform().affine_inverse() * click_pos
	_handle_playfield_click(world_pos)


func _handle_playfield_click(world_pos: Vector2) -> void:
	var target_frog := _find_topmost_frog_at(world_pos)
	if target_frog != null:
		target_frog.register_hit()
		return

	# Ignore clicks inside the top HUD band
	var hud_bottom := top_bar_margin.size.y if is_instance_valid(top_bar_margin) else 0.0
	if world_pos.y < hud_bottom:
		return

	# Empty-area click inside playfield costs 1 life
	_play_sound_safe(miss_player)
	_spawn_floating_text(world_pos, "MISS! -1", Color(1.0, 0.32, 0.32, 1.0))
	_lose_life("You clicked an empty area too many times!")


func _find_topmost_frog_at(world_pos: Vector2) -> Frog:
	var space_state := get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = world_pos
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var results := space_state.intersect_point(query, 16)
	var best_frog: Frog = null
	var best_index: int = -1

	for result in results:
		var collider = result.get("collider")
		if collider is Frog and collider.is_active():
			var idx: int = collider.get_index()
			if idx > best_index:
				best_index = idx
				best_frog = collider

	return best_frog


func _on_spawn_timer_timeout() -> void:
	if not is_game_active:
		return

	if _count_active_frogs() < MAX_CONCURRENT_FROGS:
		_spawn_frog()

	# Smoothly ramp pace as time elapses
	var progress := 1.0 - (float(time_remaining) / float(GAME_DURATION))
	spawn_timer.wait_time = lerpf(INITIAL_SPAWN_INTERVAL, MIN_SPAWN_INTERVAL, clampf(progress, 0.0, 1.0))


func _count_active_frogs() -> int:
	var count := 0
	for child in frog_container.get_children():
		if child is Frog and child.is_active():
			count += 1
	return count


func _spawn_frog() -> void:
	var spawn_pos := _get_safe_spawn_position()
	var frog := FROG_SCENE.instantiate() as Frog
	frog.position = spawn_pos
	frog_container.add_child(frog)

	frog.hit.connect(_on_frog_hit)
	frog.escaped.connect(_on_frog_escaped)

	var progress := 1.0 - (float(time_remaining) / float(GAME_DURATION))
	var lifetime := lerpf(INITIAL_FROG_LIFETIME, MIN_FROG_LIFETIME, clampf(progress, 0.0, 1.0))
	frog.setup(lifetime)


func _get_safe_spawn_position() -> Vector2:
	var vp_size := get_viewport_rect().size
	var hud_bottom := top_bar_margin.size.y if is_instance_valid(top_bar_margin) else 0.0
	var min_x := FROG_MARGIN_X
	var max_x := maxf(min_x + 10.0, vp_size.x - FROG_MARGIN_X)
	var min_y := maxf(HUD_SAFE_TOP, hud_bottom + 56.0)
	var max_y := maxf(min_y + 10.0, vp_size.y - FROG_MARGIN_BOTTOM)

	var candidate := Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))

	# Try several times to avoid overlapping currently visible frogs
	for _attempt in range(12):
		candidate = Vector2(randf_range(min_x, max_x), randf_range(min_y, max_y))
		var too_close := false
		for child in frog_container.get_children():
			if child is Frog and child.is_active():
				if child.position.distance_to(candidate) < MIN_FROG_SPACING:
					too_close = true
					break
		if not too_close:
			return candidate

	return candidate


func _on_frog_hit(frog_position: Vector2) -> void:
	if not is_game_active:
		return

	score += POINTS_PER_HIT
	frogs_hit_count += 1
	if score > best_score:
		best_score = score

	_play_sound_safe(hit_player)
	_spawn_floating_text(frog_position + Vector2(0.0, -24.0), "+%d" % POINTS_PER_HIT, Color(1.0, 0.94, 0.25, 1.0))
	_update_hud()
	_pulse_control(score_label)


func _on_frog_escaped(frog_position: Vector2) -> void:
	if not is_game_active:
		return

	_play_sound_safe(miss_player)
	_spawn_floating_text(frog_position + Vector2(0.0, -18.0), "ESCAPED! -1", Color(1.0, 0.55, 0.2, 1.0))
	_lose_life("Too many frogs escaped!")


func _lose_life(reason: String) -> void:
	if not is_game_active:
		return

	lives = maxi(0, lives - 1)
	_update_hud()
	_pulse_control(lives_container)

	if lives <= 0:
		_end_game("GAME OVER!", reason)


func _on_game_timer_timeout() -> void:
	if not is_game_active:
		return

	time_remaining = maxi(0, time_remaining - 1)
	_update_hud()

	if time_remaining <= 5 and time_remaining > 0:
		_pulse_control(timer_label)

	if time_remaining <= 0:
		_end_game("TIME'S UP!", "You survived all %d seconds!" % GAME_DURATION)


func _end_game(title_text: String, reason_text: String) -> void:
	if not is_game_active:
		return

	is_game_active = false
	spawn_timer.stop()
	game_timer.stop()
	bgm_player.stop()
	_clear_all_frogs()

	if score > best_score:
		best_score = score

	_play_sound_safe(game_over_player)

	game_over_title.text = title_text
	reason_label.text = reason_text
	final_score_label.text = "FINAL SCORE: %d" % score
	stats_label.text = "Frogs Hit: %d   |   Best Score: %d" % [frogs_hit_count, best_score]

	game_over_overlay.visible = true
	game_over_overlay.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(game_over_overlay, "modulate:a", 1.0, 0.25)


func _clear_all_frogs() -> void:
	for child in frog_container.get_children():
		if child is Frog:
			child.force_cleanup()
		else:
			child.queue_free()


func _clear_all_feedback() -> void:
	for child in feedback_container.get_children():
		child.queue_free()


func _update_hud() -> void:
	score_label.text = "SCORE: %d" % score
	timer_label.text = "TIME: %ds" % time_remaining

	if time_remaining <= 5 and is_game_active:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.32, 1.0))
	else:
		timer_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))

	for i in range(heart_icons.size()):
		if i < lives:
			if _heart_full_tex != null:
				heart_icons[i].texture = _heart_full_tex
			heart_icons[i].modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			if _heart_empty_tex != null:
				heart_icons[i].texture = _heart_empty_tex
			heart_icons[i].modulate = Color(0.75, 0.75, 0.75, 0.7)


func _pulse_control(ctrl: Control) -> void:
	if not is_instance_valid(ctrl):
		return
	var key := ctrl.get_instance_id()
	if _control_tweens.has(key):
		var old_tween: Tween = _control_tweens[key]
		if old_tween and old_tween.is_valid():
			old_tween.kill()

	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2.ONE
	var tween := create_tween()
	_control_tweens[key] = tween
	tween.tween_property(ctrl, "scale", Vector2(1.14, 1.14), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ctrl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spawn_floating_text(world_pos: Vector2, text_value: String, color: Color) -> void:
	var holder := Node2D.new()
	holder.position = world_pos
	holder.z_index = 20

	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-70.0, -18.0)
	label.size = Vector2(140.0, 36.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.18, 0.08, 0.95))
	label.add_theme_constant_override("outline_size", 6)
	holder.add_child(label)

	feedback_container.add_child(holder)

	holder.scale = Vector2(0.7, 0.7)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(holder, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "position:y", world_pos.y - 54.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(holder, "modulate:a", 0.0, 0.35).set_delay(0.22)
	tween.finished.connect(holder.queue_free)
