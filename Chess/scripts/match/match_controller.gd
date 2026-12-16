class_name MatchController
extends Node

signal move_executed(mv: Dictionary)
signal state_changed
signal ai_thinking_changed(thinking: bool)
signal game_over(status: int, winner: int, reason: String)
signal clock_updated(white_time: float, black_time: float, enabled: bool, active_color: int)
signal draw_offered(by_color: int)

var engine: ChessEngine
var ai: ChessAI
var clock: ChessClock

var game_mode: String = "ai" # "ai" or "local_2p"
var ai_difficulty: String = "medium"
var player_color: int = ChessTypes.PieceColor.WHITE
var view_mode: String = "2D"
var auto_rotate_2p: bool = false
var time_control_minutes: int = 10
var time_increment_seconds: int = 0
var save_id: String = ""
var pending_draw_offer_from: int = -1

var _result_recorded: bool = false
var _clock_emit_accum: float = 0.0


func _init() -> void:
	engine = ChessEngine.new()
	ai = ChessAI.new()
	clock = ChessClock.new()


func _ready() -> void:
	if engine == null:
		engine = ChessEngine.new()
	if ai == null:
		ai = ChessAI.new()
	if clock == null:
		clock = ChessClock.new()


func _exit_tree() -> void:
	if ai:
		ai.cancel()


func _get_autoload(node_name: String) -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/" + node_name)
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null(node_name)
	return null


func _settings() -> Node:
	return _get_autoload("SettingsManager")


func _audio() -> Node:
	return _get_autoload("AudioManager")


func _save() -> Node:
	return _get_autoload("SaveManager")


func start_from_config(cfg: Dictionary) -> void:
	if ai:
		ai.cancel()
	game_mode = str(cfg.get("game_mode", "ai"))
	ai_difficulty = str(cfg.get("ai_difficulty", "medium"))
	player_color = int(cfg.get("player_color", ChessTypes.PieceColor.WHITE))
	var sm := _settings()
	var default_vm := str(sm.get("view_mode")) if sm else "2D"
	view_mode = str(cfg.get("view_mode", default_vm))
	auto_rotate_2p = bool(cfg.get("auto_rotate_2p", false))
	time_control_minutes = int(cfg.get("time_control_minutes", 10))
	time_increment_seconds = int(cfg.get("time_increment_seconds", 0))
	pending_draw_offer_from = -1
	_result_recorded = false
	save_id = ""

	var resume_data: Dictionary = cfg.get("resume_data", {})
	if not resume_data.is_empty():
		save_id = str(resume_data.get("id", ""))
		var moves_list: Array = resume_data.get("moves_data", [])
		if not moves_list.is_empty():
			engine.load_from_move_list(moves_list)
		elif resume_data.has("fen"):
			engine.load_fen(str(resume_data["fen"]))
		else:
			engine.reset()
		if resume_data.has("clock"):
			clock.from_dict(resume_data["clock"])
		else:
			clock.configure(time_control_minutes, time_increment_seconds)
	else:
		engine.reset()
		clock.configure(time_control_minutes, time_increment_seconds)

	if not engine.is_game_over():
		clock.start(engine.turn)

	state_changed.emit()
	clock_updated.emit(clock.white_time, clock.black_time, clock.enabled, clock.active_color)
	_maybe_trigger_ai()


func _process(delta: float) -> void:
	if engine == null or engine.is_game_over():
		return
	var flagged := clock.tick(delta)
	_clock_emit_accum += delta
	if _clock_emit_accum >= 0.08 or flagged >= 0:
		_clock_emit_accum = 0.0
		clock_updated.emit(clock.white_time, clock.black_time, clock.enabled, clock.active_color)
	if flagged >= 0:
		if ai:
			ai.cancel()
		engine.declare_timeout(flagged)
		_handle_match_end()


func get_human_colors() -> Array[int]:
	if game_mode == "local_2p":
		return [ChessTypes.PieceColor.WHITE, ChessTypes.PieceColor.BLACK]
	return [player_color]


func is_ai_turn() -> bool:
	return game_mode == "ai" and engine.turn != player_color and not engine.is_game_over()


func submit_move(from_sq: int, to_sq: int, promotion_piece: int = ChessTypes.PieceType.QUEEN) -> bool:
	if engine.is_game_over():
		return false
	if is_ai_turn():
		return false
	var executed := engine.try_make_move(from_sq, to_sq, promotion_piece)
	if executed.is_empty():
		var au := _audio()
		if au: au.call("play_sfx", "illegal")
		return false
	_on_move_applied(executed)
	return true


func _on_move_applied(executed: Dictionary) -> void:
	pending_draw_offer_from = -1
	clock.switch_turn(engine.turn, true)
	_play_move_sound(executed)
	move_executed.emit(executed)
	state_changed.emit()
	clock_updated.emit(clock.white_time, clock.black_time, clock.enabled, clock.active_color)

	if engine.is_game_over():
		_handle_match_end()
	else:
		_maybe_trigger_ai()


