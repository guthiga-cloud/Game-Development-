class_name ChessTypes
extends RefCounted

enum PieceColor {
	WHITE = 0,
	BLACK = 1
}

enum PieceType {
	NONE = 0,
	PAWN = 1,
	KNIGHT = 2,
	BISHOP = 3,
	ROOK = 4,
	QUEEN = 5,
	KING = 6
}

enum GameStatus {
	PLAYING = 0,
	CHECK = 1,
	CHECKMATE = 2,
	STALEMATE = 3,
	DRAW_THREEFOLD = 4,
	DRAW_FIFTY_MOVE = 5,
	DRAW_INSUFFICIENT = 6,
	DRAW_AGREEMENT = 7,
	RESIGNED = 8,
	TIMEOUT = 9
}

const CASTLE_WK := 1
const CASTLE_WQ := 2
const CASTLE_BK := 4
const CASTLE_BQ := 8

const PIECE_VALUES := {
	PieceType.NONE: 0,
	PieceType.PAWN: 100,
	PieceType.KNIGHT: 320,
	PieceType.BISHOP: 330,
	PieceType.ROOK: 500,
	PieceType.QUEEN: 900,
	PieceType.KING: 20000
}

const PIECE_LETTERS := {
	PieceType.PAWN: "P",
	PieceType.KNIGHT: "N",
	PieceType.BISHOP: "B",
	PieceType.ROOK: "R",
	PieceType.QUEEN: "Q",
	PieceType.KING: "K"
}

const UNICODE_WHITE := {
	PieceType.KING: "♔",
	PieceType.QUEEN: "♕",
	PieceType.ROOK: "♖",
	PieceType.BISHOP: "♗",
	PieceType.KNIGHT: "♘",
	PieceType.PAWN: "♙"
}

const UNICODE_BLACK := {
	PieceType.KING: "♚",
	PieceType.QUEEN: "♛",
	PieceType.ROOK: "♜",
	PieceType.BISHOP: "♝",
	PieceType.KNIGHT: "♞",
	PieceType.PAWN: "♟"
}


static func make_piece(piece_type: int, piece_color: int) -> int:
	if piece_type == PieceType.NONE:
		return 0
	return piece_type if piece_color == PieceColor.WHITE else -piece_type


static func piece_type_of(piece: int) -> int:
	return absi(piece)


static func piece_color_of(piece: int) -> int:
	return PieceColor.WHITE if piece > 0 else PieceColor.BLACK


static func is_empty(piece: int) -> bool:
	return piece == 0


static func opposite_color(c: int) -> int:
	return PieceColor.BLACK if c == PieceColor.WHITE else PieceColor.WHITE


static func sq(file_idx: int, rank_idx: int) -> int:
	return rank_idx * 8 + file_idx


static func file_of(square: int) -> int:
	return square & 7


static func rank_of(square: int) -> int:
	return square >> 3


static func sq_to_algebraic(square: int) -> String:
	if square < 0 or square > 63:
		return "-"
	var files := "abcdefgh"
	return files[file_of(square)] + str(rank_of(square) + 1)


static func algebraic_to_sq(alg: String) -> int:
	if alg.length() != 2:
		return -1
	var f := "abcdefgh".find(alg[0].to_lower())
	var r := int(alg[1]) - 1
	if f < 0 or f > 7 or r < 0 or r > 7:
		return -1
	return sq(f, r)


static func make_move(
	from_sq: int,
	to_sq: int,
	piece: int,
	captured: int = 0,
	promotion: int = PieceType.NONE,
	is_en_passant: bool = false,
	is_castle: bool = false,
	is_double_pawn: bool = false
) -> Dictionary:
	return {
		"from": from_sq,
		"to": to_sq,
		"piece": piece,
		"captured": captured,
		"promotion": promotion,
		"is_en_passant": is_en_passant,
		"is_castle": is_castle,
		"is_double_pawn": is_double_pawn,
		"san": ""
	}
