extends Control

const SETTINGS_SCENE := preload("res://scenes/ui/settings_panel.tscn")
const HISTORY_SCENE := preload("res://scenes/ui/history_panel.tscn")
const PROFILE_SCENE := preload("res://scenes/ui/profile_panel.tscn")

const DIFFICULTIES := ["beginner", "easy", "medium", "hard"]
const DIFFICULTY_LABELS := {
	"beginner": "Beginner (700)",
	"easy": "Easy (1000)",
	"medium": "Medium (1350)",
	"hard": "Hard (1700)"
}
const TIME_CONTROLS := [
	{"label": "1 min (Bullet)", "minutes": 1},
	{"label": "3 min (Blitz)", "minutes": 3},
	{"label": "5 min (Blitz)", "minutes": 5},
	{"label": "10 min (Rapid)", "minutes": 10},
	{"label": "15 min (Rapid)", "minutes": 15},
	{"label": "Unlimited", "minutes": 0}
]

var _mode_btn: Button
var _diff_btn: Button
var _profile_badge: Label
var _resume_banner: PanelContainer
var _overlay_layer: Control
var _bg_time: float = 0.0


func _ready() -> void:
	theme = UITheme.create_theme()
	_build_ui()
	_refresh_dynamic_labels()
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)
	if SaveManager:
		SaveManager.profile_updated.connect(_refresh_dynamic_labels)
		SaveManager.saved_games_updated.connect(_refresh_dynamic_labels)
	# Smooth entrance fade
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_bg_time += delta
	queue_redraw()


