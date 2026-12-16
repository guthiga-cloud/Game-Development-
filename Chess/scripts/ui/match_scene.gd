extends Control

const BOARD_2D_SCENE := preload("res://scenes/board_2d.tscn")
const SETTINGS_SCENE := preload("res://scenes/ui/settings_panel.tscn")

var _controller: MatchController
var _board_container: Control
var _board_2d: Control
var _board_3d: Node
var _active_view_mode: String = "2D"
var _board_flipped: bool = false

var _root_layout: BoxContainer
var _side_panel: PanelContainer
var _cam_controls_bar: HBoxContainer
var _top_name_lbl: Label
var _top_clock_lbl: Label
var _top_captured_lbl: Label
var _bottom_name_lbl: Label
var _bottom_clock_lbl: Label
var _bottom_captured_lbl: Label
var _status_lbl: Label
var _mode_toggle_btn: Button
var _move_history_text: RichTextLabel
var _overlay_layer: Control
var _draw_banner: PanelContainer
var _draw_banner_lbl: Label

var _pending_promo_from: int = -1
var _pending_promo_to: int = -1


func _ready() -> void:
	theme = UITheme.create_theme()
	_controller = MatchController.new()
	add_child(_controller)

	_controller.move_executed.connect(_on_move_executed)
	_controller.state_changed.connect(_on_state_changed)
	_controller.ai_thinking_changed.connect(_on_ai_thinking_changed)
	_controller.game_over.connect(_on_game_over)
	_controller.clock_updated.connect(_on_clock_updated)
	_controller.draw_offered.connect(_on_draw_offered)

	_build_ui()
	resized.connect(_update_responsive_layout)
	_update_responsive_layout()

	var cfg := GameState.current_match_config
	_active_view_mode = str(cfg.get("view_mode", SettingsManager.view_mode if SettingsManager else "2D"))
	_controller.start_from_config(cfg)
	_apply_initial_orientation()
	_mount_board(_active_view_mode)
	_refresh_hud()


