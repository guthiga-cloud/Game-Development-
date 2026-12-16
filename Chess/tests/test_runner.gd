extends SceneTree

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _initialize() -> void:
	print("=== CHESS MASTER HEADLESS TEST SUITE ===")
	_test_phase1_scenes()
	_test_phase2_engine()
	_test_phase3_and_4()
	_test_phase5_3d_and_hotswap()
	_test_phase6_and_7_persistence_and_exports()

	if _failures.is_empty():
		print("=== ALL TESTS PASSED ===")
		quit(0)
	else:
		print("=== FAILURES: %d ===" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)


func _test_phase1_scenes() -> void:
	var scene_paths := [
		"res://scenes/main_menu.tscn",
		"res://scenes/ui/settings_panel.tscn",
		"res://scenes/ui/history_panel.tscn",
		"res://scenes/ui/profile_panel.tscn",
		"res://scenes/match_scene.tscn"
	]
	for p in scene_paths:
		var packed := load(p) as PackedScene
		_assert(packed != null, "Load PackedScene: " + p)
		if packed:
			var inst := packed.instantiate()
			_assert(inst != null, "Instantiate scene: " + p)
			_assert(inst.get_script() != null, "Script compiled cleanly: " + p)
			root.add_child(inst)
			inst.queue_free()


