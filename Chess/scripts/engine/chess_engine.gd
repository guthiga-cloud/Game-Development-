class_name ChessEngine
extends RefCounted

const START_FEN := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

const KNIGHT_OFFSETS := [
	Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, -2), Vector2i(-1, 2),
	Vector2i(1, -2), Vector2i(1, 2), Vector2i(2, -1), Vector2i(2, 1)
]
const KING_OFFSETS := [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0),                   Vector2i(1, 0),
	Vector2i(-1, 1),  Vector2i(0, 1),  Vector2i(1, 1)
]
const BISHOP_DIRS := [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const ROOK_DIRS := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]

var board: PackedInt32Array = PackedInt32Array()
var turn: int = ChessTypes.PieceColor.WHITE
var castling_rights: int = 15
var en_passant_sq: int = -1
var halfmove_clock: int = 0
var fullmove_number: int = 1
var white_king_sq: int = 4
var black_king_sq: int = 60

var move_history: Array[Dictionary] = []
var san_history: Array[String] = []
var position_counts: Dictionary = {}
var _undo_stack: Array[Dictionary] = []

var status: int = ChessTypes.GameStatus.PLAYING
var winner: int = -1 # -1 = none/draw, 0 = white, 1 = black
var status_reason: String = ""


func _init() -> void:
	board.resize(64)
	reset()


func reset() -> void:
	load_fen(START_FEN)


func clone() -> ChessEngine:
	var copy := ChessEngine.new()
	copy.board = board.duplicate()
	copy.turn = turn
	copy.castling_rights = castling_rights
	copy.en_passant_sq = en_passant_sq
	copy.halfmove_clock = halfmove_clock
	copy.fullmove_number = fullmove_number
	copy.white_king_sq = white_king_sq
	copy.black_king_sq = black_king_sq
	copy.position_counts = position_counts.duplicate()
	copy.status = status
	copy.winner = winner
	copy.status_reason = status_reason
	return copy


func load_fen(fen: String) -> bool:
	var parts := fen.strip_edges().split(" ")
	if parts.size() < 4:
		return false
	board.fill(0)
	white_king_sq = -1
	black_king_sq = -1

	var ranks := parts[0].split("/")
	if ranks.size() != 8:
		return false

	for r_idx in range(8):
		var rank := 7 - r_idx
		var file := 0
		for ch in ranks[r_idx]:
			if ch >= "1" and ch <= "8":
				file += int(ch)
			else:
				var piece := _char_to_piece(ch)
				if piece == 0 or file > 7:
					return false
				var s := ChessTypes.sq(file, rank)
				board[s] = piece
				if piece == ChessTypes.PieceType.KING:
					white_king_sq = s
				elif piece == -ChessTypes.PieceType.KING:
					black_king_sq = s
				file += 1

	turn = ChessTypes.PieceColor.WHITE if parts[1] == "w" else ChessTypes.PieceColor.BLACK

	castling_rights = 0
	if parts[2].contains("K"): castling_rights |= ChessTypes.CASTLE_WK
	if parts[2].contains("Q"): castling_rights |= ChessTypes.CASTLE_WQ
	if parts[2].contains("k"): castling_rights |= ChessTypes.CASTLE_BK
	if parts[2].contains("q"): castling_rights |= ChessTypes.CASTLE_BQ

	en_passant_sq = -1 if parts[3] == "-" else ChessTypes.algebraic_to_sq(parts[3])
	halfmove_clock = int(parts[4]) if parts.size() > 4 else 0
	fullmove_number = int(parts[5]) if parts.size() > 5 else 1

	move_history.clear()
	san_history.clear()
	_undo_stack.clear()
	position_counts.clear()
	status = ChessTypes.GameStatus.PLAYING
	winner = -1
	status_reason = ""

	var key := get_position_key()
	position_counts[key] = 1
	_update_game_status()
	return true


