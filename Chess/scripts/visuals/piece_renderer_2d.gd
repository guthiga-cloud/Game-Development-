class_name PieceRenderer2D
extends RefCounted


static func draw_piece(
	canvas: CanvasItem,
	piece: int,
	center: Vector2,
	sq_size: float,
	theme_data: Dictionary,
	piece_style: String = "classic",
	alpha: float = 1.0
) -> void:
	if piece == 0:
		return
	var is_white := piece > 0
	var ptype := absi(piece)
	var fill: Color = theme_data["piece_white"] if is_white else theme_data["piece_black"]
	var stroke: Color = theme_data["piece_white_stroke"] if is_white else theme_data["piece_black_stroke"]
	fill.a *= alpha
	stroke.a *= alpha
	var accent := Color(0.88, 0.69, 0.25, alpha) if piece_style == "royal" else stroke
	var r := sq_size * 0.42
	var sw := maxf(1.6, sq_size * 0.032)

	# Drop shadow
	canvas.draw_circle(center + Vector2(0, r * 0.72), r * 0.62, Color(0, 0, 0, 0.24 * alpha))

	if piece_style == "minimalist":
		_draw_minimalist(canvas, ptype, center, r, fill, stroke, sw)
		return

	match ptype:
		ChessTypes.PieceType.PAWN:
			_draw_pawn(canvas, center, r, fill, stroke, accent, sw)
		ChessTypes.PieceType.ROOK:
			_draw_rook(canvas, center, r, fill, stroke, accent, sw)
		ChessTypes.PieceType.KNIGHT:
			_draw_knight(canvas, center, r, fill, stroke, accent, sw)
		ChessTypes.PieceType.BISHOP:
			_draw_bishop(canvas, center, r, fill, stroke, accent, sw)
		ChessTypes.PieceType.QUEEN:
			_draw_queen(canvas, center, r, fill, stroke, accent, sw)
		ChessTypes.PieceType.KING:
			_draw_king(canvas, center, r, fill, stroke, accent, sw)


static func _draw_poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color, stroke: Color, sw: float) -> void:
	canvas.draw_colored_polygon(pts, fill)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	canvas.draw_polyline(closed, stroke, sw, true)


static func _draw_base(canvas: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color, sw: float) -> void:
	var pts := PackedVector2Array([
		c + Vector2(-r * 0.66, r * 0.80),
		c + Vector2(r * 0.66, r * 0.80),
		c + Vector2(r * 0.56, r * 0.56),
		c + Vector2(-r * 0.56, r * 0.56)
	])
	_draw_poly(canvas, pts, fill, stroke, sw)


static func _draw_pawn(canvas: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color, accent: Color, sw: float) -> void:
	_draw_base(canvas, c, r, fill, stroke, sw)
	var body := PackedVector2Array([
		c + Vector2(-r * 0.44, r * 0.56),
		c + Vector2(r * 0.44, r * 0.56),
		c + Vector2(r * 0.24, -r * 0.14),
		c + Vector2(-r * 0.24, -r * 0.14)
	])
	_draw_poly(canvas, body, fill, stroke, sw)
	canvas.draw_line(c + Vector2(-r * 0.30, -r * 0.14), c + Vector2(r * 0.30, -r * 0.14), accent, sw * 1.15, true)
	canvas.draw_circle(c + Vector2(0, -r * 0.42), r * 0.30, fill)
	canvas.draw_arc(c + Vector2(0, -r * 0.42), r * 0.30, 0, TAU, 24, stroke, sw, true)


static func _draw_rook(canvas: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color, accent: Color, sw: float) -> void:
	_draw_base(canvas, c, r, fill, stroke, sw)
	var tower := PackedVector2Array([
		c + Vector2(-r * 0.46, r * 0.56),
		c + Vector2(r * 0.46, r * 0.56),
		c + Vector2(r * 0.36, -r * 0.34),
		c + Vector2(r * 0.50, -r * 0.46),
		c + Vector2(r * 0.50, -r * 0.80),
		c + Vector2(r * 0.28, -r * 0.80),
		c + Vector2(r * 0.28, -r * 0.62),
		c + Vector2(r * 0.12, -r * 0.62),
		c + Vector2(r * 0.12, -r * 0.80),
		c + Vector2(-r * 0.12, -r * 0.80),
		c + Vector2(-r * 0.12, -r * 0.62),
		c + Vector2(-r * 0.28, -r * 0.62),
		c + Vector2(-r * 0.28, -r * 0.80),
		c + Vector2(-r * 0.50, -r * 0.80),
		c + Vector2(-r * 0.50, -r * 0.46),
		c + Vector2(-r * 0.36, -r * 0.34)
	])
	_draw_poly(canvas, tower, fill, stroke, sw)
	canvas.draw_line(c + Vector2(-r * 0.38, -r * 0.34), c + Vector2(r * 0.38, -r * 0.34), accent, sw, true)


static func _draw_knight(canvas: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color, accent: Color, sw: float) -> void:
	_draw_base(canvas, c, r, fill, stroke, sw)
	var horse := PackedVector2Array([
		c + Vector2(-r * 0.46, r * 0.56),
		c + Vector2(r * 0.52, r * 0.56),
		c + Vector2(r * 0.48, -r * 0.08),
		c + Vector2(r * 0.24, -r * 0.58),
		c + Vector2(r * 0.02, -r * 0.84),
		c + Vector2(-r * 0.14, -r * 0.62),
		c + Vector2(-r * 0.56, -r * 0.34),
		c + Vector2(-r * 0.50, -r * 0.08),
		c + Vector2(-r * 0.14, -r * 0.16),
		c + Vector2(-r * 0.04, r * 0.08),
		c + Vector2(-r * 0.40, r * 0.32)
	])
	_draw_poly(canvas, horse, fill, stroke, sw)
	canvas.draw_circle(c + Vector2(-r * 0.18, -r * 0.42), r * 0.065, accent)