func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), UITheme.BG_DEEP, true)

	# Subtle angled luxury chessboard mosaic in background
	var tile := 64.0
	var cols := int(ceil(sz.x / tile)) + 2
	var rows := int(ceil(sz.y / tile)) + 2
	var drift := fmod(_bg_time * 8.0, tile * 2.0)
	for r in range(rows):
		for c in range(cols):
			if (r + c) % 2 == 0:
				var x := float(c) * tile - drift
				var y := float(r) * tile - drift * 0.5
				var fade := clampf(1.0 - (Vector2(x, y).distance_to(sz * 0.5) / (sz.length() * 0.65)), 0.0, 1.0)
				draw_rect(Rect2(x, y, tile, tile), Color(0.11, 0.14, 0.21, 0.22 * fade), true)

	# Subtle golden radial glow top-right
	var glow_pos := Vector2(sz.x * 0.78, sz.y * 0.22)
	for i in range(6):
		var radius := 360.0 - float(i) * 52.0
		draw_circle(glow_pos, radius, Color(0.867, 0.678, 0.255, 0.018))


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 20)
	margin.add_child(main_vb)

	# Top Brand Bar
	var top_bar := HBoxContainer.new()
	main_vb.add_child(top_bar)

	var brand_vb := VBoxContainer.new()
	brand_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(brand_vb)

	var title := Label.new()
	title.text = "♔  CHESS MASTER"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	brand_vb.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "2D & 3D Tournament Chess  •  Offline AI & Local Multiplayer"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	brand_vb.add_child(subtitle)

	var profile_pill := PanelContainer.new()
	profile_pill.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.ACCENT_GOLD, 20, 1, 18, 10))
	top_bar.add_child(profile_pill)

	_profile_badge = Label.new()
	_profile_badge.add_theme_font_size_override("font_size", 15)
	_profile_badge.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)
	profile_pill.add_child(_profile_badge)

	# Content Split
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 28)
	main_vb.add_child(split)

	# Left Menu Card (All 8 required actions)
	var menu_panel := PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(430, 0)
	menu_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.BORDER_SUBTLE, 18, 1, 22, 20))
	split.add_child(menu_panel)

	var menu_scroll := ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_panel.add_child(menu_scroll)

	var btn_list := VBoxContainer.new()
	btn_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_list.add_theme_constant_override("separation", 10)
	menu_scroll.add_child(btn_list)

	# 1. Play Against Computer
	var btn_ai := _make_menu_button("1.  Play Against Computer", true)
	btn_ai.pressed.connect(_open_ai_setup_dialog)
	btn_list.add_child(btn_ai)

	# 2. Local Two Player
	var btn_2p := _make_menu_button("2.  Local Two Player")
	UITheme.style_emerald_button(btn_2p)
	btn_2p.pressed.connect(_open_2p_setup_dialog)
	btn_list.add_child(btn_2p)

	# 3. Select 2D or 3D Chess
	_mode_btn = _make_menu_button("3.  Board Mode: 2D Chess")
	_mode_btn.pressed.connect(_on_toggle_view_mode)
	btn_list.add_child(_mode_btn)

	# 4. Chess Difficulty
	_diff_btn = _make_menu_button("4.  Chess Difficulty: Medium")
	_diff_btn.pressed.connect(_open_difficulty_dialog)
	btn_list.add_child(_diff_btn)

	# 5. Game History
	var btn_hist := _make_menu_button("5.  Game History")
	btn_hist.pressed.connect(_open_history_panel)
	btn_list.add_child(btn_hist)

	# 6. Settings
	var btn_settings := _make_menu_button("6.  Settings")
	btn_settings.pressed.connect(_open_settings_panel)
	btn_list.add_child(btn_settings)

	# 7. Player Profile
	var btn_profile := _make_menu_button("7.  Player Profile")
	btn_profile.pressed.connect(_open_profile_panel)
	btn_list.add_child(btn_profile)

	# 8. Exit
	var btn_exit := _make_menu_button("8.  Exit")
	UITheme.style_danger_button(btn_exit)
	btn_exit.pressed.connect(_on_exit_pressed)
	btn_list.add_child(btn_exit)

	# Right Showcase & Quick Status Panel
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 18)
	split.add_child(right_vb)

	# Resume Banner (visible when unfinished games exist)
	_resume_banner = PanelContainer.new()
	_resume_banner.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.11, 0.22, 0.18, 0.96), UITheme.ACCENT_EMERALD, 14, 1, 18, 14))
	_resume_banner.visible = false
	right_vb.add_child(_resume_banner)

	var rb_hb := HBoxContainer.new()
	rb_hb.add_theme_constant_override("separation", 12)
	_resume_banner.add_child(rb_hb)

	var rb_lbl := Label.new()
	rb_lbl.name = "ResumeLabel"
	rb_lbl.text = "Unfinished match available"
	rb_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rb_hb.add_child(rb_lbl)

	var rb_btn := Button.new()
	rb_btn.text = "Resume Match"
	UITheme.style_emerald_button(rb_btn)
	rb_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		if not SaveManager.saved_games.is_empty():
			GameState.resume_saved_match(SaveManager.saved_games[0])
	)
	rb_hb.add_child(rb_btn)

	# Feature Hero Panel
	var hero := PanelContainer.new()
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.BORDER_SUBTLE, 18, 1, 28, 24))
	right_vb.add_child(hero)

	var hero_vb := VBoxContainer.new()
	hero_vb.add_theme_constant_override("separation", 14)
	hero.add_child(hero_vb)

	var hero_title := Label.new()
	hero_title.text = "GRANDMASTER EDITION"
	hero_title.add_theme_font_size_override("font_size", 22)
	hero_title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	hero_vb.add_child(hero_title)

	var hero_desc := Label.new()
	hero_desc.text = "Switch seamlessly between crisp 2D tournament boards and interactive 3D sculpted pieces during any match without losing your board position."
	hero_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_desc.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	hero_vb.add_child(hero_desc)

	var features_grid := GridContainer.new()
	features_grid.columns = 2
	features_grid.add_theme_constant_override("h_separation", 14)
	features_grid.add_theme_constant_override("v_separation", 14)
	features_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_vb.add_child(features_grid)

	features_grid.add_child(_make_feature_tile("Complete Chess Engine", "Castling, En Passant, Promotion, 3-Fold Repetition, 50-Move Rule & Insufficient Material."))
	features_grid.add_child(_make_feature_tile("Adaptive AI Engine", "4 Difficulty Levels powered by Minimax with Alpha-Beta Pruning running asynchronously."))
	features_grid.add_child(_make_feature_tile("Hybrid 2D & 3D Modes", "Hot-swap 2D & 3D mid-game with 4 board themes, 3 piece styles & smooth camera controls."))
	features_grid.add_child(_make_feature_tile("Clocks & Persistence", "1 to 15 min & Unlimited clocks with increments, match archive, and instant save/resume."))

	# Developer Name Tag Footer
	var dev_footer := HBoxContainer.new()
	dev_footer.alignment = BoxContainer.ALIGNMENT_END
	main_vb.add_child(dev_footer)

	var dev_tag := PanelContainer.new()
	dev_tag.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.ACCENT_GOLD, 16, 1, 16, 6))
	dev_footer.add_child(dev_tag)

	var dev_lbl := Label.new()
	dev_lbl.text = "Develop by guthig-dev"
	dev_lbl.add_theme_font_size_override("font_size", 13)
	dev_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	dev_tag.add_child(dev_lbl)

	# Overlay layer for modals
	_overlay_layer = Control.new()
	_overlay_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_layer)


