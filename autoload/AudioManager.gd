extends Node
## Short CC0 SFX plus looping shop music. Volume + mute persist in user://.

const SETTINGS_PATH := "user://kilichane_settings.json"

var _players: Dictionary = {}
var _music: AudioStreamPlayer
var _muted: bool = false
var music_vol: float = 0.75
var sfx_vol: float = 0.90


func _ready() -> void:
	_load_settings()
	for name in [
		"click", "confirm", "error", "select",
		"coins", "coins2", "hammer1", "hammer2",
		"metal_click", "bellows", "door_open", "door_close"
	]:
		var path := "res://assets/sounds/%s.ogg" % name
		if ResourceLoader.exists(path):
			var player := AudioStreamPlayer.new()
			player.stream = load(path)
			player.bus = "Master"
			add_child(player)
			_players[name] = player
	_music = AudioStreamPlayer.new()
	_music.bus = "Master"
	add_child(_music)
	_apply_volume()


func play(name: String) -> void:
	if _muted:
		return
	if _players.has(name):
		var p: AudioStreamPlayer = _players[name]
		p.pitch_scale = randf_range(0.94, 1.06)
		p.play()


func play_music(which: String = "tavern") -> void:
	var path := "res://assets/music/%s.ogg" % which
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if _music.stream == stream and _music.playing:
		return
	_music.stream = stream
	_apply_volume()
	if not _muted:
		_music.play()


func stop_music() -> void:
	_music.stop()


func set_muted(v: bool) -> void:
	_muted = v
	if _muted:
		_music.stop()
	elif _music.stream and not _music.playing:
		_music.play()
	_save_settings()


func is_muted() -> bool:
	return _muted


func toggle_mute() -> bool:
	set_muted(not _muted)
	return _muted


func set_music_volume(v: float) -> void:
	music_vol = clampf(v, 0.0, 1.0)
	_apply_volume()
	_save_settings()


func set_sfx_volume(v: float) -> void:
	sfx_vol = clampf(v, 0.0, 1.0)
	_apply_volume()
	_save_settings()


func _apply_volume() -> void:
	if _music:
		_music.volume_db = linear_to_db(maxf(music_vol, 0.001)) - 8.0
	for p in _players.values():
		(p as AudioStreamPlayer).volume_db = linear_to_db(maxf(sfx_vol, 0.001))


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	music_vol = clampf(float(d.get("music_vol", music_vol)), 0.0, 1.0)
	sfx_vol = clampf(float(d.get("sfx_vol", sfx_vol)), 0.0, 1.0)
	_muted = bool(d.get("muted", false))


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"music_vol": music_vol,
			"sfx_vol": sfx_vol,
			"muted": _muted,
		}))