func to_fen() -> String:
	var rows: PackedStringArray = []
	for r_idx in range(8):
		var rank := 7 - r_idx
		var row := ""
		var empty := 0
		for file in range(8):
			var p := board[ChessTypes.sq(file, rank)]
			if p == 0:
				empty += 1
			else:
				if empty > 0:
					row += str(empty)
					empty = 0
				row += _piece_to_char(p)
		if empty > 0:
			row += str(empty)
		rows.append(row)

	var side := "w" if turn == ChessTypes.PieceColor.WHITE else "b"
	var castle := ""
	if castling_rights & ChessTypes.CASTLE_WK: castle += "K"
	if castling_rights & ChessTypes.CASTLE_WQ: castle += "Q"
	if castling_rights & ChessTypes.CASTLE_BK: castle += "k"
	if castling_rights & ChessTypes.CASTLE_BQ: castle += "q"
	if castle.is_empty(): castle = "-"
	var ep := "-" if en_passant_sq < 0 else ChessTypes.sq_to_algebraic(en_passant_sq)
	return "%s %s %s %s %d %d" % ["/".join(rows), side, castle, ep, halfmove_clock, fullmove_number]


func get_position_key() -> String:
	var chars := PackedStringArray()
	chars.resize(64)
	for i in range(64):
		var p := board[i]
		chars[i] = "." if p == 0 else _piece_to_char(p)
	var ep_str := "-" if en_passant_sq < 0 else str(en_passant_sq)
	return "".join(chars) + "|" + str(turn) + "|" + str(castling_rights) + "|" + ep_str


func get_piece(square: int) -> int:
	if square < 0 or square > 63:
		return 0
	return board[square]


func is_game_over() -> bool:
	return status != ChessTypes.GameStatus.PLAYING and status != ChessTypes.GameStatus.CHECK


func is_in_check(color: int = -1) -> bool:
	var c := turn if color < 0 else color
	var ksq := white_king_sq if c == ChessTypes.PieceColor.WHITE else black_king_sq
	if ksq < 0:
		return false
	return is_square_attacked(ksq, ChessTypes.opposite_color(c))


func is_square_attacked(square: int, by_color: int) -> bool:
	var f := ChessTypes.file_of(square)
	var r := ChessTypes.rank_of(square)
	var sign_mult := 1 if by_color == ChessTypes.PieceColor.WHITE else -1

	# 1. Pawn attacks
	var pawn_rank := r - 1 if by_color == ChessTypes.PieceColor.WHITE else r + 1
	if pawn_rank >= 0 and pawn_rank <= 7:
		if f > 0 and board[ChessTypes.sq(f - 1, pawn_rank)] == sign_mult * ChessTypes.PieceType.PAWN:
			return true
		if f < 7 and board[ChessTypes.sq(f + 1, pawn_rank)] == sign_mult * ChessTypes.PieceType.PAWN:
			return true

	# 2. Knight attacks
	var target_knight := sign_mult * ChessTypes.PieceType.KNIGHT
	for off: Vector2i in KNIGHT_OFFSETS:
		var nf: int = f + off.x
		var nr: int = r + off.y
		if nf >= 0 and nf <= 7 and nr >= 0 and nr <= 7:
			if board[ChessTypes.sq(nf, nr)] == target_knight:
				return true

	# 3. King attacks
	var target_king := sign_mult * ChessTypes.PieceType.KING
	for off: Vector2i in KING_OFFSETS:
		var kf: int = f + off.x
		var kr: int = r + off.y
		if kf >= 0 and kf <= 7 and kr >= 0 and kr <= 7:
			if board[ChessTypes.sq(kf, kr)] == target_king:
				return true

	# 4. Bishop / Queen diagonals
	var target_bishop := sign_mult * ChessTypes.PieceType.BISHOP
	var target_queen := sign_mult * ChessTypes.PieceType.QUEEN
	for d: Vector2i in BISHOP_DIRS:
		var cf: int = f + d.x
		var cr: int = r + d.y
		while cf >= 0 and cf <= 7 and cr >= 0 and cr <= 7:
			var p := board[ChessTypes.sq(cf, cr)]
			if p != 0:
				if p == target_bishop or p == target_queen:
					return true
				break
			cf += d.x
			cr += d.y

	# 5. Rook / Queen straight lines
	var target_rook := sign_mult * ChessTypes.PieceType.ROOK
	for d: Vector2i in ROOK_DIRS:
		var cf: int = f + d.x
		var cr: int = r + d.y
		while cf >= 0 and cf <= 7 and cr >= 0 and cr <= 7:
			var p := board[ChessTypes.sq(cf, cr)]
			if p != 0:
				if p == target_rook or p == target_queen:
					return true
				break
			cf += d.x
			cr += d.y

	return false


