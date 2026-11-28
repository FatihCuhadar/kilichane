extends CanvasLayer
## Close-up forge scene: heated blade on the anvil, swinging hammer, rhythm.

signal finished(result: Dictionary)

var recipe_id: String = "short_sword"

var _hits_needed: int = 4
var _hit_index: int = 0
var _scores: Array = []
var _heat: float = 0.42
var _marker: float = 0.0
var _marker_dir: float = 1.0
var _running: bool = true
var _between_hits: bool = false
var _bellows_cd: float = 0.0
var _result_timer: float = -1.0
var _js_closed: bool = false
var _js_acc: float = 0.0
var _last_note: String = "Isıyı yeşil bölgeye getir, sonra vur."
var _cfg: Dictionary = {}
var _hitstop: float = 0.0
var _ready_left: float = 0.40

var _stage: Node2D
var _blade: Sprite2D
var _hilt: Sprite2D
var _glow: Sprite2D
var _glow_add: Sprite2D
var _work: Node2D
var _hammer: Sprite2D
var _heat_fill: ColorRect
var _heat_track: Control
var _window_rect: ColorRect
var _marker_rect: ColorRect
var _track: Control
var _trail_rects: Array = []
var _trail_hist: Array = []
var _title: Label
var _hit_label: Label
var _heat_label: Label
var _note: Label
var _popup: Label
var _popup_tween: Tween
var _result_box: Label
var _flash: ColorRect
var _fx_host: Node2D
var _shake_time: float = 0.0
var _shake_amp: float = 0.0
var _stage_origin := Vector2(160, 70)

const HAMMER_REST := -1.15
const HAMMER_HIT := 0.70


func _ready() -> void:
	var rec := GameState.recipe(recipe_id)
	_hits_needed = int(rec.get("hits", 4))
	_cfg = GameState.anvil_config()
	_heat = 0.42
	_ready_left = 0.40
	_last_note = "Hazır..."
	_build()
	_refresh_all()
	EventBus.forge_started.emit(recipe_id)


