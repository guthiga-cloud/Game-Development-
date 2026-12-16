class_name ChessClock
extends RefCounted

var enabled: bool = true
var initial_seconds: float = 600.0
var increment_seconds: float = 0.0
var white_time: float = 600.0
var black_time: float = 600.0
var active_color: int = ChessTypes.PieceColor.WHITE
var running: bool = false


func configure(minutes: int, increment: int = 0) -> void:
	enabled = minutes > 0
	initial_seconds = float(minutes * 60)
	increment_seconds = float(maxi(0, increment))
	white_time = initial_seconds
	black_time = initial_seconds
	active_color = ChessTypes.PieceColor.WHITE
	running = false


func start(turn_color: int = ChessTypes.PieceColor.WHITE) -> void:
	active_color = turn_color
	if enabled:
		running = true


func pause() -> void:
	running = false


func resume() -> void:
	if enabled:
		running = true


func switch_turn(new_active_color: int, apply_increment: bool = true) -> void:
	if enabled and apply_increment and running:
		if active_color == ChessTypes.PieceColor.WHITE:
			white_time += increment_seconds
		else:
			black_time += increment_seconds
	active_color = new_active_color


# Returns -1 if no timeout, or PieceColor (0=WHITE, 1=BLACK) that flagged
func tick(delta: float) -> int:
	if not enabled or not running:
		return -1
	if active_color == ChessTypes.PieceColor.WHITE:
		white_time = maxf(0.0, white_time - delta)
		if white_time <= 0.0:
			running = false
			return ChessTypes.PieceColor.WHITE
	else:
		black_time = maxf(0.0, black_time - delta)
		if black_time <= 0.0:
			running = false
			return ChessTypes.PieceColor.BLACK
	return -1


static func format_time(seconds: float, is_enabled: bool = true) -> String:
	if not is_enabled:
		return "∞"
	var clamped := maxf(0.0, seconds)
	var mins := int(clamped) / 60
	var secs := int(clamped) % 60
	if clamped < 10.0:
		var tenths := int(floor((clamped - floor(clamped)) * 10.0))
		return "%d:%02d.%d" % [mins, secs, tenths]
	return "%02d:%02d" % [mins, secs]


func to_dict() -> Dictionary:
	return {
		"enabled": enabled,
		"initial_seconds": initial_seconds,
		"increment_seconds": increment_seconds,
		"white_time": white_time,
		"black_time": black_time,
		"active_color": active_color
	}


func from_dict(d: Dictionary) -> void:
	enabled = bool(d.get("enabled", true))
	initial_seconds = float(d.get("initial_seconds", 600.0))
	increment_seconds = float(d.get("increment_seconds", 0.0))
	white_time = float(d.get("white_time", initial_seconds))
	black_time = float(d.get("black_time", initial_seconds))
	active_color = int(d.get("active_color", ChessTypes.PieceColor.WHITE))
	running = false
