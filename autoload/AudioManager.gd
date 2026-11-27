extends Node
## Plays short CC0 SFX by name from res://assets/sounds.

var _players: Dictionary = {}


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


func play(name: String) -> void:
	if _players.has(name):
		var p: AudioStreamPlayer = _players[name]
		p.pitch_scale = randf_range(0.94, 1.06)
		p.play()