func _update_responsive_layout() -> void:
	if _root_layout == null or _side_panel == null:
		return
	var is_portrait := size.y > size.x
	_root_layout.vertical = is_portrait
	if is_portrait:
		_side_panel.custom_minimum_size = Vector2(0, 260)
		_side_panel.size_flags_vertical = Control.SIZE_FILL
	else:
		_side_panel.custom_minimum_size = Vector2(310, 0)
		_side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UITheme.BG_DEEP
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	_root_layout = BoxContainer.new()
	_root_layout.vertical = false
	_root_layout.add_theme_constant_override("separation", 18)
	margin.add_child(_root_layout)

	# Left/Center Column: Top Player Bar + Chessboard + Bottom Player Bar
	var board_col := VBoxContainer.new()
	board_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_col.add_theme_constant_override("separation", 10)
	_root_layout.add_child(board_col)

	var top_bar := _make_player_bar(true)
	board_col.add_child(top_bar)

	_board_container = Control.new()
	_board_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_col.add_child(_board_container)

	# Compact 3D camera controls bar (visible only in 3D mode)
	_cam_controls_bar = HBoxContainer.new()
	_cam_controls_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_cam_controls_bar.add_theme_constant_override("separation", 8)
	_cam_controls_bar.visible = false
	board_col.add_child(_cam_controls_bar)

	var cam_hint := Label.new()
	cam_hint.text = "3D Camera: Drag/Right-Click to Orbit • Wheel/Pinch to Zoom"
	cam_hint.add_theme_font_size_override("font_size", 12)
	cam_hint.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	_cam_controls_bar.add_child(cam_hint)

	var zoom_in_btn := Button.new()
	zoom_in_btn.text = "Zoom +"
	zoom_in_btn.pressed.connect(func() -> void:
		if _board_3d: _board_3d.set("_distance", clampf(float(_board_3d.get("_distance")) - 1.2, 6.2, 18.0))
	)
	_cam_controls_bar.add_child(zoom_in_btn)

	var zoom_out_btn := Button.new()
	zoom_out_btn.text = "Zoom -"
	zoom_out_btn.pressed.connect(func() -> void:
		if _board_3d: _board_3d.set("_distance", clampf(float(_board_3d.get("_distance")) + 1.2, 6.2, 18.0))
	)
	_cam_controls_bar.add_child(zoom_out_btn)

	var reset_cam_btn := Button.new()
	reset_cam_btn.text = "Reset View"
	reset_cam_btn.pressed.connect(func() -> void:
		if _board_3d:
			_board_3d.set("_target_yaw", PI if _board_flipped else 0.0)
			_board_3d.set("_pitch", -0.82)
			_board_3d.set("_distance", 11.2)
	)
	_cam_controls_bar.add_child(reset_cam_btn)

	var bottom_bar := _make_player_bar(false)
	board_col.add_child(bottom_bar)

	# Right Sidebar: Status, Move History, Match Controls
	_side_panel = PanelContainer.new()
	_side_panel.custom_minimum_size = Vector2(310, 0)
	_side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.BORDER_SUBTLE, 14, 1, 16, 14))
	_root_layout.add_child(_side_panel)
	var side_panel := _side_panel

	var side_vb := VBoxContainer.new()
	side_vb.add_theme_constant_override("separation", 12)
	side_panel.add_child(side_vb)

	# Header / Status
	var title := Label.new()
	title.text = "♔  CHESS MASTER"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	side_vb.add_child(title)

	var status_card := PanelContainer.new()
	status_card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.ACCENT_GOLD, 10, 1, 12, 10))
	side_vb.add_child(status_card)

	_status_lbl = Label.new()
	_status_lbl.text = "White to Move"
	_status_lbl.add_theme_font_size_override("font_size", 16)
	status_card.add_child(_status_lbl)

	# Draw offer banner (hidden by default)
	_draw_banner = PanelContainer.new()
	_draw_banner.visible = false
	_draw_banner.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.18, 0.16, 0.08, 1.0), UITheme.ACCENT_GOLD, 10, 1, 10, 8))
	side_vb.add_child(_draw_banner)

	var db_vb := VBoxContainer.new()
	db_vb.add_theme_constant_override("separation", 8)
	_draw_banner.add_child(db_vb)

	_draw_banner_lbl = Label.new()
	_draw_banner_lbl.text = "Draw offered"
	_draw_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	db_vb.add_child(_draw_banner_lbl)

	var db_hb := HBoxContainer.new()
	db_hb.add_theme_constant_override("separation", 8)
	db_vb.add_child(db_hb)

	var acc_btn := Button.new()
	acc_btn.text = "Accept"
	acc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_emerald_button(acc_btn)
	acc_btn.pressed.connect(func() -> void:
		_draw_banner.visible = false
		_controller.respond_to_draw_offer(true)
	)
	db_hb.add_child(acc_btn)

	var dec_btn := Button.new()
	dec_btn.text = "Decline"
	dec_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dec_btn.pressed.connect(func() -> void:
		_draw_banner.visible = false
		_controller.respond_to_draw_offer(false)
	)
	db_hb.add_child(dec_btn)

	# Move History
	var hist_lbl := Label.new()
	hist_lbl.text = "Move History"
	hist_lbl.add_theme_font_size_override("font_size", 14)
	hist_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	side_vb.add_child(hist_lbl)

	var hist_panel := PanelContainer.new()
	hist_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hist_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.07, 0.085, 0.12, 1.0), UITheme.BORDER_SUBTLE, 10, 1, 10, 10))
	side_vb.add_child(hist_panel)

	_move_history_text = RichTextLabel.new()
	_move_history_text.bbcode_enabled = true
	_move_history_text.scroll_following = true
	_move_history_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hist_panel.add_child(_move_history_text)

	# Action Buttons Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	side_vb.add_child(grid)

	_mode_toggle_btn = Button.new()
	_mode_toggle_btn.text = "Switch to 3D"
	_mode_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_primary_button(_mode_toggle_btn)
	_mode_toggle_btn.pressed.connect(_on_toggle_2d_3d)
	grid.add_child(_mode_toggle_btn)

	var flip_btn := Button.new()
	flip_btn.text = "Flip Board"
	flip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flip_btn.pressed.connect(_on_flip_board)
	grid.add_child(flip_btn)

	var undo_btn := Button.new()
	undo_btn.text = "Undo Move"
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.pressed.connect(func() -> void: _controller.undo_move())
	grid.add_child(undo_btn)

	var draw_btn := Button.new()
	draw_btn.text = "Offer Draw"
	draw_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draw_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		_controller.offer_draw()
	)
	grid.add_child(draw_btn)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		var sp := SETTINGS_SCENE.instantiate()
		_overlay_layer.add_child(sp)
	)
	grid.add_child(settings_btn)

	var resign_btn := Button.new()
	resign_btn.text = "Resign"
	resign_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_danger_button(resign_btn)
	resign_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		_controller.resign_current()
	)
	grid.add_child(resign_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Save & Main Menu"
	menu_btn.custom_minimum_size = Vector2(0, 44)
	menu_btn.pressed.connect(_on_save_and_exit)
	side_vb.add_child(menu_btn)

	var dev_tag := Label.new()
	dev_tag.text = "Develop by guthig-dev"
	dev_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev_tag.add_theme_font_size_override("font_size", 12)
	dev_tag.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	side_vb.add_child(dev_tag)

	_overlay_layer = Control.new()
	_overlay_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_layer)


