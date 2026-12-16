extends Control

signal move_requested(from_sq: int, to_sq: int, needs_promotion: bool)

var engine: ChessEngine
var flipped: bool = false
var interaction_enabled: bool = true
var allowed_colors: Array[int] = [ChessTypes.PieceColor.WHITE, ChessTypes.PieceColor.BLACK]

var _selected_sq: int = -1
var _legal_targets: Dictionary = {} # to_sq -> Array[Dictionary]
var _last_from: int = -1
var _last_to: int = -1

# Smooth movement animation state
var _anim_active: bool = false
var _anim_piece: int = 0
var _anim_from_sq: int = -1
var _anim_to_sq: int = -1
var _anim_progress: float = 1.0

# Capture burst effects
var _bursts: Array[Dictionary] = []

# Drag-and-drop state
var _dragging: bool = false
var _drag_sq: int = -1
var _drag_pos: Vector2 = Vector2.ZERO

var _pulse_time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if SettingsManager:
		SettingsManager.settings_changed.connect(func(_k: String, _v: Variant) -> void: queue_redraw())


func bind_engine(eng: ChessEngine) -> void:
	engine = eng
	clear_selection()
	sync_last_move()
	queue_redraw()


func set_flipped(is_flipped: bool) -> void:
	flipped = is_flipped
	queue_redraw()


func clear_selection() -> void:
	_selected_sq = -1
	_legal_targets.clear()
	_dragging = false
	_drag_sq = -1
	queue_redraw()


func sync_last_move() -> void:
	if engine and not engine.move_history.is_empty():
		var last: Dictionary = engine.move_history[engine.move_history.size() - 1]
		_last_from = int(last["from"])
		_last_to = int(last["to"])
	else:
		_last_from = -1
		_last_to = -1
	queue_redraw()


func animate_move(mv: Dictionary) -> void:
	_last_from = int(mv["from"])
	_last_to = int(mv["to"])
	clear_selection()

	if int(mv["captured"]) != 0:
		_spawn_capture_burst(_last_to)

	if SettingsManager and not SettingsManager.animations_enabled:
		_anim_active = false
		queue_redraw()
		return

	_anim_active = true
	_anim_piece = int(mv["piece"])
	if int(mv["promotion"]) != ChessTypes.PieceType.NONE:
		_anim_piece = ChessTypes.make_piece(int(mv["promotion"]), ChessTypes.piece_color_of(_anim_piece))
	_anim_from_sq = _last_from
	_anim_to_sq = _last_to
	_anim_progress = 0.0

	var speed := SettingsManager.animation_speed if SettingsManager else 1.0
	var dur := clampf(0.22 / maxf(speed, 0.3), 0.08, 0.45)
	var tw := create_tween()
	tw.tween_method(func(val: float) -> void:
		_anim_progress = val
		queue_redraw()
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func() -> void:
		_anim_active = false
		queue_redraw()
	)


func _spawn_capture_burst(sq_idx: int) -> void:
	_bursts.append({"sq": sq_idx, "t": 0.0})


func _process(delta: float) -> void:
	var dirty := false
	if engine and engine.status == ChessTypes.GameStatus.CHECK:
		_pulse_time += delta * 4.2
		dirty = true
	if not _bursts.is_empty():
		for i in range(_bursts.size() - 1, -1, -1):
			_bursts[i]["t"] = float(_bursts[i]["t"]) + delta * 2.8
			if float(_bursts[i]["t"]) >= 1.0:
				_bursts.remove_at(i)
		dirty = true
	if dirty:
		queue_redraw()


func _get_board_rect() -> Rect2:
	var pad := 16.0
	var side := maxf(64.0, minf(size.x, size.y) - pad * 2.0)
	var origin := (size - Vector2(side, side)) * 0.5
	return Rect2(origin, Vector2(side, side))


func _sq_to_pos(square: int, rect: Rect2) -> Vector2:
	var sq_s := rect.size.x / 8.0
	var f := ChessTypes.file_of(square)
	var r := ChessTypes.rank_of(square)
	var col := (7 - f) if flipped else f
	var row := r if flipped else (7 - r)
	return rect.position + Vector2(float(col) * sq_s, float(row) * sq_s)


