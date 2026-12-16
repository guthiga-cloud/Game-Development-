extends Node

var current_match_config: Dictionary = {
	"game_mode": "ai", # "ai" or "local_2p"
	"ai_difficulty": "medium", # beginner, easy, medium, hard
	"player_color": 0, # 0 = White, 1 = Black
	"time_control_minutes": 10, # 1, 3, 5, 10, 15, 0 (Unlimited)
	"time_increment_seconds": 0,
	"view_mode": "2D", # "2D" or "3D"
	"auto_rotate_2p": false,
	"resume_data": {} # Populated when resuming an unfinished match
}


func start_new_match(config: Dictionary) -> void:
	current_match_config = {
		"game_mode": str(config.get("game_mode", "ai")),
		"ai_difficulty": str(config.get("ai_difficulty", SettingsManager.ai_difficulty)),
		"player_color": int(config.get("player_color", 0)),
		"time_control_minutes": int(config.get("time_control_minutes", 10)),
		"time_increment_seconds": int(config.get("time_increment_seconds", 0)),
		"view_mode": str(config.get("view_mode", SettingsManager.view_mode)),
		"auto_rotate_2p": bool(config.get("auto_rotate_2p", SettingsManager.auto_rotate_2p)),
		"resume_data": config.get("resume_data", {})
	}
	get_tree().change_scene_to_file("res://scenes/match_scene.tscn")


func resume_saved_match(saved_data: Dictionary) -> void:
	var cfg := {
		"game_mode": str(saved_data.get("game_mode", "ai")),
		"ai_difficulty": str(saved_data.get("ai_difficulty", "medium")),
		"player_color": int(saved_data.get("player_color", 0)),
		"time_control_minutes": int(saved_data.get("time_control_minutes", 10)),
		"time_increment_seconds": int(saved_data.get("time_increment_seconds", 0)),
		"view_mode": str(saved_data.get("view_mode", SettingsManager.view_mode)),
		"auto_rotate_2p": bool(saved_data.get("auto_rotate_2p", SettingsManager.auto_rotate_2p)),
		"resume_data": saved_data.duplicate(true)
	}
	start_new_match(cfg)


func go_to_main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