static func _draw_bishop(canvas: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color, accent: Color, sw: float) -> void:
	_draw_base(canvas, c, r, fill, stroke, sw)
	var mitre := PackedVector2Array([
		c + Vector2(-r * 0.44, r * 0.56),
		c + Vector2(r * 0.44, r * 0.56),
		c + Vector2(r * 0.26, r * 0.06),
		c + Vector2(r * 0.38, -r * 0.28),
		c + Vector2(0.0, -r * 0.72),
		c + Vector2(-r * 0.38, -r * 0.28),
		c + Vector2(-r * 0.26, r * 0.06)
	])
	_draw_poly(canvas, mitre, fill, stroke, sw)
	canvas.draw_circle(c + Vector2(0, -r * 0.80), r * 0.11, fill)
	canvas.draw_arc(c + Vector2(0, -r * 0.80), r * 0.11, 0, TAU, 16, stroke, sw, true)
	canvas.draw_line(c + Vector2(-r * 0.12, -r * 0.38), c + Vector2(r * 0.14, -r * 0.12), accent, sw * 1.1, true)
	canvas.draw_line(c + Vector2(-r * 0.14, -r * 0.18), c + Vector2(r * 0.14, -r * 0.18), accent, sw, true)


static func _draw_queen(canvas: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color, accent: Color, sw: float) -> void:
	_draw_base(canvas, c, r, fill, stroke, sw)
	var crown := PackedVector2Array([
		c + Vector2(-r * 0.48, r * 0.56),
		c + Vector2(r * 0.48, r * 0.56),
		c + Vector2(r * 0.64, -r * 0.44),
		c + Vector2(r * 0.28, -r * 0.10),
		c + Vector2(r * 0.24, -r * 0.62),
		c + Vector2(0.0, -r * 0.20),
		c + Vector2(-r * 0.24, -r * 0.62),
		c + Vector2(-r * 0.28, -r * 0.10),
		c + Vector2(-r * 0.64, -r * 0.44)
	])
	_draw_poly(canvas, crown, fill, stroke, sw)
	for pt in [Vector2(-r * 0.64, -r * 0.50), Vector2(-r * 0.24, -r * 0.68), Vector2(0.0, -r * 0.74), Vector2(r * 0.24, -r * 0.68), Vector2(r * 0.64, -r * 0.50)]:
		canvas.draw_circle(c + pt, r * 0.085, accent)


static func _draw_king(canvas: CanvasItem, c: Vector2, r: float, fill: Color, stroke: Color, accent: Color, sw: float) -> void:
	_draw_base(canvas, c, r, fill, stroke, sw)
	var body := PackedVector2Array([
		c + Vector2(-r * 0.48, r * 0.56),
		c + Vector2(r * 0.48, r * 0.56),
		c + Vector2(r * 0.56, -r * 0.16),
		c + Vector2(r * 0.34, -r * 0.44),
		c + Vector2(0.0, -r * 0.30),
		c + Vector2(-r * 0.34, -r * 0.44),
		c + Vector2(-r * 0.56, -r * 0.16)
	])
	_draw_poly(canvas, body, fill, stroke, sw)
	# Royal Cross
	canvas.draw_line(c + Vector2(0, -r * 0.36), c + Vector2(0, -r * 0.88), accent, sw * 1.6, true)
	canvas.draw_line(c + Vector2(-r * 0.22, -r * 0.68), c + Vector2(r * 0.22, -r * 0.68), accent, sw * 1.6, true)
	canvas.draw_line(c + Vector2(-r * 0.42, r * 0.34), c + Vector2(r * 0.42, r * 0.34), accent, sw, true)


static func _draw_minimalist(canvas: CanvasItem, ptype: int, c: Vector2, r: float, fill: Color, stroke: Color, sw: float) -> void:
	canvas.draw_circle(c, r * 0.78, fill)
	canvas.draw_arc(c, r * 0.78, 0, TAU, 32, stroke, sw * 1.4, true)
	match ptype:
		ChessTypes.PieceType.PAWN:
			canvas.draw_circle(c, r * 0.26, stroke)
		ChessTypes.PieceType.ROOK:
			canvas.draw_rect(Rect2(c - Vector2(r * 0.32, r * 0.32), Vector2(r * 0.64, r * 0.64)), stroke, false, sw * 1.4)
		ChessTypes.PieceType.KNIGHT:
			var tri := PackedVector2Array([c + Vector2(0, -r * 0.40), c + Vector2(r * 0.36, r * 0.30), c + Vector2(-r * 0.36, r * 0.30)])
			canvas.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), stroke, sw * 1.4, true)
		ChessTypes.PieceType.BISHOP:
			var dia := PackedVector2Array([c + Vector2(0, -r * 0.42), c + Vector2(r * 0.34, 0), c + Vector2(0, r * 0.42), c + Vector2(-r * 0.34, 0), c + Vector2(0, -r * 0.42)])
			canvas.draw_polyline(dia, stroke, sw * 1.4, true)
		ChessTypes.PieceType.QUEEN:
			canvas.draw_arc(c, r * 0.38, 0, TAU, 24, stroke, sw * 1.4, true)
			canvas.draw_circle(c, r * 0.16, stroke)
		ChessTypes.PieceType.KING:
			canvas.draw_line(c + Vector2(0, -r * 0.40), c + Vector2(0, r * 0.40), stroke, sw * 1.8, true)
			canvas.draw_line(c + Vector2(-r * 0.34, -r * 0.10), c + Vector2(r * 0.34, -r * 0.10), stroke, sw * 1.8, true)