func _make_menu_button(label: String, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = label
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_font_size_override("font_size", 17)
	if primary:
		UITheme.style_primary_button(b)
	return b


func _make_feature_tile(title_text: String, body_text: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 12, 1, 16, 14))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var t := Label.new()
	t.text = title_text
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	vb.add_child(t)

	var b := Label.new()
	b.text = body_text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	vb.add_child(b)
	return card


func _refresh_dynamic_labels() -> void:
	if _mode_btn:
		_mode_btn.text = "3.  Select 2D or 3D Chess   [%s]" % SettingsManager.view_mode
	if _diff_btn:
		_diff_btn.text = "4.  Chess Difficulty   [%s]" % SettingsManager.ai_difficulty.capitalize()
	if _profile_badge:
		var avatars := ["♔", "♕", "♖", "♗", "♘", "♙"]
		var av_idx := clampi(int(SaveManager.profile.get("avatar_id", 0)), 0, avatars.size() - 1)
		_profile_badge.text = "%s  %s  •  ELO %d" % [
			avatars[av_idx],
			str(SaveManager.profile.get("player_name", "Grandmaster")),
			int(SaveManager.profile.get("rating", 1200))
		]
	if _resume_banner:
		_resume_banner.visible = not SaveManager.saved_games.is_empty()
		if _resume_banner.visible:
			var sg: Dictionary = SaveManager.saved_games[0]
			var lbl := _resume_banner.find_child("ResumeLabel", true, false) as Label
			if lbl:
				var m_str := "vs AI (%s)" % str(sg.get("ai_difficulty", "medium")).capitalize() if str(sg.get("game_mode", "ai")) == "ai" else "Local 2P"
				lbl.text = "Unfinished Match: %s • Move %d (%s)" % [m_str, int(sg.get("move_count", 0)), str(sg.get("view_mode", "2D"))]


func _on_settings_changed(_key: String, _val: Variant) -> void:
	_refresh_dynamic_labels()


func _on_toggle_view_mode() -> void:
	AudioManager.play_sfx("click")
	var next_mode := "3D" if SettingsManager.view_mode == "2D" else "2D"
	SettingsManager.set_setting("view_mode", next_mode)
	_refresh_dynamic_labels()


func _open_difficulty_dialog() -> void:
	AudioManager.play_sfx("click")
	var modal := _create_modal_shell("SELECT CHESS DIFFICULTY", Vector2(460, 340))
	var vb: VBoxContainer = modal["body"]

	for d in DIFFICULTIES:
		var btn := Button.new()
		btn.text = str(DIFFICULTY_LABELS[d])
		btn.custom_minimum_size = Vector2(0, 48)
		if d == SettingsManager.ai_difficulty:
			UITheme.style_primary_button(btn)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("click")
			SettingsManager.set_setting("ai_difficulty", d)
			_refresh_dynamic_labels()
			(modal["root"] as Node).queue_free()
		)
		vb.add_child(btn)


func _open_ai_setup_dialog() -> void:
	AudioManager.play_sfx("click")
	var modal := _create_modal_shell("PLAY AGAINST COMPUTER", Vector2(520, 430))
	var vb: VBoxContainer = modal["body"]

	var diff_opt := OptionButton.new()
	for i in range(DIFFICULTIES.size()):
		diff_opt.add_item(str(DIFFICULTY_LABELS[DIFFICULTIES[i]]), i)
		if DIFFICULTIES[i] == SettingsManager.ai_difficulty:
			diff_opt.selected = i
	vb.add_child(_form_row("AI Difficulty", diff_opt))

	var color_opt := OptionButton.new()
	color_opt.add_item("Play as White", 0)
	color_opt.add_item("Play as Black", 1)
	color_opt.add_item("Random Color", 2)
	vb.add_child(_form_row("Your Color", color_opt))

	var time_opt := OptionButton.new()
	for i in range(TIME_CONTROLS.size()):
		time_opt.add_item(str(TIME_CONTROLS[i]["label"]), i)
	time_opt.selected = 3 # 10 min default
	vb.add_child(_form_row("Chess Clock", time_opt))

	var inc_opt := OptionButton.new()
	var increments := [0, 2, 5, 10]
	for i in range(increments.size()):
		inc_opt.add_item("None" if increments[i] == 0 else "+%d sec / move" % increments[i], i)
	vb.add_child(_form_row("Time Increment", inc_opt))

	var view_opt := OptionButton.new()
	view_opt.add_item("2D Board", 0)
	view_opt.add_item("3D Board", 1)
	view_opt.selected = 0 if SettingsManager.view_mode == "2D" else 1
	vb.add_child(_form_row("Board View", view_opt))

	var start_btn := Button.new()
	start_btn.text = "Start Match"
	start_btn.custom_minimum_size = Vector2(0, 50)
	UITheme.style_primary_button(start_btn)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		var chosen_color := color_opt.selected
		if chosen_color == 2:
			chosen_color = randi() % 2
		var chosen_diff: String = DIFFICULTIES[diff_opt.selected]
		var chosen_view := "2D" if view_opt.selected == 0 else "3D"
		SettingsManager.set_setting("ai_difficulty", chosen_diff)
		SettingsManager.set_setting("view_mode", chosen_view)
		GameState.start_new_match({
			"game_mode": "ai",
			"ai_difficulty": chosen_diff,
			"player_color": chosen_color,
			"time_control_minutes": int(TIME_CONTROLS[time_opt.selected]["minutes"]),
			"time_increment_seconds": increments[inc_opt.selected],
			"view_mode": chosen_view
		})
	)
	vb.add_child(start_btn)


