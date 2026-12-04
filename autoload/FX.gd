extends Node
## Juice: floating numbers, screen shake, spark bursts.

var _shake_cam: Camera2D
var _shake_left: float = 0.0
var _shake_amp: float = 0.0
var _hud: CanvasLayer


var _js_give_cb: JavaScriptObject
var _js_broke_cb: JavaScriptObject
var _js_fill_cb: JavaScriptObject
var _js_slow_cb: JavaScriptObject
var _js_save_cb: JavaScriptObject
var _slow_scale: float = 1.0
var _js_freeze_cb: JavaScriptObject


func web_hooks_enabled() -> bool:
	# Test hooks stay out of release/web zips.
	return OS.has_feature("web") and OS.is_debug_build()


func _ready() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 80
	_hud.name = "FXLayer"
	add_child(_hud)
	if web_hooks_enabled():
		_js_freeze_cb = JavaScriptBridge.create_callback(_on_js_freeze)
		JavaScriptBridge.get_interface("window")._khFreezeCb = _js_freeze_cb
		_js_give_cb = JavaScriptBridge.create_callback(_on_js_give)
		JavaScriptBridge.get_interface("window")._khGiveCb = _js_give_cb
		_js_broke_cb = JavaScriptBridge.create_callback(_on_js_broke)
		JavaScriptBridge.get_interface("window")._khBrokeCb = _js_broke_cb
		_js_fill_cb = JavaScriptBridge.create_callback(_on_js_fill)
		JavaScriptBridge.get_interface("window")._khFillCb = _js_fill_cb
		_js_save_cb = JavaScriptBridge.create_callback(_on_js_save)
		JavaScriptBridge.get_interface("window")._khSaveCb = _js_save_cb
		_js_slow_cb = JavaScriptBridge.create_callback(_on_js_slow)
		JavaScriptBridge.get_interface("window")._khSlowCb = _js_slow_cb
		JavaScriptBridge.eval("""
			window._khBroke = function(){ if (window._khBrokeCb) window._khBrokeCb(); };
			window._khFill = function(){ if (window._khFillCb) window._khFillCb(); };
			window._khSave = function(j){ if (window._khSaveCb) window._khSaveCb(j); };
			window._khSlow = function(v){ if (window._khSlowCb) window._khSlowCb(v); };
			window._khGive = function(n){ if (window._khGiveCb) window._khGiveCb(n); };
			window._khFrozen = 0;
			window._khSetFrozen = function(v){
				window._khFrozen = v ? 1 : 0;
				if (window._khFreezeCb) window._khFreezeCb(window._khFrozen);
			};
		""")


## Debug-only: put one of every recipe on the rack and counter for art checks.
func _on_js_fill(_args: Array) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	# Curated so the previously muddy shield / cauldron sit on both the rack and the counter.
	var rack: Array = ["short_sword", "pala", "yatagan", "spear", "horseshoe", "shield", "cauldron", "expedition_spear"]
	var counter: Array = ["shield", "cauldron", "pala", "yatagan", "horseshoe", "spear"]
	gs.forged_log.clear()
	gs.showcase.clear()
	for i in range(rack.size() - 1, -1, -1):
		gs.forged_log.append(String(rack[i]))
	for id in counter:
		gs.showcase.append(String(id))
	EventBus.inventory_changed.emit()


## Debug-only: strip gold, ore and stock so the Halil credit rescue can be seen.
func _on_js_broke(_args: Array) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	gs.gold = 0
	for k in gs.materials.keys():
		gs.materials[k] = 0
	gs.stock.clear()
	EventBus.gold_changed.emit(gs.gold)
	EventBus.inventory_changed.emit()


## Debug-only: write a raw save file (old / locked saves) for Continue tests.
func _on_js_save(args: Array) -> void:
	if args.is_empty():
		return
	var f := FileAccess.open("user://kilichane_save.json", FileAccess.WRITE)
	if f:
		f.store_string(String(args[0]))
		f.close()


## Debug-only: slow motion so swing frames can be screenshotted on a slow test box.
func _on_js_slow(args: Array) -> void:
	_slow_scale = clampf(float(args[0]) if args.size() > 0 else 1.0, 0.05, 1.0)
	Engine.time_scale = _slow_scale


## Debug-only (web debug export): add gold so tests can reach Sv.3 quickly.
func _on_js_give(args: Array) -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	gs.gold += int(args[0]) if args.size() > 0 else 100
	EventBus.gold_changed.emit(gs.gold)


func set_camera(cam: Camera2D) -> void:
	_shake_cam = cam


func shake(amount: float = 4.0, time: float = 0.18) -> void:
	_shake_amp = amount
	_shake_left = time


func _on_js_freeze(args: Array) -> void:
	var v := 0
	if args.size() > 0:
		v = int(args[0])
	Engine.time_scale = 0.0 if v == 1 else _slow_scale


func _process(delta: float) -> void:
	if _shake_cam == null:
		return
	if _shake_left > 0.0:
		_shake_left -= delta
		var k := _shake_left
		_shake_cam.offset = Vector2(
			roundf(randf_range(-_shake_amp, _shake_amp) * k * 8.0),
			roundf(randf_range(-_shake_amp, _shake_amp) * k * 8.0)
		)
	else:
		_shake_cam.offset = Vector2.ZERO


func popup(text: String, at: Vector2, color: Color = UITheme.GOLD) -> void:
	var l := UITheme.label(text, 9, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = at + Vector2(-24, -6)
	l.size = Vector2(48, 12)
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
	var host := parent if parent else (get_tree().current_scene if get_tree() else _hud)
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.emitting = true
	p.amount = 28
	p.lifetime = 0.5
	p.explosiveness = 0.92
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 90.0
	p.gravity = Vector2(0, 160)
	p.scale_amount_min = 1.4
	p.scale_amount_max = 3.0
	p.color = Color(1.0, 0.8, 0.3)
	p.color_ramp = _spark_ramp()
	host.add_child(p)
	# Reliable ember sprites (particles can be hard to catch on CanvasLayer).
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in range(10):
		var e := ColorRect.new()
		e.color = Color(1.0, 0.85, 0.3, 1.0) if i % 2 == 0 else Color(1.0, 0.45, 0.1, 1.0)
		e.size = Vector2(2, 2) if i % 3 else Vector2(3, 3)
		e.position = at + Vector2(rng.randf_range(-4, 4), rng.randf_range(-2, 2))
		host.add_child(e)
		var tw := create_tween()
		var dest := e.position + Vector2(rng.randf_range(-28, 28), rng.randf_range(-36, -8))
		tw.tween_property(e, "position", dest, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(e, "modulate:a", 0.0, 0.4)
		tw.tween_callback(e.queue_free)
	get_tree().create_timer(0.7).timeout.connect(p.queue_free)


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
