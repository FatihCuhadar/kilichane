extends Node
## Juice: floating numbers, screen shake, spark bursts.

var _shake_cam: Camera2D
var _shake_left: float = 0.0
var _shake_amp: float = 0.0
var _hud: CanvasLayer


func _ready() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 80
	_hud.name = "FXLayer"
	add_child(_hud)


func set_camera(cam: Camera2D) -> void:
	_shake_cam = cam


func shake(amount: float = 4.0, time: float = 0.18) -> void:
	_shake_amp = amount
	_shake_left = time


func _process(delta: float) -> void:
	if _shake_cam == null:
		return
	if _shake_left > 0.0:
		_shake_left -= delta
		var k := _shake_left
		_shake_cam.offset = Vector2(
			randf_range(-_shake_amp, _shake_amp) * k * 8.0,
			randf_range(-_shake_amp, _shake_amp) * k * 8.0
		)
	else:
		_shake_cam.offset = Vector2.ZERO


func popup(text: String, at: Vector2, color: Color = UITheme.GOLD) -> void:
	var l := UITheme.label(text, 18, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = at + Vector2(-40, -8)
	l.size = Vector2(80, 20)
	l.z_index = 50
	# Prefer the current scene so it sits in the same canvas transform.
	var parent: Node = _hud
	var tree := get_tree()
	if tree and tree.current_scene:
		parent = tree.current_scene
	parent.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 28, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.15)
	tw.chain().tween_callback(l.queue_free)


func sparks(at: Vector2, parent: Node = null) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.emitting = true
	p.amount = 18
	p.lifetime = 0.45
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.gravity = Vector2(0, 180)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	p.color = Color(1.0, 0.75, 0.25)
	p.color_ramp = _spark_ramp()
	var host := parent if parent else (get_tree().current_scene if get_tree() else _hud)
	host.add_child(p)
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)


func _spark_ramp() -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray([
		Color(1, 0.95, 0.6, 1),
		Color(1, 0.5, 0.1, 0.8),
		Color(0.3, 0.05, 0.0, 0),
	])
	return g


func flash(color: Color = Color(1, 0.85, 0.4, 0.35), time: float = 0.2) -> void:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.full_rect(r)
	var wrap := Control.new()
	UITheme.full_rect(wrap)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(r)
	_hud.add_child(wrap)
	var tw := create_tween()
	tw.tween_property(r, "modulate:a", 0.0, time)
	tw.tween_callback(wrap.queue_free)