func get_legal_moves() -> Array[Dictionary]:
	var pseudo := _generate_pseudo_legal_moves(turn)
	var legal: Array[Dictionary] = []
	var moving_color := turn
	for mv in pseudo:
		var state := make_move_fast(mv)
		if not is_in_check(moving_color):
			legal.append(mv)
		unmake_move_fast(mv, state)
	return legal


func get_legal_moves_for_square(from_sq: int) -> Array[Dictionary]:
	var all_moves := get_legal_moves()
	var filtered: Array[Dictionary] = []
	for mv in all_moves:
		if int(mv["from"]) == from_sq:
			filtered.append(mv)
	return filtered


func _generate_pseudo_legal_moves(color: int) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	var is_white := color == ChessTypes.PieceColor.WHITE
	for s in range(64):
		var p := board[s]
		if p == 0:
			continue
		if is_white and p < 0:
			continue
		if not is_white and p > 0:
			continue
		var ptype := absi(p)
		match ptype:
			ChessTypes.PieceType.PAWN:
				_gen_pawn_moves(s, p, color, moves)
			ChessTypes.PieceType.KNIGHT:
				_gen_step_moves(s, p, color, KNIGHT_OFFSETS, moves)
			ChessTypes.PieceType.BISHOP:
				_gen_slide_moves(s, p, color, BISHOP_DIRS, moves)
			ChessTypes.PieceType.ROOK:
				_gen_slide_moves(s, p, color, ROOK_DIRS, moves)
			ChessTypes.PieceType.QUEEN:
				_gen_slide_moves(s, p, color, BISHOP_DIRS, moves)
				_gen_slide_moves(s, p, color, ROOK_DIRS, moves)
			ChessTypes.PieceType.KING:
				_gen_step_moves(s, p, color, KING_OFFSETS, moves)
				_gen_castling_moves(s, p, color, moves)
	return moves


func _gen_pawn_moves(s: int, piece: int, color: int, moves: Array[Dictionary]) -> void:
	var f := ChessTypes.file_of(s)
	var r := ChessTypes.rank_of(s)
	var dir := 1 if color == ChessTypes.PieceColor.WHITE else -1
	var start_rank := 1 if color == ChessTypes.PieceColor.WHITE else 6
	var promo_rank := 7 if color == ChessTypes.PieceColor.WHITE else 0

	var next_r := r + dir
	if next_r < 0 or next_r > 7:
		return

	# Single forward push
	var fwd := ChessTypes.sq(f, next_r)
	if board[fwd] == 0:
		if next_r == promo_rank:
			for pt in [ChessTypes.PieceType.QUEEN, ChessTypes.PieceType.ROOK, ChessTypes.PieceType.BISHOP, ChessTypes.PieceType.KNIGHT]:
				moves.append(ChessTypes.make_move(s, fwd, piece, 0, pt))
		else:
			moves.append(ChessTypes.make_move(s, fwd, piece))
			# Double push from starting rank
			if r == start_rank:
				var dbl := ChessTypes.sq(f, r + dir * 2)
				if board[dbl] == 0:
					moves.append(ChessTypes.make_move(s, dbl, piece, 0, ChessTypes.PieceType.NONE, false, false, true))

	# Captures (diagonal + en passant)
	for df: int in [-1, 1]:
		var cf: int = f + df
		if cf < 0 or cf > 7:
			continue
		var cap_sq := ChessTypes.sq(cf, next_r)
		var target := board[cap_sq]
		if target != 0 and ChessTypes.piece_color_of(target) != color:
			if next_r == promo_rank:
				for pt in [ChessTypes.PieceType.QUEEN, ChessTypes.PieceType.ROOK, ChessTypes.PieceType.BISHOP, ChessTypes.PieceType.KNIGHT]:
					moves.append(ChessTypes.make_move(s, cap_sq, piece, target, pt))
			else:
				moves.append(ChessTypes.make_move(s, cap_sq, piece, target))
		elif cap_sq == en_passant_sq:
			var ep_captured_sq := ChessTypes.sq(cf, r)
			var ep_piece := board[ep_captured_sq]
			if ep_piece != 0 and ChessTypes.piece_color_of(ep_piece) != color:
				moves.append(ChessTypes.make_move(s, cap_sq, piece, ep_piece, ChessTypes.PieceType.NONE, true))


