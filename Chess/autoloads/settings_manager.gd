extends Node

signal settings_changed(key: String, value: Variant)

const SETTINGS_PATH := "user://settings.cfg"

var view_mode: String = "2D" # "2D" or "3D"
var board_theme: String = "classic_wood" # classic_wood, emerald_slate, midnight_blue, royal_marble
var piece_style: String = "classic" # classic, royal, minimalist
var sfx_enabled: bool = true
var sfx_volume: float = 0.85
var music_enabled: bool = true
var music_volume: float = 0.35
var animations_enabled: bool = true
var animation_speed: float = 1.0 # 0.5 (slow), 1.0 (normal), 1.6 (fast)
var camera_sensitivity: float = 1.0 # 0.4 .. 2.0
var board_orientation: String = "auto" # auto, white, black
var ai_difficulty: String = "medium" # beginner, easy, medium, hard
var auto_rotate_2p: bool = false
var show_legal_moves: bool = true
var show_coordinates: bool = true


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	view_mode = str(cfg.get_value("display", "view_mode", view_mode))
	board_theme = str(cfg.get_value("display", "board_theme", board_theme))
	piece_style = str(cfg.get_value("display", "piece_style", piece_style))
	animations_enabled = bool(cfg.get_value("display", "animations_enabled", animations_enabled))
	animation_speed = float(cfg.get_value("display", "animation_speed", animation_speed))
	camera_sensitivity = float(cfg.get_value("display", "camera_sensitivity", camera_sensitivity))
	board_orientation = str(cfg.get_value("display", "board_orientation", board_orientation))
	auto_rotate_2p = bool(cfg.get_value("gameplay", "auto_rotate_2p", auto_rotate_2p))
	show_legal_moves = bool(cfg.get_value("gameplay", "show_legal_moves", show_legal_moves))
	show_coordinates = bool(cfg.get_value("gameplay", "show_coordinates", show_coordinates))
	ai_difficulty = str(cfg.get_value("gameplay", "ai_difficulty", ai_difficulty))
	sfx_enabled = bool(cfg.get_value("audio", "sfx_enabled", sfx_enabled))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", sfx_volume))
	music_enabled = bool(cfg.get_value("audio", "music_enabled", music_enabled))
	music_volume = float(cfg.get_value("audio", "music_volume", music_volume))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "view_mode", view_mode)
	cfg.set_value("display", "board_theme", board_theme)
	cfg.set_value("display", "piece_style", piece_style)
	cfg.set_value("display", "animations_enabled", animations_enabled)
	cfg.set_value("display", "animation_speed", animation_speed)
	cfg.set_value("display", "camera_sensitivity", camera_sensitivity)
	cfg.set_value("display", "board_orientation", board_orientation)
	cfg.set_value("gameplay", "auto_rotate_2p", auto_rotate_2p)
	cfg.set_value("gameplay", "show_legal_moves", show_legal_moves)
	cfg.set_value("gameplay", "show_coordinates", show_coordinates)
	cfg.set_value("gameplay", "ai_difficulty", ai_difficulty)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "music_enabled", music_enabled)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.save(SETTINGS_PATH)


func set_setting(key: String, value: Variant) -> void:
	if key in self:
		set(key, value)
		save_settings()
		settings_changed.emit(key, value)


func reset_defaults() -> void:
	view_mode = "2D"
	board_theme = "classic_wood"
	piece_style = "classic"
	sfx_enabled = true
	sfx_volume = 0.85
	music_enabled = true
	music_volume = 0.35
	animations_enabled = true
	animation_speed = 1.0
	camera_sensitivity = 1.0
	board_orientation = "auto"
	ai_difficulty = "medium"
	auto_rotate_2p = false
	show_legal_moves = true
	show_coordinates = true
	save_settings()
	settings_changed.emit("all", true)