func _pos_to_sq(pos: Vector2) -> int:
	var rect := _get_board_rect()
	if not rect.has_point(pos):
		return -1
	var sq_s := rect.size.x / 8.0
	var col := clampi(int((pos.x - rect.position.x) / sq_s), 0, 7)
	var row := clampi(int((pos.y - rect.position.y) / sq_s), 0, 7)
	var f := (7 - col) if flipped else col
	var r := row if flipped else (7 - row)
	return ChessTypes.sq(f, r)


func _gui_input(event: InputEvent) -> void:
	if not interaction_enabled or engine == null or engine.is_game_over():
		return
	if not (engine.turn in allowed_colors):
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		var clicked_sq := _pos_to_sq(mb.position)
		if mb.pressed:
			_handle_press(clicked_sq, mb.position)
		else:
			_handle_release(clicked_sq)
	elif event is InputEventMouseMotion and _dragging:
		_drag_pos = (event as InputEventMouseMotion).position
		queue_redraw()


func _handle_press(clicked_sq: int, pos: Vector2) -> void:
	if clicked_sq < 0:
		clear_selection()
		return

	# If clicking a legal target of the currently selected square, move immediately
	if _selected_sq >= 0 and _legal_targets.has(clicked_sq):
		_emit_move_for_target(_selected_sq, clicked_sq)
		return

	var piece := engine.get_piece(clicked_sq)
	if piece != 0 and ChessTypes.piece_color_of(piece) == engine.turn:
		_select_square(clicked_sq)
		_dragging = true
		_drag_sq = clicked_sq
		_drag_pos = pos
		AudioManager.play_sfx("select")
		queue_redraw()
	else:
		if _selected_sq >= 0:
			AudioManager.play_sfx("illegal")
		clear_selection()


func _handle_release(released_sq: int) -> void:
	if not _dragging:
		return
	_dragging = false
	var from_sq := _drag_sq
	_drag_sq = -1
	if released_sq >= 0 and released_sq != from_sq and _legal_targets.has(released_sq):
		_emit_move_for_target(from_sq, released_sq)
	queue_redraw()


func _select_square(sq_idx: int) -> void:
	_selected_sq = sq_idx
	_legal_targets.clear()
	var moves := engine.get_legal_moves_for_square(sq_idx)
	for mv in moves:
		var to_sq: int = int(mv["to"])
		if not _legal_targets.has(to_sq):
			_legal_targets[to_sq] = []
		_legal_targets[to_sq].append(mv)
	queue_redraw()


func _emit_move_for_target(from_sq: int, to_sq: int) -> void:
	var mvs: Array = _legal_targets.get(to_sq, [])
	if mvs.is_empty():
		return
	var needs_promo := int(mvs[0]["promotion"]) != ChessTypes.PieceType.NONE
	clear_selection()
	move_requested.emit(from_sq, to_sq, needs_promo)