func _play_move_sound(mv: Dictionary) -> void:
	var au := _audio()
	if au == null:
		return
	if engine.status == ChessTypes.GameStatus.CHECKMATE:
		var player_won := (game_mode == "local_2p") or (engine.winner == player_color)
		au.call("play_sfx", "win" if player_won else "lose")
	elif engine.is_game_over():
		au.call("play_sfx", "draw")
	elif engine.status == ChessTypes.GameStatus.CHECK:
		au.call("play_sfx", "check")
	elif int(mv["promotion"]) != ChessTypes.PieceType.NONE:
		au.call("play_sfx", "promote")
	elif bool(mv["is_castle"]):
		au.call("play_sfx", "castle")
	elif int(mv["captured"]) != 0:
		au.call("play_sfx", "capture")
	else:
		au.call("play_sfx", "move")


func _maybe_trigger_ai() -> void:
	if not is_ai_turn():
		return
	ai_thinking_changed.emit(true)
	ai.request_move_async(engine, ai_difficulty, _on_ai_move_ready)


func _on_ai_move_ready(mv: Dictionary) -> void:
	ai_thinking_changed.emit(false)
	if engine.is_game_over() or not is_ai_turn():
		return
	if mv.is_empty():
		return
	var promo: int = int(mv.get("promotion", ChessTypes.PieceType.QUEEN))
	if promo == ChessTypes.PieceType.NONE:
		promo = ChessTypes.PieceType.QUEEN
	var executed := engine.try_make_move(int(mv["from"]), int(mv["to"]), promo)
	if not executed.is_empty():
		_on_move_applied(executed)


func undo_move() -> bool:
	if engine.move_history.is_empty():
		return false
	if ai:
		ai.cancel()
		ai_thinking_changed.emit(false)

	var undone := false
	if game_mode == "ai":
		# Undo back to the player's turn (usually 2 plies, or 1 if AI was thinking)
		if engine.undo_last_move():
			undone = true
		if engine.turn != player_color and not engine.move_history.is_empty():
			engine.undo_last_move()
	else:
		undone = engine.undo_last_move()

	if undone:
		_result_recorded = false
		pending_draw_offer_from = -1
		clock.switch_turn(engine.turn, false)
		clock.resume()
		var au := _audio()
		if au: au.call("play_sfx", "click")
		state_changed.emit()
		clock_updated.emit(clock.white_time, clock.black_time, clock.enabled, clock.active_color)
	return undone


func offer_draw() -> void:
	if engine.is_game_over():
		return
	if game_mode == "ai":
		# AI accepts draw if it is losing or position is completely equal after 20+ plies
		var ai_color := ChessTypes.opposite_color(player_color)
		var eval_white := ai._evaluate(engine)
		var ai_eval := eval_white if ai_color == ChessTypes.PieceColor.WHITE else -eval_white
		if ai_eval <= -120 or (engine.move_history.size() >= 24 and absi(ai_eval) <= 60):
			engine.declare_draw_by_agreement()
			_handle_match_end()
		else:
			pending_draw_offer_from = -2 # Signal declined by AI
			draw_offered.emit(-2)
	else:
		pending_draw_offer_from = engine.turn
		draw_offered.emit(engine.turn)


func respond_to_draw_offer(accept: bool) -> void:
	pending_draw_offer_from = -1
	if accept and not engine.is_game_over():
		engine.declare_draw_by_agreement()
		_handle_match_end()
	else:
		state_changed.emit()


func resign_current() -> void:
	if engine.is_game_over():
		return
	if ai:
		ai.cancel()
		ai_thinking_changed.emit(false)
	var loser := player_color if game_mode == "ai" else engine.turn
	engine.resign(loser)
	_handle_match_end()


func save_current_match() -> String:
	if engine.is_game_over() or engine.move_history.is_empty():
		return ""
	var ed := engine.to_dict()
	var payload := {
		"id": save_id,
		"game_mode": game_mode,
		"ai_difficulty": ai_difficulty,
		"player_color": player_color,
		"view_mode": view_mode,
		"auto_rotate_2p": auto_rotate_2p,
		"time_control_minutes": time_control_minutes,
		"time_increment_seconds": time_increment_seconds,
		"fen": ed["fen"],
		"moves_data": ed["moves"],
		"san": ed["san"],
		"move_count": engine.fullmove_number,
		"clock": clock.to_dict()
	}
	var sv := _save()
	if sv:
		save_id = str(sv.call("save_unfinished_game", payload))
	return save_id


func _handle_match_end() -> void:
	clock.pause()
	if not _result_recorded:
		_result_recorded = true
		var sv := _save()
		if not save_id.is_empty() and sv:
			sv.call("delete_saved_game", save_id)
			save_id = ""
		var outcome := "draw"
		if engine.winner >= 0:
			if game_mode == "ai":
				outcome = "win" if engine.winner == player_color else "loss"
			else:
				outcome = "win"
		var result_text := "Draw"
		if engine.winner == ChessTypes.PieceColor.WHITE:
			result_text = "White Wins"
		elif engine.winner == ChessTypes.PieceColor.BLACK:
			result_text = "Black Wins"

		if sv:
			sv.call("record_match_result", {
			"game_mode": game_mode,
			"ai_difficulty": ai_difficulty,
			"player_color": player_color,
			"time_control_minutes": time_control_minutes,
			"time_increment_seconds": time_increment_seconds,
			"view_mode": view_mode,
			"result_text": result_text,
			"player_outcome": outcome,
			"reason": engine.status_reason,
			"moves": engine.san_history.duplicate()
		})

	state_changed.emit()
	game_over.emit(engine.status, engine.winner, engine.status_reason)