func _gen_step_moves(s: int, piece: int, color: int, offsets: Array, moves: Array[Dictionary]) -> void:
	var f := ChessTypes.file_of(s)
	var r := ChessTypes.rank_of(s)
	for off: Vector2i in offsets:
		var nf: int = f + off.x
		var nr: int = r + off.y
		if nf < 0 or nf > 7 or nr < 0 or nr > 7:
			continue
		var dest := ChessTypes.sq(nf, nr)
		var target := board[dest]
		if target == 0 or ChessTypes.piece_color_of(target) != color:
			moves.append(ChessTypes.make_move(s, dest, piece, target))


func _gen_slide_moves(s: int, piece: int, color: int, dirs: Array, moves: Array[Dictionary]) -> void:
	var f := ChessTypes.file_of(s)
	var r := ChessTypes.rank_of(s)
	for d: Vector2i in dirs:
		var cf: int = f + d.x
		var cr: int = r + d.y
		while cf >= 0 and cf <= 7 and cr >= 0 and cr <= 7:
			var dest := ChessTypes.sq(cf, cr)
			var target := board[dest]
			if target == 0:
				moves.append(ChessTypes.make_move(s, dest, piece, 0))
			else:
				if ChessTypes.piece_color_of(target) != color:
					moves.append(ChessTypes.make_move(s, dest, piece, target))
				break
			cf += d.x
			cr += d.y


func _gen_castling_moves(s: int, piece: int, color: int, moves: Array[Dictionary]) -> void:
	var opp := ChessTypes.opposite_color(color)
	if color == ChessTypes.PieceColor.WHITE and s == 4:
		if is_square_attacked(4, opp):
			return
		# Kingside (e1 -> g1)
		if (castling_rights & ChessTypes.CASTLE_WK) and board[5] == 0 and board[6] == 0 and board[7] == ChessTypes.PieceType.ROOK:
			if not is_square_attacked(5, opp) and not is_square_attacked(6, opp):
				moves.append(ChessTypes.make_move(4, 6, piece, 0, ChessTypes.PieceType.NONE, false, true))
		# Queenside (e1 -> c1)
		if (castling_rights & ChessTypes.CASTLE_WQ) and board[3] == 0 and board[2] == 0 and board[1] == 0 and board[0] == ChessTypes.PieceType.ROOK:
			if not is_square_attacked(3, opp) and not is_square_attacked(2, opp):
				moves.append(ChessTypes.make_move(4, 2, piece, 0, ChessTypes.PieceType.NONE, false, true))
	elif color == ChessTypes.PieceColor.BLACK and s == 60:
		if is_square_attacked(60, opp):
			return
		# Kingside (e8 -> g8)
		if (castling_rights & ChessTypes.CASTLE_BK) and board[61] == 0 and board[62] == 0 and board[63] == -ChessTypes.PieceType.ROOK:
			if not is_square_attacked(61, opp) and not is_square_attacked(62, opp):
				moves.append(ChessTypes.make_move(60, 62, piece, 0, ChessTypes.PieceType.NONE, false, true))
		# Queenside (e8 -> c8)
		if (castling_rights & ChessTypes.CASTLE_BQ) and board[59] == 0 and board[58] == 0 and board[57] == 0 and board[56] == -ChessTypes.PieceType.ROOK:
			if not is_square_attacked(59, opp) and not is_square_attacked(58, opp):
				moves.append(ChessTypes.make_move(60, 58, piece, 0, ChessTypes.PieceType.NONE, false, true))