func _draw() -> void:
	var rect := _get_board_rect()
	var sq_s := rect.size.x / 8.0
	var theme_id := SettingsManager.board_theme if SettingsManager else "classic_wood"
	var p_style := SettingsManager.piece_style if SettingsManager else "classic"
	var show_legal := SettingsManager.show_legal_moves if SettingsManager else true
	var show_coords := SettingsManager.show_coordinates if SettingsManager else true
	var t := BoardThemes.get_theme(theme_id)

	# Outer luxury wooden/slate frame
	var frame_rect := rect.grow(10.0)
	draw_rect(frame_rect, t["frame"], true)
	draw_rect(frame_rect, UITheme.ACCENT_GOLD, false, 2.0)

	# 1. Draw 64 squares
	for r in range(8):
		for f in range(8):
			var sq_idx := ChessTypes.sq(f, r)
			var pos := _sq_to_pos(sq_idx, rect)
			var is_light := ((f + r) & 1) == 1
			var col: Color = t["light"] if is_light else t["dark"]
			draw_rect(Rect2(pos, Vector2(sq_s, sq_s)), col, true)

			# Last move highlight
			if sq_idx == _last_from or sq_idx == _last_to:
				draw_rect(Rect2(pos, Vector2(sq_s, sq_s)), t["last_move"], true)

			# Selected square highlight
			if sq_idx == _selected_sq:
				draw_rect(Rect2(pos, Vector2(sq_s, sq_s)), t["select"], true)

	# 2. Check warning glow on king
	if engine and (engine.status == ChessTypes.GameStatus.CHECK or engine.status == ChessTypes.GameStatus.CHECKMATE):
		var ksq := engine.white_king_sq if engine.turn == ChessTypes.PieceColor.WHITE else engine.black_king_sq
		if ksq >= 0:
			var kpos := _sq_to_pos(ksq, rect)
			var chk_col: Color = t["check"]
			chk_col.a *= (0.72 + 0.28 * sin(_pulse_time))
			draw_rect(Rect2(kpos, Vector2(sq_s, sq_s)), chk_col, true)

	# 3. Coordinates
	if show_coords:
		var font := ThemeDB.fallback_font
		var fsize := maxi(11, int(sq_s * 0.17))
		var files := "abcdefgh"
		for i in range(8):
			var file_idx := (7 - i) if flipped else i
			var rank_idx := i if flipped else (7 - i)
			# Bottom file letters
			var f_pos := rect.position + Vector2((float(i) + 0.80) * sq_s, rect.size.y - sq_s * 0.10)
			var is_light_b := ((file_idx + (7 if flipped else 0)) & 1) == 1
			draw_string(font, f_pos, files[file_idx], HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, t["coord_light"] if is_light_b else t["coord_dark"])
			# Left rank numbers
			var r_pos := rect.position + Vector2(sq_s * 0.08, float(i) * sq_s + fsize + 2.0)
			var is_light_l := (((7 if flipped else 0) + rank_idx) & 1) == 1
			draw_string(font, r_pos, str(rank_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, t["coord_light"] if is_light_l else t["coord_dark"])

	# 4. Legal move indicators
	if show_legal and _selected_sq >= 0 and engine:
		for to_sq in _legal_targets.keys():
			var center := _sq_to_pos(int(to_sq), rect) + Vector2(sq_s, sq_s) * 0.5
			var is_capture := engine.get_piece(int(to_sq)) != 0 or bool(_legal_targets[to_sq][0]["is_en_passant"])
			if is_capture:
				draw_arc(center, sq_s * 0.43, 0, TAU, 32, t["capture_ring"], maxf(3.0, sq_s * 0.075), true)
			else:
				draw_circle(center, sq_s * 0.16, t["legal_dot"])

	# 5. Pieces
	if engine:
		for s in range(64):
			var p := engine.get_piece(s)
			if p == 0:
				continue
			if _dragging and s == _drag_sq:
				continue
			if _anim_active and s == _anim_to_sq:
				continue
			var center := _sq_to_pos(s, rect) + Vector2(sq_s, sq_s) * 0.5
			PieceRenderer2D.draw_piece(self, p, center, sq_s, t, p_style, 1.0)

		# Animating piece
		if _anim_active and _anim_piece != 0:
			var p_from := _sq_to_pos(_anim_from_sq, rect) + Vector2(sq_s, sq_s) * 0.5
			var p_to := _sq_to_pos(_anim_to_sq, rect) + Vector2(sq_s, sq_s) * 0.5
			var cur := p_from.lerp(p_to, _anim_progress)
			PieceRenderer2D.draw_piece(self, _anim_piece, cur, sq_s * 1.06, t, p_style, 1.0)

		# Dragged piece on top
		if _dragging and _drag_sq >= 0:
			var dp := engine.get_piece(_drag_sq)
			if dp != 0:
				PieceRenderer2D.draw_piece(self, dp, _drag_pos, sq_s * 1.12, t, p_style, 0.96)

	# 6. Capture burst effects
	for b in _bursts:
		var bt := float(b["t"])
		var bpos := _sq_to_pos(int(b["sq"]), rect) + Vector2(sq_s, sq_s) * 0.5
		var rad := sq_s * (0.18 + bt * 0.48)
		var col := Color(0.98, 0.80, 0.32, (1.0 - bt) * 0.85)
		draw_arc(bpos, rad, 0, TAU, 28, col, maxf(2.0, (1.0 - bt) * 6.0), true)
