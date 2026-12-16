class_name ChessAI
extends RefCounted

# Piece-square tables (from White's perspective, index 0 = a1 .. 63 = h8)
const PST_PAWN := [
	 0,  0,  0,  0,  0,  0,  0,  0,
	 5, 10, 10,-20,-20, 10, 10,  5,
	 5, -5,-10,  0,  0,-10, -5,  5,
	 0,  0,  0, 20, 20,  0,  0,  0,
	 5,  5, 10, 25, 25, 10,  5,  5,
	10, 10, 20, 30, 30, 20, 10, 10,
	50, 50, 50, 50, 50, 50, 50, 50,
	 0,  0,  0,  0,  0,  0,  0,  0
]

const PST_KNIGHT := [
	-50,-40,-30,-30,-30,-30,-40,-50,
	-40,-20,  0,  5,  5,  0,-20,-40,
	-30,  5, 10, 15, 15, 10,  5,-30,
	-30,  0, 15, 20, 20, 15,  0,-30,
	-30,  5, 15, 20, 20, 15,  5,-30,
	-30,  0, 10, 15, 15, 10,  0,-30,
	-40,-20,  0,  0,  0,  0,-20,-40,
	-50,-40,-30,-30,-30,-30,-40,-50
]

const PST_BISHOP := [
	-20,-10,-10,-10,-10,-10,-10,-20,
	-10,  5,  0,  0,  0,  0,  5,-10,
	-10, 10, 10, 10, 10, 10, 10,-10,
	-10,  0, 10, 10, 10, 10,  0,-10,
	-10,  5,  5, 10, 10,  5,  5,-10,
	-10,  0,  5, 10, 10,  5,  0,-10,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-20,-10,-10,-10,-10,-10,-10,-20
]

const PST_ROOK := [
	 0,  0,  0,  5,  5,  0,  0,  0,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	-5,  0,  0,  0,  0,  0,  0, -5,
	 5, 10, 10, 10, 10, 10, 10,  5,
	 0,  0,  0,  0,  0,  0,  0,  0
]

const PST_QUEEN := [
	-20,-10,-10, -5, -5,-10,-10,-20,
	-10,  0,  5,  0,  0,  0,  0,-10,
	-10,  5,  5,  5,  5,  5,  0,-10,
	  0,  0,  5,  5,  5,  5,  0, -5,
	 -5,  0,  5,  5,  5,  5,  0, -5,
	-10,  0,  5,  5,  5,  5,  0,-10,
	-10,  0,  0,  0,  0,  0,  0,-10,
	-20,-10,-10, -5, -5,-10,-10,-20
]

const PST_KING_MID := [
	 20, 30, 10,  0,  0, 10, 30, 20,
	 20, 20,  0,  0,  0,  0, 20, 20,
	-10,-20,-20,-20,-20,-20,-20,-10,
	-20,-30,-30,-40,-40,-30,-30,-20,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30,
	-30,-40,-40,-50,-50,-40,-40,-30
]

const MATE_SCORE := 100000
const INF := 9999999

var _thread: Thread
var _is_thinking: bool = false
var _cancel_requested: bool = false
var _nodes_searched: int = 0
var _max_nodes: int = 60000


func is_thinking() -> bool:
	return _is_thinking


func cancel() -> void:
	_cancel_requested = true
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_is_thinking = false


func request_move_async(engine: ChessEngine, difficulty: String, on_complete: Callable) -> void:
	cancel()
	var copy := engine.clone()
	_cancel_requested = false
	_is_thinking = true
	_thread = Thread.new()
	_thread.start(_worker_think.bind(copy, difficulty, on_complete))


func _worker_think(engine_copy: ChessEngine, difficulty: String, on_complete: Callable) -> void:
	var best := find_best_move_sync(engine_copy, difficulty)
	_is_thinking = false
	if not _cancel_requested and on_complete.is_valid():
		on_complete.call_deferred(best)


func find_best_move_sync(engine: ChessEngine, difficulty: String) -> Dictionary:
	var legal := engine.get_legal_moves()
	if legal.is_empty():
		return {}
	if legal.size() == 1:
		return legal[0]

	var depth := 2
	var noise := 0
	var use_quiesce := false
	_max_nodes = 40000

	match difficulty:
		"beginner":
			depth = 1
			noise = 140
			_max_nodes = 4000
		"easy":
			depth = 2
			noise = 55
			_max_nodes = 12000
		"medium":
			depth = 3
			noise = 15
			_max_nodes = 35000
		"hard":
			depth = 4
			noise = 0
			use_quiesce = true
			_max_nodes = 75000

	_nodes_searched = 0
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Beginner occasionally makes a random non-blunderish legal move
	if difficulty == "beginner" and rng.randf() < 0.25:
		return legal[rng.randi_range(0, legal.size() - 1)]

	_order_moves(legal)

	var maximizing := engine.turn == ChessTypes.PieceColor.WHITE
	var best_move: Dictionary = legal[0]
	var best_score := -INF if maximizing else INF
	var alpha := -INF
	var beta := INF

	for mv in legal:
		if _cancel_requested:
			break
		var st := engine.make_move_fast(mv)
		var score := _minimax(engine, depth - 1, alpha, beta, not maximizing, 1, use_quiesce)
		engine.unmake_move_fast(mv, st)

		if noise > 0 and absi(score) < MATE_SCORE - 500:
			score += rng.randi_range(-noise, noise)

		if maximizing:
			if score > best_score:
				best_score = score
				best_move = mv
			alpha = maxi(alpha, best_score)
		else:
			if score < best_score:
				best_score = score
				best_move = mv
			beta = mini(beta, best_score)

	return best_move