# Fast make/unmake used by legality checking and AI search
func make_move_fast(mv: Dictionary) -> Dictionary:
	var prev_state := {
		"castling": castling_rights,
		"ep": en_passant_sq,
		"halfmove": halfmove_clock,
		"fullmove": fullmove_number,
		"wk": white_king_sq,
		"bk": black_king_sq
	}

	var from_sq: int = int(mv["from"])
	var to_sq: int = int(mv["to"])
	var piece: int = int(mv["piece"])
	var captured: int = int(mv["captured"])
	var promo: int = int(mv["promotion"])
	var is_ep: bool = bool(mv["is_en_passant"])
	var is_castle: bool = bool(mv["is_castle"])
	var is_dbl: bool = bool(mv["is_double_pawn"])
	var color := ChessTypes.piece_color_of(piece)

	board[from_sq] = 0
	if is_ep:
		var cap_sq := ChessTypes.sq(ChessTypes.file_of(to_sq), ChessTypes.rank_of(from_sq))
		board[cap_sq] = 0

	if promo != ChessTypes.PieceType.NONE:
		board[to_sq] = ChessTypes.make_piece(promo, color)
	else:
		board[to_sq] = piece

	if is_castle:
		if to_sq == 6: # WK
			board[7] = 0
			board[5] = ChessTypes.PieceType.ROOK
		elif to_sq == 2: # WQ
			board[0] = 0
			board[3] = ChessTypes.PieceType.ROOK
		elif to_sq == 62: # BK
			board[63] = 0
			board[61] = -ChessTypes.PieceType.ROOK
		elif to_sq == 58: # BQ
			board[56] = 0
			board[59] = -ChessTypes.PieceType.ROOK

	if absi(piece) == ChessTypes.PieceType.KING:
		if color == ChessTypes.PieceColor.WHITE:
			white_king_sq = to_sq
			castling_rights &= ~(ChessTypes.CASTLE_WK | ChessTypes.CASTLE_WQ)
		else:
			black_king_sq = to_sq
			castling_rights &= ~(ChessTypes.CASTLE_BK | ChessTypes.CASTLE_BQ)

	# Clear rook castling rights if moved or captured
	if from_sq == 0 or to_sq == 0: castling_rights &= ~ChessTypes.CASTLE_WQ
	if from_sq == 7 or to_sq == 7: castling_rights &= ~ChessTypes.CASTLE_WK
	if from_sq == 56 or to_sq == 56: castling_rights &= ~ChessTypes.CASTLE_BQ
	if from_sq == 63 or to_sq == 63: castling_rights &= ~ChessTypes.CASTLE_BK

	if is_dbl:
		en_passant_sq = (from_sq + to_sq) >> 1
	else:
		en_passant_sq = -1

	if absi(piece) == ChessTypes.PieceType.PAWN or captured != 0:
		halfmove_clock = 0
	else:
		halfmove_clock += 1

	if color == ChessTypes.PieceColor.BLACK:
		fullmove_number += 1

	turn = ChessTypes.opposite_color(turn)
	return prev_state