func _open_2p_setup_dialog() -> void:
	AudioManager.play_sfx("click")
	var modal := _create_modal_shell("LOCAL TWO PLAYER MATCH", Vector2(520, 390))
	var vb: VBoxContainer = modal["body"]

	var time_opt := OptionButton.new()
	for i in range(TIME_CONTROLS.size()):
		time_opt.add_item(str(TIME_CONTROLS[i]["label"]), i)
	time_opt.selected = 3
	vb.add_child(_form_row("Chess Clock", time_opt))

	var inc_opt := OptionButton.new()
	var increments := [0, 2, 5, 10]
	for i in range(increments.size()):
		inc_opt.add_item("None" if increments[i] == 0 else "+%d sec / move" % increments[i], i)
	vb.add_child(_form_row("Time Increment", inc_opt))

	var view_opt := OptionButton.new()
	view_opt.add_item("2D Board", 0)
	view_opt.add_item("3D Board", 1)
	view_opt.selected = 0 if SettingsManager.view_mode == "2D" else 1
	vb.add_child(_form_row("Board View", view_opt))

	var rotate_chk := CheckButton.new()
	rotate_chk.button_pressed = SettingsManager.auto_rotate_2p
	vb.add_child(_form_row("Auto-Rotate Board Each Turn", rotate_chk))

	var start_btn := Button.new()
	start_btn.text = "Start Local 2P Match"
	start_btn.custom_minimum_size = Vector2(0, 50)
	UITheme.style_emerald_button(start_btn)
	start_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		var chosen_view := "2D" if view_opt.selected == 0 else "3D"
		SettingsManager.set_setting("view_mode", chosen_view)
		SettingsManager.set_setting("auto_rotate_2p", rotate_chk.button_pressed)
		GameState.start_new_match({
			"game_mode": "local_2p",
			"ai_difficulty": "medium",
			"player_color": 0,
			"time_control_minutes": int(TIME_CONTROLS[time_opt.selected]["minutes"]),
			"time_increment_seconds": increments[inc_opt.selected],
			"view_mode": chosen_view,
			"auto_rotate_2p": rotate_chk.button_pressed
		})
	)
	vb.add_child(start_btn)


func _create_modal_shell(title_text: String, min_size: Vector2) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.78)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.ACCENT_GOLD, 16, 1, 24, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(lbl)

	var close_btn := Button.new()
	close_btn.text = "Cancel"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		root.queue_free()
	)
	head.add_child(close_btn)

	return {"root": root, "body": vb}


func _form_row(label_text: String, ctrl: Control) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.custom_minimum_size = Vector2(0, 38)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lbl)
	ctrl.custom_minimum_size = Vector2(220, 36)
	hb.add_child(ctrl)
	return hb


func _open_settings_panel() -> void:
	AudioManager.play_sfx("click")
	var inst := SETTINGS_SCENE.instantiate()
	_overlay_layer.add_child(inst)


func _open_history_panel() -> void:
	AudioManager.play_sfx("click")
	var inst := HISTORY_SCENE.instantiate()
	_overlay_layer.add_child(inst)


func _open_profile_panel() -> void:
	AudioManager.play_sfx("click")
	var inst := PROFILE_SCENE.instantiate()
	_overlay_layer.add_child(inst)


func _on_exit_pressed() -> void:
	AudioManager.play_sfx("click")
	SettingsManager.save_settings()
	SaveManager.save_profile()
	get_tree().quit()
