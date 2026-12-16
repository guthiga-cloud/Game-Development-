class_name PieceMeshFactory
extends RefCounted

static var _cache: Dictionary = {}


static func get_piece_mesh(piece_type: int) -> ArrayMesh:
	if _cache.has(piece_type):
		return _cache[piece_type]
	var mesh: ArrayMesh
	match piece_type:
		ChessTypes.PieceType.PAWN:
			mesh = _build_lathe([
				Vector2(0.0, 0.0), Vector2(0.32, 0.0), Vector2(0.32, 0.07),
				Vector2(0.25, 0.13), Vector2(0.22, 0.20), Vector2(0.14, 0.44),
				Vector2(0.18, 0.50), Vector2(0.12, 0.54), Vector2(0.19, 0.65),
				Vector2(0.18, 0.76), Vector2(0.10, 0.84), Vector2(0.0, 0.86)
			], 20)
		ChessTypes.PieceType.ROOK:
			mesh = _build_rook()
		ChessTypes.PieceType.KNIGHT:
			mesh = _build_knight()
		ChessTypes.PieceType.BISHOP:
			mesh = _build_lathe([
				Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.34, 0.08),
				Vector2(0.26, 0.16), Vector2(0.20, 0.30), Vector2(0.14, 0.62),
				Vector2(0.22, 0.70), Vector2(0.15, 0.76), Vector2(0.23, 0.94),
				Vector2(0.18, 1.10), Vector2(0.06, 1.22), Vector2(0.09, 1.28),
				Vector2(0.05, 1.33), Vector2(0.0, 1.35)
			], 20)
		ChessTypes.PieceType.QUEEN:
			mesh = _build_queen()
		ChessTypes.PieceType.KING:
			mesh = _build_king()
		_:
			mesh = _build_lathe([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.2, 0.5), Vector2(0.0, 0.5)], 12)
	_cache[piece_type] = mesh
	return mesh


static func _build_lathe(profile: Array, segments: int = 20) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_lathe_to_st(st, profile, segments)
	st.generate_normals()
	return st.commit()


static func _add_lathe_to_st(st: SurfaceTool, profile: Array, segments: int) -> void:
	for i in range(profile.size() - 1):
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		for s in range(segments):
			var a0 := TAU * float(s) / float(segments)
			var a1 := TAU * float(s + 1) / float(segments)
			var c0 := cos(a0)
			var s0 := sin(a0)
			var c1 := cos(a1)
			var s1 := sin(a1)

			var v00 := Vector3(p0.x * c0, p0.y, p0.x * s0)
			var v01 := Vector3(p0.x * c1, p0.y, p0.x * s1)
			var v10 := Vector3(p1.x * c0, p1.y, p1.x * s0)
			var v11 := Vector3(p1.x * c1, p1.y, p1.x * s1)

			st.add_vertex(v00)
			st.add_vertex(v10)
			st.add_vertex(v11)

			st.add_vertex(v00)
			st.add_vertex(v11)
			st.add_vertex(v01)


static func _add_box_to_st(st: SurfaceTool, center: Vector3, half: Vector3) -> void:
	var x0 := center.x - half.x
	var x1 := center.x + half.x
	var y0 := center.y - half.y
	var y1 := center.y + half.y
	var z0 := center.z - half.z
	var z1 := center.z + half.z
	var faces := [
		[Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1)],
		[Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0)],
		[Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0)],
		[Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1)],
		[Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0)],
		[Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1)]
	]
	for f in faces:
		st.add_vertex(f[0]); st.add_vertex(f[1]); st.add_vertex(f[2])
		st.add_vertex(f[0]); st.add_vertex(f[2]); st.add_vertex(f[3])


static func _build_rook() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_lathe_to_st(st, [
		Vector2(0.0, 0.0), Vector2(0.35, 0.0), Vector2(0.35, 0.09),
		Vector2(0.28, 0.16), Vector2(0.24, 0.26), Vector2(0.20, 0.72),
		Vector2(0.27, 0.80), Vector2(0.27, 0.96), Vector2(0.18, 0.96),
		Vector2(0.18, 0.86), Vector2(0.0, 0.86)
	], 20)
	# 6 battlements on top
	for i in range(6):
		var ang := TAU * float(i) / 6.0
		var pos := Vector3(cos(ang) * 0.22, 1.03, sin(ang) * 0.22)
		_add_box_to_st(st, pos, Vector3(0.06, 0.08, 0.06))
	st.generate_normals()
	return st.commit()


static func _build_knight() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Turned pedestal base
	_add_lathe_to_st(st, [
		Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.34, 0.08),
		Vector2(0.27, 0.16), Vector2(0.23, 0.26), Vector2(0.0, 0.26)
	], 20)
	# Sculpted horse chest, neck, head, snout, ears
	_add_box_to_st(st, Vector3(0.0, 0.44, 0.02), Vector3(0.15, 0.20, 0.18))
	_add_box_to_st(st, Vector3(0.0, 0.70, 0.05), Vector3(0.13, 0.18, 0.16))
	_add_box_to_st(st, Vector3(0.0, 0.92, -0.02), Vector3(0.12, 0.14, 0.22))
	_add_box_to_st(st, Vector3(0.0, 0.84, -0.22), Vector3(0.09, 0.09, 0.14))
	# Ears
	_add_box_to_st(st, Vector3(-0.07, 1.11, 0.06), Vector3(0.035, 0.08, 0.04))
	_add_box_to_st(st, Vector3(0.07, 1.11, 0.06), Vector3(0.035, 0.08, 0.04))
	# Mane crest
	_add_box_to_st(st, Vector3(0.0, 0.68, 0.19), Vector3(0.05, 0.30, 0.06))
	st.generate_normals()
	return st.commit()


static func _build_queen() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_lathe_to_st(st, [
		Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.36, 0.09),
		Vector2(0.28, 0.17), Vector2(0.22, 0.34), Vector2(0.15, 0.78),
		Vector2(0.24, 0.88), Vector2(0.16, 0.96), Vector2(0.28, 1.24),
		Vector2(0.18, 1.28), Vector2(0.10, 1.38), Vector2(0.0, 1.44)
	], 24)
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		_add_box_to_st(st, Vector3(cos(ang) * 0.25, 1.30, sin(ang) * 0.25), Vector3(0.035, 0.06, 0.035))
	st.generate_normals()
	return st.commit()


static func _build_king() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_lathe_to_st(st, [
		Vector2(0.0, 0.0), Vector2(0.37, 0.0), Vector2(0.37, 0.10),
		Vector2(0.29, 0.18), Vector2(0.23, 0.36), Vector2(0.16, 0.84),
		Vector2(0.25, 0.94), Vector2(0.17, 1.02), Vector2(0.27, 1.30),
		Vector2(0.16, 1.38), Vector2(0.0, 1.40)
	], 24)
	# Royal Cross on top
	_add_box_to_st(st, Vector3(0.0, 1.54, 0.0), Vector3(0.04, 0.16, 0.04))
	_add_box_to_st(st, Vector3(0.0, 1.58, 0.0), Vector3(0.13, 0.04, 0.04))
	st.generate_normals()
	return st.commit()