func _build() -> void:
	layer = 40
	var bg := TextureRect.new()
	if ResourceLoader.exists("res://assets/game/forge_bg.png"):
		bg.texture = load("res://assets/game/forge_bg.png")
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	UITheme.full_rect(bg)
	add_child(bg)
	if bg.texture == null:
		var fill := ColorRect.new()
		fill.color = Color(0.05, 0.03, 0.02)
		UITheme.full_rect(fill)
		add_child(fill)

	_flash = ColorRect.new()
	_flash.color = Color(1, 0.9, 0.5, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.full_rect(_flash)
	add_child(_flash)

	_stage = Node2D.new()
	_stage.position = _stage_origin
	add_child(_stage)

	var embers := CPUParticles2D.new()
	embers.position = Vector2(0, 28)
	embers.amount = 22
	embers.lifetime = 1.4
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(40, 6)
	embers.direction = Vector2(0, -1)
	embers.spread = 40.0
	embers.gravity = Vector2(0, -12)
	embers.initial_velocity_min = 6.0
	embers.initial_velocity_max = 18.0
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.2
	embers.color = Color(1.0, 0.45, 0.12, 0.85)
	embers.emitting = true
	_stage.add_child(embers)

	var anvil := Sprite2D.new()
	var apath := "res://assets/game/forge_anvil.png"
	if GameState.anvil_level >= 3 and ResourceLoader.exists("res://assets/game/forge_anvil_lv3.png"):
		apath = "res://assets/game/forge_anvil_lv3.png"
	elif GameState.anvil_level >= 2 and ResourceLoader.exists("res://assets/game/forge_anvil_lv2.png"):
		apath = "res://assets/game/forge_anvil_lv2.png"
	elif not ResourceLoader.exists(apath):
		apath = "res://assets/game/anvil.png"
	anvil.texture = load(apath)
	anvil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anvil.centered = true
	anvil.position = Vector2(0, 14)
	_stage.add_child(anvil)

	# Soft pool glow under the blade (additive).
	_glow = Sprite2D.new()
	if ResourceLoader.exists("res://assets/fx/light_cookie.png"):
		_glow.texture = load("res://assets/fx/light_cookie.png")
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow.centered = true
	_glow.position = Vector2(4, 8)
	_glow.modulate = Color(1.0, 0.4, 0.1, 0.0)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add_mat
	_stage.add_child(_glow)

	# Workpiece lies flat on the anvil face — no rotation, 1:1 pixels.
	_work = Node2D.new()
	_work.position = Vector2(-4, -4)
	_stage.add_child(_work)

	_glow_add = Sprite2D.new()
	_glow_add.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow_add.centered = true
	_glow_add.position = Vector2.ZERO
	var add_mat2 := CanvasItemMaterial.new()
	add_mat2.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_add.material = add_mat2
	_glow_add.modulate = Color(1, 0.4, 0.1, 0.0)
	_work.add_child(_glow_add)

	_blade = Sprite2D.new()
	_blade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_blade.centered = true
	_blade.position = Vector2.ZERO
	_work.add_child(_blade)
	_hilt = Sprite2D.new()
	_hilt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hilt.centered = true
	_hilt.position = Vector2.ZERO
	_work.add_child(_hilt)

	_hammer = Sprite2D.new()
	if ResourceLoader.exists("res://assets/game/hammer.png"):
		_hammer.texture = load("res://assets/game/hammer.png")
	_hammer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hammer.centered = true
	_hammer.offset = Vector2(0, 14)
	_hammer.position = Vector2(50, -30)
	_hammer.scale = Vector2(2, 2)
	_hammer.rotation = HAMMER_REST
	_stage.add_child(_hammer)

	_fx_host = Node2D.new()
	_fx_host.z_index = 20
	_fx_host.position = Vector2(8, 4)
	_stage.add_child(_fx_host)

	# Judgement rises from the hit point, never over the title / hit counter.
	_popup = UITheme.label("", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_popup.position = Vector2(-40, -32)
	_popup.size = Vector2(72, 12)
	_popup.z_index = 25
	_popup.modulate.a = 0.0
	_stage.add_child(_popup)

	var hud := Control.new()
	hud.theme = UITheme.theme
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.full_rect(hud)
	add_child(hud)

	_title = UITheme.label("", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_title.position = Vector2(8, 3)
	_title.size = Vector2(304, 12)
	hud.add_child(_title)
	_hit_label = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_hit_label.position = Vector2(8, 13)
	_hit_label.size = Vector2(304, 12)
	hud.add_child(_hit_label)

	# Result plate under the title, never over the blade.
	var rplate := Panel.new()
	rplate.visible = false
	rplate.z_index = 30
	rplate.position = Vector2(40, 26)
	rplate.size = Vector2(240, 16)
	var rs := StyleBoxFlat.new()
	rs.bg_color = UITheme.PANEL
	rs.border_color = UITheme.PANEL_EDGE
	rs.set_border_width_all(1)
	rplate.add_theme_stylebox_override("panel", rs)
	hud.add_child(rplate)
	_result_box = UITheme.label("", 9, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER)
	_result_box.visible = false
	_result_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_box.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rplate.add_child(_result_box)
	_result_box.set_meta("plate", rplate)


	# Meters + buttons live in a padded pixel panel under the scene.
	var dock := Panel.new()
	dock.position = Vector2(0, 116)
	dock.size = Vector2(320, 64)
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	var ds := StyleBoxFlat.new()
	ds.bg_color = UITheme.PANEL
	ds.border_color = UITheme.PANEL_EDGE_DIM
	ds.border_width_top = 1
	dock.add_theme_stylebox_override("panel", ds)
	hud.add_child(dock)
	var meter := VBoxContainer.new()
	meter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	meter.add_theme_constant_override("separation", 3)
	meter.mouse_filter = Control.MOUSE_FILTER_STOP
	dock.add_child(meter)

	var heat_row := HBoxContainer.new()
	heat_row.add_theme_constant_override("separation", 4)
	meter.add_child(heat_row)
	heat_row.add_child(UITheme.icon("res://assets/ui/icon_flame.png"))
	_heat_track = _pixel_track(10)
	heat_row.add_child(_heat_track)
	_heat_fill = ColorRect.new()
	_heat_track.add_child(_heat_fill)
	var sweet := ColorRect.new()
	sweet.name = "Sweet"
	sweet.color = Color("265c42")
	_heat_track.add_child(sweet)
	_heat_track.move_child(sweet, 0)
	_heat_track.resized.connect(_layout_heat)
	_heat_label = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	_heat_label.custom_minimum_size = Vector2(52, 10)
	heat_row.add_child(_heat_label)

	var rhythm_row := HBoxContainer.new()
	rhythm_row.add_theme_constant_override("separation", 4)
	meter.add_child(rhythm_row)
	rhythm_row.add_child(UITheme.icon("res://assets/ui/icon_hammer.png"))
	_track = _pixel_track(12)
	rhythm_row.add_child(_track)
	_window_rect = ColorRect.new()
	_window_rect.color = Color("3e8948")
	_track.add_child(_window_rect)
	for i in range(5):
		var tr := ColorRect.new()
		tr.color = Color(0.98, 0.86, 0.40, 0.0)
		tr.size = Vector2(2, 8)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_track.add_child(tr)
		_trail_rects.append(tr)
	_marker_rect = ColorRect.new()
	_marker_rect.color = Color("fee761")
	_marker_rect.size = Vector2(3, 12)
	_track.add_child(_marker_rect)
	_track.resized.connect(_layout_window)

	_note = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_note.custom_minimum_size = Vector2(0, 10)
	meter.add_child(_note)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	meter.add_child(row)
	var b1 := UITheme.button("Körük (F)", Vector2(90, 16), 9)
	b1.pressed.connect(_pump)
	row.add_child(b1)
	var b2 := UITheme.button("Vur (Boşluk)", Vector2(100, 16), 9)
	b2.pressed.connect(_strike)
	row.add_child(b2)



func _pixel_track(h: int) -> Control:
	var wrap := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = UITheme.PANEL
	st.border_color = UITheme.PANEL_EDGE_DIM
	st.set_border_width_all(1)
	wrap.add_theme_stylebox_override("panel", st)
	wrap.custom_minimum_size = Vector2(0, h)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.clip_contents = true
	return wrap


func _layout_heat() -> void:
	if _heat_track.size.x <= 2:
		return
	var sweet: Array = _cfg.get("heat_sweet", [0.40, 0.85])
	var lo := float(sweet[0])
	var hi := float(sweet[1])
	var inner := Vector2(_heat_track.size.x - 2, _heat_track.size.y - 2)
	var s: ColorRect = _heat_track.get_node("Sweet")
	s.position = Vector2(1 + lo * inner.x, 1)
	s.size = Vector2((hi - lo) * inner.x, inner.y)
	_heat_fill.position = Vector2(1, 1)
	_heat_fill.size = Vector2(_heat * inner.x, inner.y)


func _layout_window() -> void:
	if _track.size.x <= 2:
		return
	var inner_w := _track.size.x - 2
	var inner_h := _track.size.y - 2
	var window := float(_cfg.get("window", 0.30))
	var w := window * inner_w
	_window_rect.size = Vector2(w, inner_h)
	_window_rect.position = Vector2(1 + (inner_w - w) * 0.5, 1)
	_marker_rect.size = Vector2(3, inner_h)
	_marker_rect.position = Vector2(1 + _marker * inner_w - 1.5, 1)
	_update_trail()


func _update_trail() -> void:
	if _track.size.x <= 2:
		return
	_trail_hist.append(_marker)
	if _trail_hist.size() > _trail_rects.size():
		_trail_hist.pop_front()
	var inner_w := _track.size.x - 2
	for i in range(_trail_rects.size()):
		var tr: ColorRect = _trail_rects[i]
		var idx := i - (_trail_rects.size() - _trail_hist.size())
		if idx < 0:
			tr.color.a = 0.0
			continue
		var m: float = float(_trail_hist[idx])
		var age := 1.0 - float(idx + 1) / float(_trail_hist.size())
		tr.size = Vector2(2, _track.size.y - 4)
		tr.position = Vector2(1 + m * inner_w - 1.0, 2)
		tr.color = Color(0.98, 0.82, 0.35, 0.45 * (1.0 - age))


func _process(delta: float) -> void:
	_js_acc += delta
	if _js_acc >= 0.03:
		_js_acc = 0.0
		_publish_js()
	if _shake_time > 0.0 and _stage:
		_shake_time -= delta
		var k := maxf(_shake_time, 0.0)
		_stage.position = _stage_origin + Vector2(
			roundf(randf_range(-_shake_amp, _shake_amp) * k * 8.0),
			roundf(randf_range(-_shake_amp, _shake_amp) * k * 8.0)
		)
		if _shake_time <= 0.0:
			_stage.position = _stage_origin
	if _hitstop > 0.0:
		_hitstop -= delta
		return
	if _result_timer >= 0.0:
		_result_timer -= delta
		if _result_timer <= 0.0:
			_emit_and_close()
		return
	if not _running or _between_hits:
		return
	var decay := float(_cfg.get("heat_decay", 0.10))
	_heat = clampf(_heat - decay * delta, 0.0, 1.0)
	_bellows_cd = maxf(0.0, _bellows_cd - delta)
	if _ready_left > 0.0:
		_ready_left -= delta
		if _ready_left <= 0.0 and _last_note == "Hazır...":
			_last_note = "Isıyı yeşil bölgeye getir, sonra vur."
			_refresh_all()
		_refresh_meters()
		return
	var period := float(_cfg.get("period", 1.35))
	_marker += _marker_dir * (delta / period)
	if _marker >= 1.0:
		_marker = 1.0
		_marker_dir = -1.0
	elif _marker <= 0.0:
		_marker = 0.0
		_marker_dir = 1.0
	_refresh_meters()


func _input(event: InputEvent) -> void:
	if not _running:
		return
	# Mouse clicks are handled by the Körük/Vur buttons. Treating
	# every left-click as a strike made the bellows button also hammer.
	if event is InputEventMouseButton:
		return
	if event.is_action_pressed("strike"):
		_strike()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("bellows"):
		_pump()
		get_viewport().set_input_as_handled()


func _pump() -> void:
	if not _running or _between_hits or _result_timer >= 0.0 or _hitstop > 0.0:
		return
	if _bellows_cd > 0.0:
		return
	_heat = clampf(_heat + float(_cfg.get("bellows_power", 0.14)), 0.0, 1.0)
	_bellows_cd = 0.15
	AudioManager.play("bellows")
	_refresh_meters()


func _strike() -> void:
	if not _running or _between_hits or _result_timer >= 0.0 or _hitstop > 0.0 or _ready_left > 0.0:
		return
	var window := float(_cfg.get("window", 0.30))
	var sweet: Array = _cfg.get("heat_sweet", [0.40, 0.85])
	var hit := Quality.score_hit(_marker, _heat, window, sweet)
	_scores.append(float(hit["score"]))
	_hit_index += 1
	var raw_note := String(hit["note"])
	_last_note = "%s  (%.0f%%)" % [raw_note, float(hit["score"]) * 100.0]
	_between_hits = true
	_show_judgement(raw_note, float(hit["score"]))
	_refresh_all()
	_swing_and_impact(hit)


func _swing_and_impact(hit: Dictionary) -> void:
	if _hammer != null:
		_hammer.rotation = HAMMER_REST
	var slam := 0.15
	var hold := 0.08 if bool(hit.get("in_sweet", false)) else 0.05
	var tw := create_tween()
	tw.tween_property(_hammer, "rotation", HAMMER_HIT, slam).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_on_impact.bind(hit))
	tw.tween_interval(hold)
	tw.tween_property(_hammer, "rotation", HAMMER_REST, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_on_swing_done)


func _on_impact(hit: Dictionary) -> void:
	if bool(hit.get("in_window", false)):
		AudioManager.play("hammer1" if _hit_index % 2 == 1 else "hammer2")
		FX.shake(3.0 if bool(hit.get("in_sweet", false)) else 1.8, 0.12)
		_shake_amp = 2.6 if bool(hit.get("in_sweet", false)) else 1.6
		_shake_time = 0.18
		FX.sparks(Vector2.ZERO, _fx_host)
		_hitstop = 0.08 if bool(hit.get("in_sweet", false)) else 0.05
		_flash.color = Color(1, 0.9, 0.5, 0.5 if bool(hit.get("in_sweet", false)) else 0.28)
		var tw := create_tween()
		tw.tween_property(_flash, "color:a", 0.0, 0.16)
		_zoom_punch(1.14 if bool(hit.get("in_sweet", false)) else 1.08)
	else:
		AudioManager.play("metal_click")
		FX.shake(1.0, 0.08)
		_zoom_punch(1.04)


func _on_swing_done() -> void:
	if _hit_index >= _hits_needed:
		_finish()
	else:
		get_tree().create_timer(0.08).timeout.connect(_next_hit)


func _zoom_punch(amount: float) -> void:
	# Integer-pixel jolt instead of a scale punch (no fractional scaling).
	var d := 2.0 if amount >= 1.1 else 1.0
	var tw := create_tween()
	tw.tween_property(_stage, "position", _stage_origin + Vector2(0, d), 0.05)
	tw.tween_property(_stage, "position", _stage_origin, 0.12)


func _show_judgement(note: String, score: float) -> void:
	var label := note
	var col := UITheme.CREAM
	if note == "Tam isabet":
		label = "Mükemmel"
		col = UITheme.GOLD
	elif note == "İsabet":
		label = "İyi"
		col = UITheme.GOOD
	elif note == "Erken":
		col = Color("e4a672")
	elif note == "Geç":
		col = Color("f77622")
	elif note == "Soğuk":
		col = Color("0099db")
	elif note == "Fazla kızgın":
		col = UITheme.BAD
	_popup.text = "%s  %.0f%%" % [label, score * 100.0]
	_popup.add_theme_color_override("font_color", col)
	# Start just above the blade / anvil face and rise.
	# Rise just above the blade / hit point — stay clear of "Vuruş n/n".
	_popup.position = Vector2(-40, -32)
	_popup.modulate.a = 1.0
	if _popup_tween:
		_popup_tween.kill()
	_popup_tween = create_tween()
	_popup_tween.tween_property(_popup, "position:y", -42.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_popup_tween.parallel().tween_property(_popup, "modulate:a", 0.0, 0.55).set_delay(0.22)


func _next_hit() -> void:
	_between_hits = false
	_marker = 0.0
	_marker_dir = 1.0
	_ready_left = 0.40
	_last_note = "Hazır..."
	_refresh_all()


func _finish() -> void:
	_running = false
	var result := GameState.finish_forge(recipe_id, _scores)
	_result_box.visible = true
	(_result_box.get_meta("plate") as CanvasItem).visible = true
	# Don't let the last judgement or hit counter sit on the plate.
	_hit_label.visible = false
	_last_note = ""
	_note.text = ""  # keep the row (no layout jump), just empty
	_popup.visible = false
	_popup.modulate.a = 0.0
	if _hammer != null:
		_hammer.visible = false  # keep the rested hammer off the result plate
	if _popup_tween:
		_popup_tween.kill()
	if bool(result.get("wasted", false)):
		_result_box.add_theme_color_override("font_color", UITheme.BAD)
		_result_box.text = "Fire!  (%s)" % Quality.label(String(result.get("quality", "")))
		AudioManager.play("error")
	else:
		_result_box.add_theme_color_override("font_color", UITheme.GOOD)
		_result_box.text = "Tamam: %s  —  %s" % [GameState.recipe_name(recipe_id), Quality.label(String(result.get("quality", "")))]
		AudioManager.play("confirm")
	_result_timer = 1.35
	set_meta("result", result)


func _emit_and_close() -> void:
	_running = false
	_js_closed = true
	if FX.web_hooks_enabled():
		JavaScriptBridge.eval("window._kh=null;")
	var result: Dictionary = get_meta("result", {})
	finished.emit(result)
	queue_free()


func _refresh_all() -> void:
	_title.text = "%s  •  %s" % [GameState.recipe_name(recipe_id), String(_cfg.get("name", "Örs"))]
	_hit_label.text = "Vuruş %d / %d" % [mini(_hit_index + 1, _hits_needed) if _running else _hits_needed, _hits_needed]
	_note.text = _last_note
	_refresh_meters()


func _heat_color(h: float) -> Color:
	if h < 0.25:
		return Color(0.70, 0.70, 0.74).lerp(Color(0.85, 0.28, 0.16), h / 0.25)
	if h < 0.50:
		return Color(0.85, 0.28, 0.16).lerp(Color(1.0, 0.48, 0.12), (h - 0.25) / 0.25)
	if h < 0.80:
		return Color(1.0, 0.48, 0.12).lerp(Color(1.0, 0.86, 0.36), (h - 0.50) / 0.30)
	return Color(1.0, 0.86, 0.36).lerp(Color(1.0, 0.98, 0.90), (h - 0.80) / 0.20)


func _heat_modulate(h: float) -> Color:
	# Keep highlight / fuller / outline readable — don't flatten to a smear.
	var heat := _heat_color(h)
	return Color(0.92, 0.92, 0.94).lerp(heat, 0.62)


func _load_work() -> void:
	var blade_path := "res://assets/game/work_%s_blade.png" % recipe_id
	var hilt_path := "res://assets/game/work_%s_hilt.png" % recipe_id
	if not ResourceLoader.exists(blade_path):
		blade_path = "res://assets/game/work_short_sword_blade.png"
	if not ResourceLoader.exists(hilt_path):
		hilt_path = "res://assets/game/work_short_sword_hilt.png"
	if ResourceLoader.exists(blade_path):
		_blade.texture = load(blade_path)
	if ResourceLoader.exists(hilt_path):
		_hilt.texture = load(hilt_path)


func _refresh_meters() -> void:
	if _blade.texture == null:
		_load_work()
		if _blade.texture and _glow_add:
			_glow_add.texture = _blade.texture
	_blade.modulate = _heat_modulate(_heat)
	var hc := _heat_color(_heat)
	var glow_a := clampf((_heat - 0.18) * 1.35, 0.0, 1.0)
	if _glow:
		_glow.modulate = Color(hc.r, hc.g, hc.b, glow_a * 0.28)
		_glow.scale = Vector2(1.4 + _heat * 0.9, 0.7 + _heat * 0.5)
	if _glow_add:
		_glow_add.modulate = Color(hc.r, hc.g, hc.b, glow_a)
	var sweet: Array = _cfg.get("heat_sweet", [0.40, 0.85])
	var in_sweet := _heat >= float(sweet[0]) and _heat <= float(sweet[1])
	_heat_fill.color = Color("f77622") if in_sweet else Color("5a6988") if _heat < float(sweet[0]) else Color("e43b44")
	_layout_heat()
	_heat_label.text = "%d%%%s" % [int(round(_heat * 100.0)), " • tatlı" if in_sweet else ""]
	_layout_window()


func _publish_js() -> void:
	if not FX.web_hooks_enabled():
		return
	if _js_closed:
		JavaScriptBridge.eval("window._kh=null;")
		return
	var run := 1 if _running else 0
	var btw := 1 if _between_hits else 0
	var hits := int(_cfg.get("hits", 4))
	JavaScriptBridge.eval(
		"window._kh={m:%.4f,r:%.4f,run:%d,btw:%d,res:%.3f,n:%d,hit:%d};"
		% [_marker, _ready_left, run, btw, _result_timer, hits, _hit_index]
	)

