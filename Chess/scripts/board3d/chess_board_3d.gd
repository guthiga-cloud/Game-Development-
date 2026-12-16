extends Node3D

signal move_requested(from_sq: int, to_sq: int, needs_promotion: bool)

var engine: ChessEngine
var flipped: bool = false
var interaction_enabled: bool = true
var allowed_colors: Array[int] = [ChessTypes.PieceColor.WHITE, ChessTypes.PieceColor.BLACK]

# Camera orbit state
var _cam_pivot: Node3D
var _camera: Camera3D
var _yaw: float = 0.0
var _target_yaw: float = 0.0
var _pitch: float = -0.82 # ~47 degrees looking down
var _distance: float = 11.2
var _orbiting: bool = false
var _last_pointer: Vector2 = Vector2.ZERO
var _press_pos: Vector2 = Vector2.ZERO
var _touch_points: Dictionary = {}
var _prev_pinch_dist: float = 0.0

# Board visuals
var _board_root: Node3D
var _pieces_root: Node3D
var _highlights_root: Node3D
var _square_meshes: Array[MeshInstance3D] = []
var _piece_nodes: Dictionary = {} # sq -> MeshInstance3D
var _frame_mesh: MeshInstance3D

# Materials
var _mat_light: StandardMaterial3D
var _mat_dark: StandardMaterial3D
var _mat_frame: StandardMaterial3D
var _mat_white_piece: StandardMaterial3D
var _mat_black_piece: StandardMaterial3D

# Selection & legal moves
var _selected_sq: int = -1
var _legal_targets: Dictionary = {}
var _last_from: int = -1
var _last_to: int = -1


func _ready() -> void:
	_setup_environment()
	_setup_camera()
	_setup_materials()
	_build_board_geometry()
	if SettingsManager:
		SettingsManager.settings_changed.connect(_on_settings_changed)
	if engine:
		sync_from_engine()


func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.067, 0.094, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.72, 0.85, 1.0)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-52, 34, 0)
	key_light.light_energy = 1.25
	key_light.light_color = Color(1.0, 0.96, 0.88, 1.0)
	key_light.shadow_enabled = true
	add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-35, -145, 0)
	rim_light.light_energy = 0.45
	rim_light.light_color = Color(0.70, 0.82, 1.0, 1.0)
	add_child(rim_light)


func _setup_camera() -> void:
	_cam_pivot = Node3D.new()
	add_child(_cam_pivot)

	_camera = Camera3D.new()
	_camera.fov = 42.0
	_camera.near = 0.1
	_camera.far = 100.0
	_cam_pivot.add_child(_camera)
	_update_camera_transform()


func _setup_materials() -> void:
	_mat_light = StandardMaterial3D.new()
	_mat_light.roughness = 0.36
	_mat_light.metallic = 0.05

	_mat_dark = StandardMaterial3D.new()
	_mat_dark.roughness = 0.32
	_mat_dark.metallic = 0.08

	_mat_frame = StandardMaterial3D.new()
	_mat_frame.roughness = 0.28
	_mat_frame.metallic = 0.25

	_mat_white_piece = StandardMaterial3D.new()
	_mat_white_piece.roughness = 0.22
	_mat_white_piece.metallic = 0.12

	_mat_black_piece = StandardMaterial3D.new()
	_mat_black_piece.roughness = 0.24
	_mat_black_piece.metallic = 0.22

	_apply_theme_colors()


func _apply_theme_colors() -> void:
	var tid := SettingsManager.board_theme if SettingsManager else "classic_wood"
	var t := BoardThemes.get_theme(tid)
	_mat_light.albedo_color = t["light"]
	_mat_dark.albedo_color = t["dark"]
	_mat_frame.albedo_color = t["frame"]
	_mat_white_piece.albedo_color = t["piece_white"]
	_mat_black_piece.albedo_color = t["piece_black"]


func _on_settings_changed(key: String, _val: Variant) -> void:
	if key in ["board_theme", "piece_style", "show_legal_moves", "all"]:
		_apply_theme_colors()
		_rebuild_highlights()


func _build_board_geometry() -> void:
	_board_root = Node3D.new()
	add_child(_board_root)

	# Ornate outer board frame
	_frame_mesh = MeshInstance3D.new()
	var fbox := BoxMesh.new()
	fbox.size = Vector3(8.7, 0.32, 8.7)
	_frame_mesh.mesh = fbox
	_frame_mesh.material_override = _mat_frame
	_frame_mesh.position = Vector3(0.0, -0.18, 0.0)
	_board_root.add_child(_frame_mesh)

	# 64 squares
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(1.0, 0.08, 1.0)
	_square_meshes.resize(64)
	for r in range(8):
		for f in range(8):
			var sq_idx := ChessTypes.sq(f, r)
			var mi := MeshInstance3D.new()
			mi.mesh = tile_mesh
			var is_light := ((f + r) & 1) == 1
			mi.material_override = _mat_light if is_light else _mat_dark
			mi.position = _sq_to_world(sq_idx) + Vector3(0, -0.04, 0)
			_board_root.add_child(mi)
			_square_meshes[sq_idx] = mi

	_highlights_root = Node3D.new()
	add_child(_highlights_root)

	_pieces_root = Node3D.new()
	add_child(_pieces_root)


