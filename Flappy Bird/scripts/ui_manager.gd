extends CanvasLayer
## Coordinates MainMenu, Gameplay HUD, GameOver screen, and smooth UI transitions.

signal play_requested
signal restart_requested
signal main_menu_requested

@onready var main_menu: Control = $MainMenu
@onready var game_over: Control = $GameOver
@onready var hud: Control = $HUD
@onready var score_label: Label = $HUD/ScoreLabel
@onready var ready_prompt: Label = $HUD/ReadyPrompt
@onready var hit_flash: ColorRect = $HitFlash

@onready var menu_best_label: Label = $MainMenu/CenterContainer/VBoxContainer/BestScorePanel/BestScoreLabel
@onready var play_button: Button = $MainMenu/CenterContainer/VBoxContainer/PlayButton
@onready var sound_button: Button = $MainMenu/CenterContainer/VBoxContainer/SoundButton

@onready var final_score_value: Label = $GameOver/CenterContainer/VBoxContainer/ScoreCard/MarginContainer/VBox/ScoreRow/FinalScoreValue
@onready var best_score_value: Label = $GameOver/CenterContainer/VBoxContainer/ScoreCard/MarginContainer/VBox/BestRow/BestScoreValue
@onready var new_best_badge: Label = $GameOver/CenterContainer/VBoxContainer/ScoreCard/MarginContainer/VBox/NewBestBadge
@onready var medal_label: Label = $GameOver/CenterContainer/VBoxContainer/ScoreCard/MarginContainer/VBox/MedalLabel
@onready var restart_button: Button = $GameOver/CenterContainer/VBoxContainer/ButtonsBox/RestartButton
@onready var main_menu_button: Button = $GameOver/CenterContainer/VBoxContainer/ButtonsBox/MainMenuButton


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	sound_button.pressed.connect(_on_sound_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

	GameManager.state_changed.connect(_on_state_changed)
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.best_score_changed.connect(_on_best_score_changed)
	AudioManager.mute_changed.connect(_on_mute_changed)

	hit_flash.modulate.a = 0.0
	_update_best_score_displays(GameManager.best_score)
	_on_mute_changed(AudioManager.is_muted)
	_apply_state_visibility(GameManager.current_state, false)


func play_hit_flash() -> void:
	hit_flash.modulate.a = 0.72
	var tween := create_tween()
	tween.tween_property(hit_flash, "modulate:a", 0.0, 0.25).set_ease(Tween.EASE_OUT)


func _on_play_pressed() -> void:
	AudioManager.play_click()
	play_requested.emit()


func _on_restart_pressed() -> void:
	AudioManager.play_click()
	restart_requested.emit()


func _on_main_menu_pressed() -> void:
	AudioManager.play_click()
	main_menu_requested.emit()


func _on_sound_pressed() -> void:
	AudioManager.toggle_mute()
	if not AudioManager.is_muted:
		AudioManager.play_click()


func _on_mute_changed(is_muted: bool) -> void:
	sound_button.text = "SOUND: OFF" if is_muted else "SOUND: ON"


func _on_score_changed(new_score: int) -> void:
	score_label.text = str(new_score)
	if new_score > 0:
		score_label.pivot_offset = score_label.size * 0.5
		score_label.scale = Vector2(1.25, 1.25)
		var tween := create_tween()
		tween.tween_property(score_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_best_score_changed(new_best: int) -> void:
	_update_best_score_displays(new_best)


func _update_best_score_displays(best_value: int) -> void:
	menu_best_label.text = "BEST SCORE: %d" % best_value
	best_score_value.text = str(best_value)


func _on_state_changed(new_state: GameManager.GameState) -> void:
	_apply_state_visibility(new_state, true)


func _apply_state_visibility(state: GameManager.GameState, animate: bool) -> void:
	match state:
		GameManager.GameState.MENU:
			_update_best_score_displays(GameManager.best_score)
			hud.visible = false
			game_over.visible = false
			_show_panel(main_menu, animate)
		GameManager.GameState.READY:
			main_menu.visible = false
			game_over.visible = false
			hud.visible = true
			score_label.text = str(GameManager.score)
			ready_prompt.visible = true
			ready_prompt.modulate.a = 1.0
		GameManager.GameState.PLAYING:
			main_menu.visible = false
			game_over.visible = false
			hud.visible = true
			if ready_prompt.visible:
				if animate:
					var tween := create_tween()
					tween.tween_property(ready_prompt, "modulate:a", 0.0, 0.2)
					tween.tween_callback(func() -> void: ready_prompt.visible = false)
				else:
					ready_prompt.visible = false
		GameManager.GameState.DYING:
			main_menu.visible = false
			game_over.visible = false
			hud.visible = true
			ready_prompt.visible = false
		GameManager.GameState.GAME_OVER:
			main_menu.visible = false
			hud.visible = false
			_populate_game_over()
			_show_panel(game_over, animate)


func _populate_game_over() -> void:
	final_score_value.text = str(GameManager.score)
	best_score_value.text = str(GameManager.best_score)
	new_best_badge.visible = GameManager.is_new_best_this_run

	var medal_text := _get_medal_text(GameManager.score)
	medal_label.visible = not medal_text.is_empty()
	medal_label.text = medal_text


func _get_medal_text(final_score: int) -> String:
	if final_score >= 50:
		return "MEDAL: PLATINUM"
	if final_score >= 30:
		return "MEDAL: GOLD"
	if final_score >= 15:
		return "MEDAL: SILVER"
	if final_score >= 5:
		return "MEDAL: BRONZE"
	return ""


func _show_panel(panel: Control, animate: bool) -> void:
	panel.visible = true
	if not animate:
		panel.modulate.a = 1.0
		return
	panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.22).set_ease(Tween.EASE_OUT)