func _minimax(engine: ChessEngine, depth: int, alpha: int, beta: int, maximizing: bool, ply: int, use_quiesce: bool) -> int:
	_nodes_searched += 1
	if _cancel_requested or _nodes_searched > _max_nodes:
		return _evaluate(engine)

	var legal := engine.get_legal_moves()
	if legal.is_empty():
		if engine.is_in_check(engine.turn):
			return (-MATE_SCORE + ply) if maximizing else (MATE_SCORE - ply)
		return 0 # Stalemate

	if depth <= 0:
		if use_quiesce:
			return _quiesce(engine, alpha, beta, maximizing, 2)
		return _evaluate(engine)

	_order_moves(legal)

	if maximizing:
		var max_eval := -INF
		for mv in legal:
			var st := engine.make_move_fast(mv)
			var ev := _minimax(engine, depth - 1, alpha, beta, false, ply + 1, use_quiesce)
			engine.unmake_move_fast(mv, st)
			if ev > max_eval:
				max_eval = ev
			if max_eval > alpha:
				alpha = max_eval
			if beta <= alpha:
				break
		return max_eval
	else:
		var min_eval := INF
		for mv in legal:
			var st := engine.make_move_fast(mv)
			var ev := _minimax(engine, depth - 1, alpha, beta, true, ply + 1, use_quiesce)
			engine.unmake_move_fast(mv, st)
			if ev < min_eval:
				min_eval = ev
			if min_eval < beta:
				beta = min_eval
			if beta <= alpha:
				break
		return min_eval


func _quiesce(engine: ChessEngine, alpha: int, beta: int, maximizing: bool, qdepth: int) -> int:
	var stand_pat := _evaluate(engine)
	if qdepth <= 0 or _nodes_searched > _max_nodes:
		return stand_pat

	if maximizing:
		if stand_pat >= beta:
			return beta
		if stand_pat > alpha:
			alpha = stand_pat
	else:
		if stand_pat <= alpha:
			return alpha
		if stand_pat < beta:
			beta = stand_pat

	var legal := engine.get_legal_moves()
	var captures: Array[Dictionary] = []
	for mv in legal:
		if int(mv["captured"]) != 0 or int(mv["promotion"]) != ChessTypes.PieceType.NONE:
			captures.append(mv)
	if captures.is_empty():
		return stand_pat

	_order_moves(captures)

	if maximizing:
		var best := stand_pat
		for mv in captures:
			_nodes_searched += 1
			var st := engine.make_move_fast(mv)
			var sc := _quiesce(engine, alpha, beta, false, qdepth - 1)
			engine.unmake_move_fast(mv, st)
			if sc > best: best = sc
			if best > alpha: alpha = best
			if beta <= alpha: break
		return best
	else:
		var best := stand_pat
		for mv in captures:
			_nodes_searched += 1
			var st := engine.make_move_fast(mv)
			var sc := _quiesce(engine, alpha, beta, true, qdepth - 1)
			engine.unmake_move_fast(mv, st)
			if sc < best: best = sc
			if best < beta: beta = best
			if beta <= alpha: break
		return best


func _order_moves(moves: Array[Dictionary]) -> void:
	moves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _move_priority(a) > _move_priority(b)
	)


func _move_priority(mv: Dictionary) -> int:
	var score := 0
	var cap: int = absi(int(mv["captured"]))
	if cap != 0:
		var attacker := absi(int(mv["piece"]))
		score += 10 * int(ChessTypes.PIECE_VALUES[cap]) - int(ChessTypes.PIECE_VALUES[attacker])
	var promo: int = int(mv["promotion"])
	if promo != ChessTypes.PieceType.NONE:
		score += int(ChessTypes.PIECE_VALUES[promo])
	if bool(mv["is_castle"]):
		score += 60
	return score


func _evaluate(engine: ChessEngine) -> int:
	var score := 0
	var b := engine.board
	for s in range(64):
		var p := b[s]
		if p == 0:
			continue
		var pt := absi(p)
		var val: int = int(ChessTypes.PIECE_VALUES[pt])
		var idx := s if p > 0 else ((7 - (s >> 3)) * 8 + (s & 7))
		var pst := 0
		match pt:
			ChessTypes.PieceType.PAWN: pst = PST_PAWN[idx]
			ChessTypes.PieceType.KNIGHT: pst = PST_KNIGHT[idx]
			ChessTypes.PieceType.BISHOP: pst = PST_BISHOP[idx]
			ChessTypes.PieceType.ROOK: pst = PST_ROOK[idx]
			ChessTypes.PieceType.QUEEN: pst = PST_QUEEN[idx]
			ChessTypes.PieceType.KING: pst = PST_KING_MID[idx]
		if p > 0:
			score += val + pst
		else:
			score -= (val + pst)
	return score
