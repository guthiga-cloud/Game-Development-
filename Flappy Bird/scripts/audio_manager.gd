extends Node
## Lightweight audio manager with graceful fallback when optional audio assets are missing.

signal mute_changed(is_muted: bool)

const SOUND_PATHS := {
	"flap": "res://assets/sounds/flap.wav",
	"score": "res://assets/sounds/score.wav",
	"hit": "res://assets/sounds/hit.wav",
	"click": "res://assets/sounds/click.wav",
}
const BGM_PATH := "res://assets/sounds/bgm.wav"

var is_muted: bool = false
var _streams: Dictionary = {}
var _sfx_players: Dictionary = {}
var _bgm_player: AudioStreamPlayer


func _ready() -> void:
	_load_sfx()
	_setup_bgm()


func _exit_tree() -> void:
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	for player in _sfx_players.values():
		if player != null:
			player.stop()
			player.stream = null
	_streams.clear()
	_sfx_players.clear()


func _load_sfx() -> void:
	for sound_name: String in SOUND_PATHS.keys():
		var path: String = SOUND_PATHS[sound_name]
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				_streams[sound_name] = stream
				var player := AudioStreamPlayer.new()
				player.name = "SFX_%s" % sound_name
				player.stream = stream
				player.volume_db = _default_volume_for(sound_name)
				add_child(player)
				_sfx_players[sound_name] = player


func _setup_bgm() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.volume_db = -14.0
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)

	if ResourceLoader.exists(BGM_PATH):
		var stream := load(BGM_PATH) as AudioStream
		if stream != null:
			_bgm_player.stream = stream
			if not is_muted:
				_bgm_player.play()


func _default_volume_for(sound_name: String) -> float:
	match sound_name:
		"flap":
			return -4.0
		"score":
			return -3.0
		"hit":
			return -2.0
		"click":
			return -5.0
		_:
			return -4.0


func _on_bgm_finished() -> void:
	if not is_muted and _bgm_player != null and _bgm_player.stream != null:
		_bgm_player.play()


func play_sfx(sound_name: String) -> void:
	if is_muted:
		return
	if not _sfx_players.has(sound_name):
		return
	var player: AudioStreamPlayer = _sfx_players[sound_name]
	if player != null and player.stream != null:
		player.stop()
		player.play()


func play_flap() -> void:
	play_sfx("flap")


func play_score() -> void:
	play_sfx("score")


func play_hit() -> void:
	play_sfx("hit")


func play_click() -> void:
	play_sfx("click")


func toggle_mute() -> void:
	set_muted(not is_muted)


func set_muted(muted: bool) -> void:
	is_muted = muted
	if _bgm_player != null:
		if is_muted:
			_bgm_player.stop()
		elif _bgm_player.stream != null and not _bgm_player.playing:
			_bgm_player.play()
	mute_changed.emit(is_muted)