func _make_player_bar(is_top: bool) -> PanelContainer:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 56)
	bar.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.BORDER_SUBTLE, 12, 1, 16, 8))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	bar.add_child(hb)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(info)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_size_override("font_size", 16)
	info.add_child(name_lbl)

	var cap_lbl := Label.new()
	cap_lbl.add_theme_font_size_override("font_size", 15)
	cap_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	info.add_child(cap_lbl)

	var clock_box := PanelContainer.new()
	clock_box.custom_minimum_size = Vector2(118, 40)
	clock_box.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_CARD, UITheme.BORDER_SUBTLE, 8, 1, 12, 4))
	hb.add_child(clock_box)

	var clk_lbl := Label.new()
	clk_lbl.text = "10:00"
	clk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clk_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clk_lbl.add_theme_font_size_override("font_size", 20)
	clock_box.add_child(clk_lbl)

	if is_top:
		_top_name_lbl = name_lbl
		_top_captured_lbl = cap_lbl
		_top_clock_lbl = clk_lbl
	else:
		_bottom_name_lbl = name_lbl
		_bottom_captured_lbl = cap_lbl
		_bottom_clock_lbl = clk_lbl
	return bar


func _apply_initial_orientation() -> void:
	var ori := SettingsManager.board_orientation if SettingsManager else "auto"
	if ori == "white":
		_board_flipped = false
	elif ori == "black":
		_board_flipped = true
	else:
		_board_flipped = (_controller.game_mode == "ai" and _controller.player_color == ChessTypes.PieceColor.BLACK)


func _mount_board(mode: String) -> void:
	# Clean up previous board view cleanly without losing MatchController / ChessEngine state
	for c in _board_container.get_children():
		c.queue_free()
	_board_2d = null
	_board_3d = null

	# Check if 3D scene exists yet (Phase 5)
	var use_3d := (mode == "3D") and ResourceLoader.exists("res://scenes/board_3d.tscn")
	_active_view_mode = "3D" if use_3d else "2D"
	_controller.view_mode = _active_view_mode
	_mode_toggle_btn.text = "Switch to 2D" if _active_view_mode == "3D" else "Switch to 3D"
	if _cam_controls_bar:
		_cam_controls_bar.visible = use_3d

	if use_3d:
		var packed_3d := load("res://scenes/board_3d.tscn") as PackedScene
		var vp_container := SubViewportContainer.new()
		vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
		vp_container.stretch = true
		_board_container.add_child(vp_container)

		var vp := SubViewport.new()
		vp.handle_input_locally = true
		vp.physics_object_picking = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp_container.add_child(vp)

		_board_3d = packed_3d.instantiate()
		vp.add_child(_board_3d)
		_board_3d.call("bind_engine", _controller.engine)
		_board_3d.call("set_flipped", _board_flipped)
		_board_3d.set("allowed_colors", _controller.get_human_colors())
		_board_3d.connect("move_requested", _on_board_move_requested)
	else:
		_board_2d = BOARD_2D_SCENE.instantiate()
		_board_container.add_child(_board_2d)
		_board_2d.call("bind_engine", _controller.engine)
		_board_2d.call("set_flipped", _board_flipped)
		_board_2d.set("allowed_colors", _controller.get_human_colors())
		_board_2d.connect("move_requested", _on_board_move_requested)


func _on_toggle_2d_3d() -> void:
	AudioManager.play_sfx("click")
	var next_mode := "2D" if _active_view_mode == "3D" else "3D"
	SettingsManager.set_setting("view_mode", next_mode)
	_mount_board(next_mode)


func _on_flip_board() -> void:
	AudioManager.play_sfx("click")
	_board_flipped = not _board_flipped
	if _board_2d:
		_board_2d.call("set_flipped", _board_flipped)
	if _board_3d:
		_board_3d.call("set_flipped", _board_flipped)
	_refresh_hud()


func _on_board_move_requested(from_sq: int, to_sq: int, needs_promotion: bool) -> void:
	if needs_promotion:
		_pending_promo_from = from_sq
		_pending_promo_to = to_sq
		_show_promotion_dialog(_controller.engine.turn)
	else:
		_controller.submit_move(from_sq, to_sq, ChessTypes.PieceType.QUEEN)