func _test_phase2_engine() -> void:
	var eng := ChessEngine.new()
	_assert(eng.get_legal_moves().size() == 20, "Initial position has 20 legal moves")
	_assert(eng.to_fen() == ChessEngine.START_FEN, "Initial FEN matches standard start")

	# 1. Fool's Mate (Checkmate detection)
	_assert(not eng.try_make_move(ChessTypes.algebraic_to_sq("f2"), ChessTypes.algebraic_to_sq("f3")).is_empty(), "Fool's mate 1. f3")
	_assert(not eng.try_make_move(ChessTypes.algebraic_to_sq("e7"), ChessTypes.algebraic_to_sq("e5")).is_empty(), "Fool's mate 1... e5")
	_assert(not eng.try_make_move(ChessTypes.algebraic_to_sq("g2"), ChessTypes.algebraic_to_sq("g4")).is_empty(), "Fool's mate 2. g4")
	var mate_mv := eng.try_make_move(ChessTypes.algebraic_to_sq("d8"), ChessTypes.algebraic_to_sq("h4"))
	_assert(not mate_mv.is_empty() and eng.status == ChessTypes.GameStatus.CHECKMATE and eng.winner == ChessTypes.PieceColor.BLACK, "Fool's mate checkmate detected")
	_assert(str(mate_mv["san"]) == "Qh4#", "Fool's mate SAN is Qh4#")

	# 2. Undo restores playing state
	_assert(eng.undo_last_move() and eng.status == ChessTypes.GameStatus.PLAYING, "Undo restores state from checkmate")

	# 3. Stalemate detection
	eng.load_fen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
	_assert(eng.status == ChessTypes.GameStatus.STALEMATE, "Stalemate detected cleanly")

	# 4. Castling (kingside & queenside) + illegal castling through check
	eng.load_fen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
	var c_mv := eng.try_make_move(ChessTypes.algebraic_to_sq("e1"), ChessTypes.algebraic_to_sq("g1"))
	_assert(not c_mv.is_empty() and str(c_mv["san"]) == "O-O", "White kingside castling works")
	_assert(eng.get_piece(ChessTypes.algebraic_to_sq("f1")) == ChessTypes.PieceType.ROOK, "Rook moved to f1 on O-O")

	eng.load_fen("4r3/8/8/8/8/8/8/R3K2R w KQ - 0 1") # King in check on e1
	_assert(eng.try_make_move(ChessTypes.algebraic_to_sq("e1"), ChessTypes.algebraic_to_sq("g1")).is_empty(), "Cannot castle while in check")

	eng.load_fen("5r2/8/8/8/8/8/8/R3K2R w KQ - 0 1") # f1 attacked
	_assert(eng.try_make_move(ChessTypes.algebraic_to_sq("e1"), ChessTypes.algebraic_to_sq("g1")).is_empty(), "Cannot castle through attacked square")

	# 5. En passant
	eng.load_fen("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	var ep_mv := eng.try_make_move(ChessTypes.algebraic_to_sq("e5"), ChessTypes.algebraic_to_sq("d6"))
	_assert(not ep_mv.is_empty() and bool(ep_mv["is_en_passant"]), "En passant capture executes")
	_assert(eng.get_piece(ChessTypes.algebraic_to_sq("d5")) == 0, "En passant removes captured pawn")

	# 6. Pawn promotion
	eng.load_fen("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
	var pr_mv := eng.try_make_move(ChessTypes.algebraic_to_sq("a7"), ChessTypes.algebraic_to_sq("a8"), ChessTypes.PieceType.KNIGHT)
	_assert(not pr_mv.is_empty() and eng.get_piece(ChessTypes.algebraic_to_sq("a8")) == ChessTypes.PieceType.KNIGHT, "Pawn under-promotion to Knight works")

	# 7. Pin enforcement (cannot expose own king)
	eng.load_fen("4k3/8/8/8/8/8/4r3/3QK3 w - - 0 1") # White Q on d1, actually let's test true pin:
	eng.load_fen("4r1k1/8/8/8/8/8/4R3/4K3 w - - 0 1") # White R on e2 pinned to King on e1 by Black R on e8
	_assert(eng.try_make_move(ChessTypes.algebraic_to_sq("e2"), ChessTypes.algebraic_to_sq("d2")).is_empty(), "Pinned piece cannot leave king in check")

	# 8. Threefold repetition
	eng.reset()
	for i in range(2):
		eng.try_make_move(ChessTypes.algebraic_to_sq("g1"), ChessTypes.algebraic_to_sq("f3"))
		eng.try_make_move(ChessTypes.algebraic_to_sq("g8"), ChessTypes.algebraic_to_sq("f6"))
		eng.try_make_move(ChessTypes.algebraic_to_sq("f3"), ChessTypes.algebraic_to_sq("g1"))
		eng.try_make_move(ChessTypes.algebraic_to_sq("f6"), ChessTypes.algebraic_to_sq("g8"))
	_assert(eng.status == ChessTypes.GameStatus.DRAW_THREEFOLD, "Threefold repetition detected")

	# 9. Fifty-move rule
	eng.load_fen("4k3/8/8/8/8/8/8/R3K3 w - - 99 50")
	eng.try_make_move(ChessTypes.algebraic_to_sq("a1"), ChessTypes.algebraic_to_sq("a2"))
	_assert(eng.status == ChessTypes.GameStatus.DRAW_FIFTY_MOVE, "Fifty-move rule draw detected")

	# 10. Insufficient material
	eng.load_fen("4k3/8/8/8/8/8/8/4K2N w - - 0 1")
	_assert(eng.status == ChessTypes.GameStatus.DRAW_INSUFFICIENT, "Insufficient material (K+N vs K) detected")


func _test_phase3_and_4() -> void:
	# 2D Board scene loads & compiles
	var b2d_packed := load("res://scenes/board_2d.tscn") as PackedScene
	_assert(b2d_packed != null, "Load board_2d.tscn")
	if b2d_packed:
		var b2d := b2d_packed.instantiate()
		_assert(b2d != null and b2d.get_script() != null, "Instantiate board_2d.tscn cleanly")
		root.add_child(b2d)
		var eng_b := ChessEngine.new()
		b2d.call("bind_engine", eng_b)
		b2d.queue_free()

	# AI tests across all 4 difficulties
	var ai := ChessAI.new()
	for diff in ["beginner", "easy", "medium", "hard"]:
		var eng := ChessEngine.new()
		var mv := ai.find_best_move_sync(eng, diff)
		_assert(not mv.is_empty(), "AI (%s) returns a move from start" % diff)
		var exec := eng.try_make_move(int(mv["from"]), int(mv["to"]), ChessTypes.PieceType.QUEEN)
		_assert(not exec.is_empty(), "AI (%s) move is strictly legal" % diff)

	# AI finds forced back-rank checkmate in 1
	var mate_eng := ChessEngine.new()
	mate_eng.load_fen("6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1")
	var mate_mv := ai.find_best_move_sync(mate_eng, "medium")
	var res := mate_eng.try_make_move(int(mate_mv["from"]), int(mate_mv["to"]), ChessTypes.PieceType.QUEEN)
	_assert(not res.is_empty() and mate_eng.status == ChessTypes.GameStatus.CHECKMATE, "AI finds forced Mate-in-1 (Rd8#)")

	# ChessClock test
	var clk := ChessClock.new()
	clk.configure(1, 2)
	clk.start(ChessTypes.PieceColor.WHITE)
	var flagged := clk.tick(10.0)
	_assert(flagged == -1 and absf(clk.white_time - 50.0) < 0.01, "ChessClock counts down White accurately")
	clk.switch_turn(ChessTypes.PieceColor.BLACK, true)
	_assert(absf(clk.white_time - 52.0) < 0.01, "ChessClock applies +2s increment on turn switch")
	flagged = clk.tick(65.0)
	_assert(flagged == ChessTypes.PieceColor.BLACK, "ChessClock detects Black timeout")


func _test_phase5_3d_and_hotswap() -> void:
	# Verify procedural 3D meshes for all 6 piece types
	for pt in [
		ChessTypes.PieceType.PAWN,
		ChessTypes.PieceType.KNIGHT,
		ChessTypes.PieceType.BISHOP,
		ChessTypes.PieceType.ROOK,
		ChessTypes.PieceType.QUEEN,
		ChessTypes.PieceType.KING
	]:
		var m := PieceMeshFactory.get_piece_mesh(pt)
		_assert(m != null and m.get_surface_count() > 0, "PieceMeshFactory builds 3D mesh for piece type %d" % pt)

	# Load & instantiate 3D board scene
	var b3d_packed := load("res://scenes/board_3d.tscn") as PackedScene
	_assert(b3d_packed != null, "Load board_3d.tscn")
	if b3d_packed:
		var b3d := b3d_packed.instantiate()
		_assert(b3d != null and b3d.get_script() != null, "Instantiate board_3d.tscn cleanly")
		root.add_child(b3d)
		var eng := ChessEngine.new()
		eng.try_make_move(ChessTypes.algebraic_to_sq("e2"), ChessTypes.algebraic_to_sq("e4"))
		b3d.call("bind_engine", eng)
		_assert(eng.to_fen().begins_with("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b"), "3D board binds shared ChessEngine mid-game cleanly")
		b3d.queue_free()


func _test_phase6_and_7_persistence_and_exports() -> void:
	# Ensure autoloads exist when running via --script
	var save_mgr := root.get_node_or_null("SaveManager")
	if save_mgr == null:
		var sm_script := load("res://autoloads/save_manager.gd") as GDScript
		save_mgr = sm_script.new()
		save_mgr.name = "SaveManager"
		root.add_child(save_mgr)

	# Save & Resume round-trip via MatchController
	var mc := MatchController.new()
	root.add_child(mc)
	mc.start_from_config({
		"game_mode": "local_2p",
		"time_control_minutes": 5,
		"time_increment_seconds": 3,
		"view_mode": "2D"
	})
	_assert(mc.submit_move(ChessTypes.algebraic_to_sq("e2"), ChessTypes.algebraic_to_sq("e4")), "MatchController executes 1. e4")
	_assert(mc.submit_move(ChessTypes.algebraic_to_sq("e7"), ChessTypes.algebraic_to_sq("e5")), "MatchController executes 1... e5")
	var expected_fen := mc.engine.to_fen()
	var saved_id := mc.save_current_match()
	_assert(not saved_id.is_empty(), "Save unfinished match returns valid ID")

	# Resume into a fresh MatchController
	var found_save: Dictionary = {}
	var saved_list: Array = save_mgr.get("saved_games")
	for sg in saved_list:
		if str(sg.get("id", "")) == saved_id:
			found_save = sg
			break
	_assert(not found_save.is_empty(), "Saved match persisted in SaveManager")

	var mc2 := MatchController.new()
	root.add_child(mc2)
	mc2.start_from_config({
		"game_mode": "local_2p",
		"time_control_minutes": 5,
		"time_increment_seconds": 3,
		"view_mode": "3D",
		"resume_data": found_save
	})
	_assert(mc2.engine.to_fen() == expected_fen, "Resumed match restores exact board FEN")
	_assert(mc2.engine.san_history.size() == 2, "Resumed match restores full move history")

	# Clean up test save so user starts fresh
	save_mgr.call("delete_saved_game", saved_id)
	mc.queue_free()
	mc2.queue_free()

	# Verify export_presets.cfg has Windows Desktop and Android presets
	_assert(FileAccess.file_exists("res://export_presets.cfg"), "export_presets.cfg exists")
	var ep_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	_assert(ep_text.contains('platform="Windows Desktop"'), "Windows Desktop export preset configured")
	_assert(ep_text.contains('platform="Android"'), "Android export preset configured")


