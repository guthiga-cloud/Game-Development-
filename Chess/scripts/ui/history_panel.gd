extends Control

signal closed

var _tabs: TabContainer
var _saved_list: VBoxContainer
var _history_list: VBoxContainer


func _ready() -> void:
	theme = UITheme.create_theme()
	_build_ui()
	_refresh_lists()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 560)
	panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.ACCENT_GOLD, 16, 1, 24, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var header := HBoxContainer.new()
	vb.add_child(header)
	var title := Label.new()
	title.text = "GAME HISTORY & SAVED MATCHES"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(_on_close)
	header.add_child(close_btn)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_tabs)

	var saved_scroll := ScrollContainer.new()
	saved_scroll.name = "Resume Unfinished"
	_saved_list = VBoxContainer.new()
	_saved_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_saved_list.add_theme_constant_override("separation", 10)
	saved_scroll.add_child(_saved_list)
	_tabs.add_child(saved_scroll)

	var hist_scroll := ScrollContainer.new()
	hist_scroll.name = "Completed Matches"
	_history_list = VBoxContainer.new()
	_history_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_list.add_theme_constant_override("separation", 10)
	hist_scroll.add_child(_history_list)
	_tabs.add_child(hist_scroll)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(footer)

	var clear_btn := Button.new()
	clear_btn.text = "Clear History"
	UITheme.style_danger_button(clear_btn)
	clear_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		SaveManager.clear_history()
		_refresh_lists()
	)
	footer.add_child(clear_btn)


func _refresh_lists() -> void:
	for c in _saved_list.get_children():
		c.queue_free()
	for c in _history_list.get_children():
		c.queue_free()

	if SaveManager.saved_games.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No unfinished games saved yet. Pause or exit during a match to save and resume later."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		_saved_list.add_child(empty_lbl)
	else:
		for sg in SaveManager.saved_games:
			_saved_list.add_child(_build_saved_card(sg))

	if SaveManager.history.is_empty():
		var empty_h := Label.new()
		empty_h.text = "No completed matches recorded yet. Finish a game against the Computer or Local 2P to see your match archive here."
		empty_h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_h.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
		_history_list.add_child(empty_h)
	else:
		for entry in SaveManager.history:
			_history_list.add_child(_build_history_card(entry))


func _build_saved_card(sg: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 10, 1, 14, 12))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(info)

	var mode_str := "vs Computer (%s)" % str(sg.get("ai_difficulty", "medium")).capitalize() if str(sg.get("game_mode", "ai")) == "ai" else "Local 2 Player"
	var head := Label.new()
	head.text = "%s  •  %s Mode  •  Move %d" % [mode_str, str(sg.get("view_mode", "2D")), int(sg.get("move_count", 0))]
	head.add_theme_font_size_override("font_size", 16)
	info.add_child(head)

	var sub := Label.new()
	sub.text = "Saved: %s" % str(sg.get("saved_at", ""))
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	info.add_child(sub)

	var resume_btn := Button.new()
	resume_btn.text = "Resume"
	UITheme.style_emerald_button(resume_btn)
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		GameState.resume_saved_match(sg)
	)
	hb.add_child(resume_btn)

	var del_btn := Button.new()
	del_btn.text = "Delete"
	del_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		SaveManager.delete_saved_game(str(sg.get("id", "")))
		_refresh_lists()
	)
	hb.add_child(del_btn)
	return card


func _build_history_card(entry: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 10, 1, 14, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)

	var mode_str := "vs Computer (%s)" % str(entry.get("ai_difficulty", "medium")).capitalize() if str(entry.get("game_mode", "ai")) == "ai" else "Local 2 Player"
	var res_lbl := Label.new()
	res_lbl.text = "%s  —  %s" % [str(entry.get("result_text", "Match Completed")), mode_str]
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_lbl.add_theme_font_size_override("font_size", 16)
	res_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	top.add_child(res_lbl)

	var rematch_btn := Button.new()
	rematch_btn.text = "Restart"
	rematch_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		GameState.start_new_match({
			"game_mode": str(entry.get("game_mode", "ai")),
			"ai_difficulty": str(entry.get("ai_difficulty", "medium")),
			"player_color": int(entry.get("player_color", 0)),
			"time_control_minutes": int(entry.get("time_control_minutes", 10)),
			"time_increment_seconds": int(entry.get("time_increment_seconds", 0)),
			"view_mode": SettingsManager.view_mode
		})
	)
	top.add_child(rematch_btn)

	var meta := Label.new()
	var moves: Array = entry.get("moves", [])
	meta.text = "%s  •  %d plies  •  %s" % [str(entry.get("timestamp", "")), moves.size(), str(entry.get("reason", ""))]
	meta.add_theme_font_size_override("font_size", 13)
	meta.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	vb.add_child(meta)

	if not moves.is_empty():
		var move_preview := Label.new()
		var pgn_parts: PackedStringArray = []
		for i in range(0, mini(moves.size(), 24), 2):
			var move_num := (i / 2) + 1
			var w_move := str(moves[i])
			var b_move := str(moves[i + 1]) if i + 1 < moves.size() else ""
			pgn_parts.append("%d. %s %s" % [move_num, w_move, b_move])
		var suffix := " ..." if moves.size() > 24 else ""
		move_preview.text = " ".join(pgn_parts) + suffix
		move_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		move_preview.add_theme_font_size_override("font_size", 13)
		vb.add_child(move_preview)

	return card


func _on_close() -> void:
	AudioManager.play_sfx("click")
	closed.emit()
	queue_free()