func unmake_move_fast(mv: Dictionary, prev_state: Dictionary) -> void:
	turn = ChessTypes.opposite_color(turn)
	castling_rights = int(prev_state["castling"])
	en_passant_sq = int(prev_state["ep"])
	halfmove_clock = int(prev_state["halfmove"])
	fullmove_number = int(prev_state["fullmove"])
	white_king_sq = int(prev_state["wk"])
	black_king_sq = int(prev_state["bk"])

	var from_sq: int = int(mv["from"])
	var to_sq: int = int(mv["to"])
	var piece: int = int(mv["piece"])
	var captured: int = int(mv["captured"])
	var is_ep: bool = bool(mv["is_en_passant"])
	var is_castle: bool = bool(mv["is_castle"])

	board[from_sq] = piece
	if is_ep:
		board[to_sq] = 0
		var cap_sq := ChessTypes.sq(ChessTypes.file_of(to_sq), ChessTypes.rank_of(from_sq))
		board[cap_sq] = captured
	else:
		board[to_sq] = captured

	if is_castle:
		if to_sq == 6:
			board[5] = 0
			board[7] = ChessTypes.PieceType.ROOK
		elif to_sq == 2:
			board[3] = 0
			board[0] = ChessTypes.PieceType.ROOK
		elif to_sq == 62:
			board[61] = 0
			board[63] = -ChessTypes.PieceType.ROOK
		elif to_sq == 58:
			board[59] = 0
			board[56] = -ChessTypes.PieceType.ROOK


# Full validated move execution for live gameplay
func try_make_move(from_sq: int, to_sq: int, promotion_piece: int = ChessTypes.PieceType.QUEEN) -> Dictionary:
	if is_game_over():
		return {}
	var legal := get_legal_moves()
	for mv in legal:
		if int(mv["from"]) == from_sq and int(mv["to"]) == to_sq:
			var mv_promo: int = int(mv["promotion"])
			if mv_promo != ChessTypes.PieceType.NONE and mv_promo != promotion_piece:
				continue
			return execute_legal_move(mv, legal)
	return {}


func execute_legal_move(mv: Dictionary, precomputed_legal: Array[Dictionary] = []) -> Dictionary:
	var all_legal := precomputed_legal if not precomputed_legal.is_empty() else get_legal_moves()
	var san_base := _build_san_prefix(mv, all_legal)

	var undo_entry := make_move_fast(mv)
	var pos_key := get_position_key()
	position_counts[pos_key] = int(position_counts.get(pos_key, 0)) + 1
	undo_entry["pos_key"] = pos_key
	undo_entry["prev_status"] = status
	undo_entry["prev_winner"] = winner
	undo_entry["prev_reason"] = status_reason
	_undo_stack.append(undo_entry)

	_update_game_status()

	var suffix := ""
	if status == ChessTypes.GameStatus.CHECKMATE:
		suffix = "#"
	elif status == ChessTypes.GameStatus.CHECK:
		suffix = "+"

	var executed := mv.duplicate(true)
	executed["san"] = san_base + suffix
	move_history.append(executed)
	san_history.append(str(executed["san"]))
	return executed


func undo_last_move() -> bool:
	if move_history.is_empty() or _undo_stack.is_empty():
		return false
	var mv: Dictionary = move_history.pop_back()
	san_history.pop_back()
	var undo_entry: Dictionary = _undo_stack.pop_back()
	var pk: String = str(undo_entry["pos_key"])
	var cnt := int(position_counts.get(pk, 1)) - 1
	if cnt <= 0:
		position_counts.erase(pk)
	else:
		position_counts[pk] = cnt
	unmake_move_fast(mv, undo_entry)
	status = int(undo_entry["prev_status"])
	winner = int(undo_entry["prev_winner"])
	status_reason = str(undo_entry["prev_reason"])
	return true


