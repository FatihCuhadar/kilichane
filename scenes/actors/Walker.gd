class_name Walker
extends Node2D
## Tiny 16×16 character with walk frames, optional hammer, and a 1px bob.

signal arrived

var sprite: Sprite2D
var _idle: Texture2D
var _walk: Array[Texture2D] = []
var _hammer: Array[Texture2D] = []
var _mode := "idle"
var _frame := 0
var _acc := 0.0
var _walking := false
var emote: Sprite2D


func setup(idle: Texture2D, walk_frames: Array, hammer_frames: Array = []) -> void:
	_idle = idle
	for f in walk_frames:
		_walk.append(f)
	for f in hammer_frames:
		_hammer.append(f)
	sprite = Sprite2D.new()
	sprite.texture = _idle
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	emote = Sprite2D.new()
	emote.centered = false
	emote.position = Vector2(2, -12)
	emote.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emote.visible = false
	add_child(emote)


func set_skins(idle: Texture2D, walk_frames: Array, hammer_frames: Array = []) -> void:
	_idle = idle
	_walk.clear()
	_hammer.clear()
	for f in walk_frames:
		_walk.append(f)
	for f in hammer_frames:
		_hammer.append(f)
	_apply_frame()


func set_mode(mode: String) -> void:
	_mode = mode
	_frame = 0
	_acc = 0.0
	_apply_frame()


func walk_to(dest: Vector2, seconds: float = 0.7) -> void:
	_walking = true
	set_mode("walk")
	if dest.x < position.x:
		sprite.flip_h = true
	elif dest.x > position.x:
		sprite.flip_h = false
	var tw := create_tween()
	tw.tween_property(self, "position", dest, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_walking = false
	set_mode("idle")
	arrived.emit()


func show_emote(tex: Texture2D, seconds: float = 0.9) -> void:
	emote.texture = tex
	emote.visible = true
	emote.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(emote, "position:y", emote.position.y - 4, seconds).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(emote, "modulate:a", 0.0, seconds).set_delay(seconds * 0.4)
	await tw.finished
	emote.visible = false
	emote.position.y += 4


func _process(delta: float) -> void:
	var frames: Array[Texture2D] = []
	var spd := 0.14
	if _mode == "walk" and _walk.size() > 0:
		frames = _walk
	elif _mode == "hammer" and _hammer.size() > 0:
		frames = _hammer
		spd = 0.16
	else:
		if sprite and _idle:
			sprite.texture = _idle
		return
	_acc += delta
	if _acc >= spd:
		_acc = 0.0
		_frame = (_frame + 1) % frames.size()
		_apply_frame()


func _apply_frame() -> void:
	if sprite == null:
		return
	if _mode == "walk" and _walk.size() > 0:
		sprite.texture = _walk[_frame % _walk.size()]
	elif _mode == "hammer" and _hammer.size() > 0:
		sprite.texture = _hammer[_frame % _hammer.size()]
	elif _idle:
		sprite.texture = _idle