func _sq_to_world(square: int) -> Vector3:
	var f := ChessTypes.file_of(square)
	var r := ChessTypes.rank_of(square)
	# File a..h -> X = -3.5 .. +3.5; Rank 1..8 -> Z = +3.5 .. -3.5 (so White is on +Z facing -Z)
	return Vector3(float(f) - 3.5, 0.0, 3.5 - float(r))


func _world_to_sq(pos: Vector3) -> int:
	var f := int(floor(pos.x + 4.0))
	var r := int(floor(4.0 - pos.z))
	if f < 0 or f > 7 or r < 0 or r > 7:
		return -1
	return ChessTypes.sq(f, r)


func bind_engine(eng: ChessEngine) -> void:
	engine = eng
	sync_from_engine()


func set_flipped(is_flipped: bool) -> void:
	flipped = is_flipped
	_target_yaw = PI if flipped else 0.0


func sync_from_engine() -> void:
	if engine == null or _pieces_root == null:
		return
	for c in _pieces_root.get_children():
		c.queue_free()
	_piece_nodes.clear()

	if not engine.move_history.is_empty():
		var last: Dictionary = engine.move_history[engine.move_history.size() - 1]
		_last_from = int(last["from"])
		_last_to = int(last["to"])
	else:
		_last_from = -1
		_last_to = -1

	for s in range(64):
		var p := engine.get_piece(s)
		if p != 0:
			_spawn_piece_node(s, p)

	_selected_sq = -1
	_legal_targets.clear()
	_rebuild_highlights()