func resign(losing_color: int) -> void:
	if is_game_over():
		return
	status = ChessTypes.GameStatus.RESIGNED
	winner = ChessTypes.opposite_color(losing_color)
	status_reason = "%s resigned" % ("White" if losing_color == ChessTypes.PieceColor.WHITE else "Black")


func declare_draw_by_agreement() -> void:
	if is_game_over():
		return
	status = ChessTypes.GameStatus.DRAW_AGREEMENT
	winner = -1
	status_reason = "Draw by mutual agreement"


func declare_timeout(flagged_color: int) -> void:
	if is_game_over():
		return
	status = ChessTypes.GameStatus.TIMEOUT
	winner = ChessTypes.opposite_color(flagged_color)
	status_reason = "%s ran out of time" % ("White" if flagged_color == ChessTypes.PieceColor.WHITE else "Black")


func _update_game_status() -> void:
	var legal := get_legal_moves()
	var in_chk := is_in_check(turn)

	if legal.is_empty():
		if in_chk:
			status = ChessTypes.GameStatus.CHECKMATE
			winner = ChessTypes.opposite_color(turn)
			status_reason = "Checkmate! %s wins" % ("White" if winner == ChessTypes.PieceColor.WHITE else "Black")
		else:
			status = ChessTypes.GameStatus.STALEMATE
			winner = -1
			status_reason = "Draw by Stalemate"
		return

	if halfmove_clock >= 100:
		status = ChessTypes.GameStatus.DRAW_FIFTY_MOVE
		winner = -1
		status_reason = "Draw by Fifty-Move Rule"
		return

	var key := get_position_key()
	if int(position_counts.get(key, 0)) >= 3:
		status = ChessTypes.GameStatus.DRAW_THREEFOLD
		winner = -1
		status_reason = "Draw by Threefold Repetition"
		return

	if _is_insufficient_material():
		status = ChessTypes.GameStatus.DRAW_INSUFFICIENT
		winner = -1
		status_reason = "Draw by Insufficient Material"
		return

	status = ChessTypes.GameStatus.CHECK if in_chk else ChessTypes.GameStatus.PLAYING
	winner = -1
	status_reason = "Check!" if in_chk else ""


func _is_insufficient_material() -> bool:
	var white_minors: Array[Vector2i] = [] # x = piece_type, y = square_color (0/1)
	var black_minors: Array[Vector2i] = []
	for s in range(64):
		var p := board[s]
		if p == 0:
			continue
		var pt := absi(p)
		if pt == ChessTypes.PieceType.KING:
			continue
		if pt == ChessTypes.PieceType.PAWN or pt == ChessTypes.PieceType.ROOK or pt == ChessTypes.PieceType.QUEEN:
			return false
		var sq_col := (ChessTypes.file_of(s) + ChessTypes.rank_of(s)) & 1
		if p > 0:
			white_minors.append(Vector2i(pt, sq_col))
		else:
			black_minors.append(Vector2i(pt, sq_col))

	var total := white_minors.size() + black_minors.size()
	if total == 0:
		return true # K vs K
	if total == 1:
		return true # K+B vs K or K+N vs K
	if white_minors.size() == 1 and black_minors.size() == 1:
		# K+B vs K+B on same square color
		if white_minors[0].x == ChessTypes.PieceType.BISHOP and black_minors[0].x == ChessTypes.PieceType.BISHOP:
			if white_minors[0].y == black_minors[0].y:
				return true
	return false


func get_captured_pieces() -> Dictionary:
	var white_captured: Array[int] = [] # Black pieces captured by White
	var black_captured: Array[int] = [] # White pieces captured by Black
	for mv in move_history:
		var cap: int = int(mv["captured"])
		if cap != 0:
			if cap < 0:
				white_captured.append(absi(cap))
			else:
				black_captured.append(absi(cap))
	white_captured.sort_custom(func(a: int, b: int) -> bool: return ChessTypes.PIECE_VALUES[a] > ChessTypes.PIECE_VALUES[b])
	black_captured.sort_custom(func(a: int, b: int) -> bool: return ChessTypes.PIECE_VALUES[a] > ChessTypes.PIECE_VALUES[b])
	return {"white": white_captured, "black": black_captured}


