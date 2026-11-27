extends Node
## Short CC0 SFX plus looping shop music. Honors GameState.muted when present.

var _players: Dictionary = {}
var _music: AudioStreamPlayer
var _muted: bool = false


func _ready() -> void:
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
	_music.volume_db = -14.0
	add_child(_music)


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
	_music.stream = stream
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


func is_muted() -> bool:
	return _muted


func toggle_mute() -> bool:
	set_muted(not _muted)
	return _muted