func _show_promotion_dialog(color: int) -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.72)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.ACCENT_GOLD, 16, 2, 24, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var lbl := Label.new()
	lbl.text = "PROMOTE PAWN"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	vb.add_child(lbl)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)

	var glyphs := ChessTypes.UNICODE_WHITE if color == ChessTypes.PieceColor.WHITE else ChessTypes.UNICODE_BLACK
	var choices := [
		{"pt": ChessTypes.PieceType.QUEEN, "name": "Queen"},
		{"pt": ChessTypes.PieceType.ROOK, "name": "Rook"},
		{"pt": ChessTypes.PieceType.BISHOP, "name": "Bishop"},
		{"pt": ChessTypes.PieceType.KNIGHT, "name": "Knight"}
	]
	for ch in choices:
		var pt: int = int(ch["pt"])
		var btn := Button.new()
		btn.text = "%s\n%s" % [str(glyphs[pt]), str(ch["name"])]
		btn.custom_minimum_size = Vector2(90, 86)
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(func() -> void:
			root.queue_free()
			_controller.submit_move(_pending_promo_from, _pending_promo_to, pt)
		)
		hb.add_child(btn)


func _on_move_executed(mv: Dictionary) -> void:
	if _board_2d:
		_board_2d.call("animate_move", mv)
	if _board_3d:
		_board_3d.call("animate_move", mv)
	if _controller.game_mode == "local_2p" and _controller.auto_rotate_2p and not _controller.engine.is_game_over():
		_board_flipped = (_controller.engine.turn == ChessTypes.PieceColor.BLACK)
		if _board_2d:
			_board_2d.call("set_flipped", _board_flipped)
		if _board_3d:
			_board_3d.call("set_flipped", _board_flipped)


func _on_state_changed() -> void:
	if _board_2d:
		_board_2d.call("sync_last_move")
	if _board_3d:
		_board_3d.call("sync_from_engine")
	_refresh_hud()


func _on_ai_thinking_changed(thinking: bool) -> void:
	if thinking:
		_status_lbl.text = "Computer (%s) is thinking..." % _controller.ai_difficulty.capitalize()
		_status_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	else:
		_refresh_hud()


func _on_draw_offered(by_color: int) -> void:
	if by_color == -2:
		_status_lbl.text = "Computer declined the draw offer."
		return
	var who := "White" if by_color == ChessTypes.PieceColor.WHITE else "Black"
	_draw_banner_lbl.text = "%s offers a draw. Accept?" % who
	_draw_banner.visible = true


func _on_clock_updated(white_time: float, black_time: float, enabled: bool, active_color: int) -> void:
	var top_is_white := _board_flipped
	var top_t := white_time if top_is_white else black_time
	var bot_t := black_time if top_is_white else white_time
	var top_active := enabled and ((top_is_white and active_color == ChessTypes.PieceColor.WHITE) or (not top_is_white and active_color == ChessTypes.PieceColor.BLACK))
	var bot_active := enabled and not top_active

	_top_clock_lbl.text = ChessClock.format_time(top_t, enabled)
	_bottom_clock_lbl.text = ChessClock.format_time(bot_t, enabled)

	_top_clock_lbl.add_theme_color_override("font_color", UITheme.ACCENT_DANGER if (enabled and top_t < 15.0) else (UITheme.ACCENT_GOLD_BRIGHT if top_active else UITheme.TEXT_MUTED))
	_bottom_clock_lbl.add_theme_color_override("font_color", UITheme.ACCENT_DANGER if (enabled and bot_t < 15.0) else (UITheme.ACCENT_GOLD_BRIGHT if bot_active else UITheme.TEXT_MUTED))


