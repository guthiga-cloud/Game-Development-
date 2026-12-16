extends Node

signal history_updated
signal profile_updated
signal saved_games_updated

const PROFILE_PATH := "user://profile.json"
const HISTORY_PATH := "user://history.json"
const SAVED_GAMES_PATH := "user://saved_games.json"

var profile: Dictionary = {
	"player_name": "Grandmaster",
	"avatar_id": 0,
	"rating": 1200,
	"games_played": 0,
	"wins": 0,
	"losses": 0,
	"draws": 0,
	"win_streak": 0,
	"best_streak": 0,
	"preferred_mode": "2D",
	"created_at": ""
}

var history: Array = []
var saved_games: Array = []


func _ready() -> void:
	load_all()


func load_all() -> void:
	_load_profile()
	_load_history()
	_load_saved_games()


func _load_profile() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		profile["created_at"] = Time.get_datetime_string_from_system(false, true)
		save_profile()
		return
	var text := FileAccess.get_file_as_string(PROFILE_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		for k in parsed.keys():
			profile[k] = parsed[k]


func save_profile() -> void:
	var f := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(profile, "\t"))
		f.close()
	profile_updated.emit()


func update_profile_name(new_name: String) -> void:
	var cleaned := new_name.strip_edges()
	if cleaned.is_empty():
		cleaned = "Grandmaster"
	profile["player_name"] = cleaned.substr(0, 24)
	save_profile()


func update_avatar(avatar_id: int) -> void:
	profile["avatar_id"] = clampi(avatar_id, 0, 5)
	save_profile()


func record_match_result(match_record: Dictionary) -> void:
	var record := match_record.duplicate(true)
	if not record.has("id"):
		record["id"] = str(Time.get_unix_time_from_system()) + "_" + str(randi() % 10000)
	if not record.has("timestamp"):
		record["timestamp"] = Time.get_datetime_string_from_system(false, true)
	history.push_front(record)
	if history.size() > 100:
		history.resize(100)
	_save_history()

	profile["games_played"] = int(profile.get("games_played", 0)) + 1
	var outcome: String = str(record.get("player_outcome", "draw"))
	var mode: String = str(record.get("game_mode", "ai"))
	if mode == "ai":
		var diff: String = str(record.get("ai_difficulty", "medium"))
		var opp_rating := _difficulty_rating(diff)
		var player_rating := int(profile.get("rating", 1200))
		var expected := 1.0 / (1.0 + pow(10.0, float(opp_rating - player_rating) / 400.0))
		var score := 0.5
		if outcome == "win":
			score = 1.0
			profile["wins"] = int(profile.get("wins", 0)) + 1
			profile["win_streak"] = int(profile.get("win_streak", 0)) + 1
			profile["best_streak"] = maxi(int(profile.get("best_streak", 0)), int(profile["win_streak"]))
		elif outcome == "loss":
			score = 0.0
			profile["losses"] = int(profile.get("losses", 0)) + 1
			profile["win_streak"] = 0
		else:
			profile["draws"] = int(profile.get("draws", 0)) + 1
			profile["win_streak"] = 0
		profile["rating"] = maxi(400, int(round(player_rating + 24.0 * (score - expected))))
	else:
		if outcome == "draw":
			profile["draws"] = int(profile.get("draws", 0)) + 1
		else:
			profile["wins"] = int(profile.get("wins", 0)) + 1

	save_profile()
	history_updated.emit()


func _difficulty_rating(diff: String) -> int:
	match diff:
		"beginner": return 700
		"easy": return 1000
		"medium": return 1350
		"hard": return 1700
		_: return 1200


func _load_history() -> void:
	if not FileAccess.file_exists(HISTORY_PATH):
		history = []
		return
	var text := FileAccess.get_file_as_string(HISTORY_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Array:
		history = parsed
	else:
		history = []


func _save_history() -> void:
	var f := FileAccess.open(HISTORY_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(history, "\t"))
		f.close()


func delete_history_entry(entry_id: String) -> void:
	for i in range(history.size() - 1, -1, -1):
		if str(history[i].get("id", "")) == entry_id:
			history.remove_at(i)
	_save_history()
	history_updated.emit()


func clear_history() -> void:
	history.clear()
	_save_history()
	history_updated.emit()


func _load_saved_games() -> void:
	if not FileAccess.file_exists(SAVED_GAMES_PATH):
		saved_games = []
		return
	var text := FileAccess.get_file_as_string(SAVED_GAMES_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Array:
		saved_games = parsed
	else:
		saved_games = []


func _save_saved_games() -> void:
	var f := FileAccess.open(SAVED_GAMES_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(saved_games, "\t"))
		f.close()


func save_unfinished_game(game_data: Dictionary) -> String:
	var data := game_data.duplicate(true)
	var gid: String = str(data.get("id", ""))
	if gid.is_empty():
		gid = "save_" + str(Time.get_unix_time_from_system()) + "_" + str(randi() % 10000)
		data["id"] = gid
	data["saved_at"] = Time.get_datetime_string_from_system(false, true)

	var replaced := false
	for i in range(saved_games.size()):
		if str(saved_games[i].get("id", "")) == gid:
			saved_games[i] = data
			replaced = true
			break
	if not replaced:
		saved_games.push_front(data)
	if saved_games.size() > 25:
		saved_games.resize(25)
	_save_saved_games()
	saved_games_updated.emit()
	return gid


func delete_saved_game(game_id: String) -> void:
	for i in range(saved_games.size() - 1, -1, -1):
		if str(saved_games[i].get("id", "")) == game_id:
			saved_games.remove_at(i)
	_save_saved_games()
	saved_games_updated.emit()