func _spawn_piece_node(sq_idx: int, piece: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PieceMeshFactory.get_piece_mesh(absi(piece))
	mi.material_override = _mat_white_piece if piece > 0 else _mat_black_piece
	mi.position = _sq_to_world(sq_idx)
	# Face knights toward opponent
	if absi(piece) == ChessTypes.PieceType.KNIGHT and piece < 0:
		mi.rotation.y = PI
	_pieces_root.add_child(mi)
	_piece_nodes[sq_idx] = mi
	return mi


func animate_move(mv: Dictionary) -> void:
	var from_sq: int = int(mv["from"])
	var to_sq: int = int(mv["to"])
	_last_from = from_sq
	_last_to = to_sq
	_selected_sq = -1
	_legal_targets.clear()

	if SettingsManager and not SettingsManager.animations_enabled:
		sync_from_engine()
		return

	if not _piece_nodes.has(from_sq):
		sync_from_engine()
		return

	var moving_node: MeshInstance3D = _piece_nodes[from_sq]
	_piece_nodes.erase(from_sq)

	# Remove captured piece node if present
	var cap_sq := to_sq
	if bool(mv["is_en_passant"]):
		cap_sq = ChessTypes.sq(ChessTypes.file_of(to_sq), ChessTypes.rank_of(from_sq))
	if _piece_nodes.has(cap_sq):
		var victim: MeshInstance3D = _piece_nodes[cap_sq]
		_piece_nodes.erase(cap_sq)
		var vtw := create_tween()
		vtw.tween_property(victim, "scale", Vector3.ZERO, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		vtw.finished.connect(victim.queue_free)

	_piece_nodes[to_sq] = moving_node
	var start_pos := moving_node.position
	var end_pos := _sq_to_world(to_sq)
	var speed := SettingsManager.animation_speed if SettingsManager else 1.0
	var dur := clampf(0.28 / maxf(speed, 0.3), 0.10, 0.50)

	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(moving_node):
			var p := start_pos.lerp(end_pos, t)
			p.y += sin(t * PI) * 0.45
			moving_node.position = p
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func() -> void:
		sync_from_engine()
	)
	_rebuild_highlights()


func _process(delta: float) -> void:
	if not _orbiting:
		_yaw = lerp_angle(_yaw, _target_yaw, clampf(delta * 6.5, 0.0, 1.0))
	_update_camera_transform()


func _update_camera_transform() -> void:
	if _camera == null:
		return
	var x := sin(_yaw) * cos(_pitch) * _distance
	var y := -sin(_pitch) * _distance
	var z := cos(_yaw) * cos(_pitch) * _distance
	_camera.position = Vector3(x, y, z)
	_camera.look_at(Vector3.ZERO, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	var sens := (SettingsManager.camera_sensitivity if SettingsManager else 1.0) * 0.008

	# Touch multi-touch pinch & orbit support for Android
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_points[st.index] = st.position
			if _touch_points.size() == 1:
				_press_pos = st.position
				_last_pointer = st.position
		else:
			if _touch_points.size() == 1 and st.position.distance_to(_press_pos) < 16.0:
				_try_pick_square(st.position)
			_touch_points.erase(st.index)
			_prev_pinch_dist = 0.0
		return
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touch_points[sd.index] = sd.position
		if _touch_points.size() == 2:
			var pts := _touch_points.values()
			var dist := (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if _prev_pinch_dist > 0.0:
				_distance = clampf(_distance - (dist - _prev_pinch_dist) * 0.025, 6.2, 18.0)
			_prev_pinch_dist = dist
		elif _touch_points.size() == 1:
			_yaw -= sd.relative.x * sens
			_target_yaw = _yaw
			_pitch = clampf(_pitch - sd.relative.y * sens, -1.42, -0.32)
		return

	# Mouse orbit (Right-click or Middle-click), Zoom (Wheel), Pick (Left-click)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_orbiting = mb.pressed
			_last_pointer = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_distance = clampf(_distance - 0.8, 6.2, 18.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_distance = clampf(_distance + 0.8, 6.2, 18.0)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_pos = mb.position
			else:
				if mb.position.distance_to(_press_pos) < 12.0:
					_try_pick_square(mb.position)
	elif event is InputEventMouseMotion and _orbiting:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * sens
		_target_yaw = _yaw
		_pitch = clampf(_pitch - mm.relative.y * sens, -1.42, -0.32)


func _try_pick_square(screen_pos: Vector2) -> void:
	if not interaction_enabled or engine == null or engine.is_game_over():
		return
	if not (engine.turn in allowed_colors):
		return
	var ray_orig := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)
	if absf(ray_dir.y) < 0.0001:
		return
	var t := -ray_orig.y / ray_dir.y
	if t <= 0.0:
		return
	var hit := ray_orig + ray_dir * t
	var clicked_sq := _world_to_sq(hit)
	if clicked_sq < 0:
		_selected_sq = -1
		_legal_targets.clear()
		_rebuild_highlights()
		return

	if _selected_sq >= 0 and _legal_targets.has(clicked_sq):
		var mvs: Array = _legal_targets[clicked_sq]
		var needs_promo := int(mvs[0]["promotion"]) != ChessTypes.PieceType.NONE
		var from_s := _selected_sq
		_selected_sq = -1
		_legal_targets.clear()
		_rebuild_highlights()
		move_requested.emit(from_s, clicked_sq, needs_promo)
		return

	var piece := engine.get_piece(clicked_sq)
	if piece != 0 and ChessTypes.piece_color_of(piece) == engine.turn:
		_selected_sq = clicked_sq
		_legal_targets.clear()
		for mv in engine.get_legal_moves_for_square(clicked_sq):
			var ts: int = int(mv["to"])
			if not _legal_targets.has(ts):
				_legal_targets[ts] = []
			_legal_targets[ts].append(mv)
		AudioManager.play_sfx("select")
		_rebuild_highlights()
	else:
		if _selected_sq >= 0:
			AudioManager.play_sfx("illegal")
		_selected_sq = -1
		_legal_targets.clear()
		_rebuild_highlights()


func _rebuild_highlights() -> void:
	if _highlights_root == null:
		return
	for c in _highlights_root.get_children():
		c.queue_free()

	var tid := SettingsManager.board_theme if SettingsManager else "classic_wood"
	var t := BoardThemes.get_theme(tid)

	if _last_from >= 0:
		_add_pad(_last_from, t["last_move"], 0.94)
	if _last_to >= 0:
		_add_pad(_last_to, t["last_move"], 0.94)
	if _selected_sq >= 0:
		_add_pad(_selected_sq, t["select"], 0.96)

	if engine and (engine.status == ChessTypes.GameStatus.CHECK or engine.status == ChessTypes.GameStatus.CHECKMATE):
		var ksq := engine.white_king_sq if engine.turn == ChessTypes.PieceColor.WHITE else engine.black_king_sq
		if ksq >= 0:
			_add_pad(ksq, t["check"], 0.98)

	var show_legal := SettingsManager.show_legal_moves if SettingsManager else true
	if show_legal and _selected_sq >= 0 and engine:
		for to_sq in _legal_targets.keys():
			var is_cap := engine.get_piece(int(to_sq)) != 0 or bool(_legal_targets[to_sq][0]["is_en_passant"])
			_add_disc(int(to_sq), t["capture_ring"] if is_cap else Color(0.95, 0.82, 0.34, 0.72), 0.38 if is_cap else 0.17)


func _add_pad(sq_idx: int, col: Color, pad_size: float) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(pad_size, pad_size)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.position = _sq_to_world(sq_idx) + Vector3(0, 0.008, 0)
	_highlights_root.add_child(mi)


func _add_disc(sq_idx: int, col: Color, rad: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = 0.02
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.position = _sq_to_world(sq_idx) + Vector3(0, 0.015, 0)
	_highlights_root.add_child(mi)