func _build_san_prefix(mv: Dictionary, all_legal: Array[Dictionary]) -> String:
	var from_sq: int = int(mv["from"])
	var to_sq: int = int(mv["to"])
	var piece: int = int(mv["piece"])
	var captured: int = int(mv["captured"])
	var promo: int = int(mv["promotion"])
	var is_castle: bool = bool(mv["is_castle"])

	if is_castle:
		return "O-O" if ChessTypes.file_of(to_sq) == 6 else "O-O-O"

	var pt := absi(piece)
	var dest_str := ChessTypes.sq_to_algebraic(to_sq)
	var files := "abcdefgh"

	if pt == ChessTypes.PieceType.PAWN:
		var s := ""
		if captured != 0:
			s += files[ChessTypes.file_of(from_sq)] + "x"
		s += dest_str
		if promo != ChessTypes.PieceType.NONE:
			s += "=" + str(ChessTypes.PIECE_LETTERS[promo])
		return s

	var letter := str(ChessTypes.PIECE_LETTERS[pt])
	var same_file := false
	var same_rank := false
	var ambiguous := false
	for other in all_legal:
		if int(other["from"]) == from_sq:
			continue
		if int(other["to"]) == to_sq and int(other["piece"]) == piece:
			ambiguous = true
			if ChessTypes.file_of(int(other["from"])) == ChessTypes.file_of(from_sq):
				same_file = true
			if ChessTypes.rank_of(int(other["from"])) == ChessTypes.rank_of(from_sq):
				same_rank = true

	var disamb := ""
	if ambiguous:
		if not same_file:
			disamb = files[ChessTypes.file_of(from_sq)]
		elif not same_rank:
			disamb = str(ChessTypes.rank_of(from_sq) + 1)
		else:
			disamb = ChessTypes.sq_to_algebraic(from_sq)

	var cap_mark := "x" if captured != 0 else ""
	return letter + disamb + cap_mark + dest_str


func to_dict() -> Dictionary:
	var moves_u: Array[Dictionary] = []
	for mv in move_history:
		moves_u.append({
			"from": int(mv["from"]),
			"to": int(mv["to"]),
			"promotion": int(mv["promotion"])
		})
	return {
		"fen": to_fen(),
		"moves": moves_u,
		"san": san_history.duplicate()
	}


func load_from_move_list(moves_list: Array) -> bool:
	reset()
	for m in moves_list:
		var f: int = int(m.get("from", -1))
		var t: int = int(m.get("to", -1))
		var p: int = int(m.get("promotion", ChessTypes.PieceType.QUEEN))
		if p == ChessTypes.PieceType.NONE:
			p = ChessTypes.PieceType.QUEEN
		var res := try_make_move(f, t, p)
		if res.is_empty():
			return false
	return true


func _char_to_piece(ch: String) -> int:
	match ch:
		"P": return ChessTypes.PieceType.PAWN
		"N": return ChessTypes.PieceType.KNIGHT
		"B": return ChessTypes.PieceType.BISHOP
		"R": return ChessTypes.PieceType.ROOK
		"Q": return ChessTypes.PieceType.QUEEN
		"K": return ChessTypes.PieceType.KING
		"p": return -ChessTypes.PieceType.PAWN
		"n": return -ChessTypes.PieceType.KNIGHT
		"b": return -ChessTypes.PieceType.BISHOP
		"r": return -ChessTypes.PieceType.ROOK
		"q": return -ChessTypes.PieceType.QUEEN
		"k": return -ChessTypes.PieceType.KING
		_: return 0


func _piece_to_char(p: int) -> String:
	var pt := absi(p)
	var ch := str(ChessTypes.PIECE_LETTERS.get(pt, ""))
	return ch if p > 0 else ch.to_lower()