func _refresh_hud() -> void:
	var eng := _controller.engine
	if eng == null:
		return

	var player_name := str(SaveManager.profile.get("player_name", "Player")) if SaveManager else "Player"
	var white_name := player_name if (_controller.game_mode == "ai" and _controller.player_color == ChessTypes.PieceColor.WHITE) else ("White Player" if _controller.game_mode == "local_2p" else "Computer (%s)" % _controller.ai_difficulty.capitalize())
	var black_name := player_name if (_controller.game_mode == "ai" and _controller.player_color == ChessTypes.PieceColor.BLACK) else ("Black Player" if _controller.game_mode == "local_2p" else "Computer (%s)" % _controller.ai_difficulty.capitalize())

	if _board_flipped:
		_top_name_lbl.text = "♔  " + white_name
		_bottom_name_lbl.text = "♚  " + black_name
	else:
		_top_name_lbl.text = "♚  " + black_name
		_bottom_name_lbl.text = "♔  " + white_name

	# Captured pieces & material diff
	var caps := eng.get_captured_pieces()
	var w_cap_str := _format_captured(caps["white"], ChessTypes.PieceColor.BLACK)
	var b_cap_str := _format_captured(caps["black"], ChessTypes.PieceColor.WHITE)
	var w_val := _sum_values(caps["white"])
	var b_val := _sum_values(caps["black"])
	if w_val > b_val:
		w_cap_str += "  +%d" % ((w_val - b_val) / 100)
	elif b_val > w_val:
		b_cap_str += "  +%d" % ((b_val - w_val) / 100)

	if _board_flipped:
		_top_captured_lbl.text = w_cap_str
		_bottom_captured_lbl.text = b_cap_str
	else:
		_top_captured_lbl.text = b_cap_str
		_bottom_captured_lbl.text = w_cap_str

	# Status label
	if eng.is_game_over():
		_status_lbl.text = eng.status_reason
		_status_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	elif eng.status == ChessTypes.GameStatus.CHECK:
		var side := "White" if eng.turn == ChessTypes.PieceColor.WHITE else "Black"
		_status_lbl.text = "%s is in CHECK!" % side
		_status_lbl.add_theme_color_override("font_color", UITheme.ACCENT_DANGER)
	else:
		var side := "White" if eng.turn == ChessTypes.PieceColor.WHITE else "Black"
		_status_lbl.text = "%s to Move" % side
		_status_lbl.add_theme_color_override("font_color", UITheme.TEXT_PRIMARY)

	# Move history text
	var lines: PackedStringArray = []
	var sans := eng.san_history
	for i in range(0, sans.size(), 2):
		var num := (i / 2) + 1
		var w_s := sans[i]
		var b_s := sans[i + 1] if i + 1 < sans.size() else ""
		lines.append("[color=#9ea8be]%2d.[/color]  %-8s  %s" % [num, w_s, b_s])
	_move_history_text.text = "\n".join(lines)


func _format_captured(arr: Array, piece_color: int) -> String:
	var glyphs := ChessTypes.UNICODE_WHITE if piece_color == ChessTypes.PieceColor.WHITE else ChessTypes.UNICODE_BLACK
	var out := ""
	for pt in arr:
		out += str(glyphs.get(int(pt), ""))
	return out


func _sum_values(arr: Array) -> int:
	var total := 0
	for pt in arr:
		total += int(ChessTypes.PIECE_VALUES.get(int(pt), 0))
	return total


func _on_game_over(_status: int, winner: int, reason: String) -> void:
	_draw_banner.visible = false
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
	panel.custom_minimum_size = Vector2(440, 270)
	panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.BG_SURFACE, UITheme.ACCENT_GOLD, 18, 2, 28, 24))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	var headline := "DRAW"
	if winner == ChessTypes.PieceColor.WHITE:
		headline = "WHITE WINS!"
	elif winner == ChessTypes.PieceColor.BLACK:
		headline = "BLACK WINS!"

	var h_lbl := Label.new()
	h_lbl.text = headline
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.add_theme_font_size_override("font_size", 30)
	h_lbl.add_theme_color_override("font_color", UITheme.ACCENT_GOLD_BRIGHT)
	vb.add_child(h_lbl)

	var r_lbl := Label.new()
	r_lbl.text = reason
	r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_lbl.add_theme_color_override("font_color", UITheme.TEXT_MUTED)
	vb.add_child(r_lbl)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 12)
	vb.add_child(btn_hb)

	var rematch_btn := Button.new()
	rematch_btn.text = "Rematch"
	rematch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rematch_btn.custom_minimum_size = Vector2(0, 48)
	UITheme.style_primary_button(rematch_btn)
	rematch_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		root.queue_free()
		var rematch_cfg := GameState.current_match_config.duplicate(true)
		rematch_cfg["resume_data"] = {}
		rematch_cfg["view_mode"] = _active_view_mode
		_controller.start_from_config(rematch_cfg)
		_mount_board(_active_view_mode)
		_refresh_hud()
	)
	btn_hb.add_child(rematch_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.custom_minimum_size = Vector2(0, 48)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("click")
		GameState.go_to_main_menu()
	)
	btn_hb.add_child(menu_btn)


func _on_save_and_exit() -> void:
	AudioManager.play_sfx("click")
	_controller.save_current_match()
	GameState.go_to_main_menu()
