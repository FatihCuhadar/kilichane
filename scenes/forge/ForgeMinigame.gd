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
var _glow: Sprite2D
var _work: Node2D
var _hammer: Sprite2D
var _badge: Panel
var _badge_label: Label
var _stage_idx: int = 0
var _armed: bool = false
var _dock_play: Array = []
var _done_box: VBoxContainer
var _done_recap: Label
var _done_btn: Button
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
var _result_box: Label
var _flash: ColorRect
var _fx_host: Node2D
var _shake_time: float = 0.0
var _shake_amp: float = 0.0
var _stage_origin := Vector2(160, 70)

# Hand-drawn pixel hammer: 4 frames (rest, mid-swing, impact, rebound), 180x52 px.
# The handle runs off the right of the 320 view, with a glove at the grip.
const HAMMER_FRAME := Vector2i(180, 52)
const HAMMER_POS := Vector2(-17, -50)  # impact frame: head face lands on the blade
const WORK_SIZE := Vector2i(80, 32)    # one work-piece frame (2x2 px art units)
const WORK_POS := Vector2(-6, 2)       # centred on the anvil face
const HEAT_LEVELS := 6
const DARK_OUTLINE := Color("181425")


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
	_glow.position = Vector2(-6, 2)
	_glow.modulate = Color(1.0, 0.4, 0.1, 0.0)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add_mat
	_stage.add_child(_glow)

	# Work-piece: a hand-drawn sheet (4 shape stages x 6 heat levels), 1:1 pixels,
	# lying on the anvil face with its own contact shadow.
	_work = Node2D.new()
	_work.position = WORK_POS
	_stage.add_child(_work)
	_blade = Sprite2D.new()
	_blade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_blade.centered = true
	_blade.hframes = HEAT_LEVELS
	_blade.vframes = 4
	_work.add_child(_blade)

	_hammer = Sprite2D.new()
	_hammer.texture = load("res://assets/game/hammer_sheet.png")
	_hammer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hammer.centered = false
	_hammer.hframes = 4
	_hammer.position = HAMMER_POS
	_hammer.frame = 0
	_stage.add_child(_hammer)

	_fx_host = Node2D.new()
	_fx_host.z_index = 20
	_fx_host.position = Vector2(4, -4)
	_stage.add_child(_fx_host)

	var hud := Control.new()
	hud.theme = UITheme.theme
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.full_rect(hud)
	add_child(hud)

	# Judgement badge: opaque, outlined, in its own spot above the blade's left half
	# (clear of sparks and of the hammer's swing).
	_badge = Panel.new()
	_badge.visible = false
	_badge.position = Vector2(70, 34)
	_badge.size = Vector2(78, 15)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.z_index = 35
	hud.add_child(_badge)
	_badge_label = UITheme.label("", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_badge_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_label.add_theme_color_override("font_outline_color", DARK_OUTLINE)
	_badge_label.add_theme_constant_override("outline_size", 2)
	_badge.add_child(_badge_label)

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

	meter.alignment = BoxContainer.ALIGNMENT_CENTER
	var heat_row := HBoxContainer.new()
	heat_row.add_theme_constant_override("separation", 4)
	meter.add_child(heat_row)
	_dock_play.append(heat_row)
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
	_dock_play.append(rhythm_row)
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
	_dock_play.append(_note)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	meter.add_child(row)
	_dock_play.append(row)
	var b1 := UITheme.button("Körük (F)", Vector2(90, 16), 9)
	b1.pressed.connect(_pump)
	row.add_child(b1)
	var b2 := UITheme.button("Vur (Boşluk)", Vector2(100, 16), 9)
	b2.pressed.connect(_strike)
	row.add_child(b2)

	# Result mode: a recap line and one clear action.
	_done_box = VBoxContainer.new()
	_done_box.visible = false
	_done_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_done_box.add_theme_constant_override("separation", 6)
	_done_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meter.add_child(_done_box)
	_done_recap = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_done_box.add_child(_done_recap)
	var done_row := HBoxContainer.new()
	done_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_done_box.add_child(done_row)
	_done_btn = UITheme.button("Devam (Boşluk)", Vector2(120, 18), 9)
	_done_btn.disabled = true
	_done_btn.pressed.connect(_on_done_pressed)
	done_row.add_child(_done_btn)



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
			_result_timer = -1.0
			_arm_done()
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
	if _armed:
		if event is InputEventKey and event.pressed and not event.echo \
				and (event.is_action_pressed("ui_accept") or event.is_action_pressed("strike")):
			_on_done_pressed()
			get_viewport().set_input_as_handled()
		return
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
	# Hand-drawn 4-frame strike: rest -> mid-swing -> impact -> rebound -> rest.
	_hammer.frame = 0
	var hold := 0.07 if bool(hit.get("in_sweet", false)) else 0.04
	var tw := create_tween()
	tw.tween_callback(_set_hammer.bind(1))
	tw.tween_interval(0.06)
	tw.tween_callback(_set_hammer.bind(2))
	tw.tween_callback(_on_impact.bind(hit))
	tw.tween_interval(hold + 0.05)
	tw.tween_callback(_set_hammer.bind(3))
	tw.tween_interval(0.08)
	tw.tween_callback(_set_hammer.bind(0))
	tw.tween_callback(_on_swing_done)


func _set_hammer(f: int) -> void:
	if _hammer != null:
		_hammer.frame = f


func _on_impact(hit: Dictionary) -> void:
	_stage_idx = _stage_for(_hit_index)
	_refresh_meters()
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
	var edge := UITheme.PANEL_EDGE
	if note == "Tam isabet":
		label = "Mükemmel"
		col = UITheme.GOLD
		edge = UITheme.GOLD
	elif note == "İsabet":
		label = "İyi"
		col = UITheme.GOOD
		edge = UITheme.GOOD
	elif note == "Erken":
		col = Color("e4a672")
	elif note == "Geç":
		col = Color("f77622")
	elif note == "Soğuk":
		col = Color("0099db")
		edge = col
	elif note == "Fazla kızgın":
		col = UITheme.BAD
		edge = UITheme.BAD
	_badge_label.text = "%s  %.0f%%" % [label, score * 100.0]
	_badge_label.add_theme_color_override("font_color", col)
	var st := StyleBoxFlat.new()
	st.bg_color = UITheme.PANEL  # fully opaque
	st.border_color = edge
	st.set_border_width_all(1)
	_badge.add_theme_stylebox_override("panel", st)
	_badge.visible = true


func _next_hit() -> void:
	_between_hits = false
	_marker = 0.0
	_marker_dir = 1.0
	_ready_left = 0.40
	_last_note = "Hazır..."
	_refresh_all()


func _finish() -> void:
	_running = false
	_stage_idx = 3
	var result := GameState.finish_forge(recipe_id, _scores)
	_result_box.visible = true
	(_result_box.get_meta("plate") as CanvasItem).visible = true
	# The plate is the only message now: no hit counter, no note, no badge,
	# and the rhythm / heat meters + Körük / Vur give way to a clear "Devam".
	_hit_label.visible = false
	_last_note = ""
	_badge.visible = false
	_hammer.visible = false
	for n in _dock_play:
		(n as CanvasItem).visible = false
	var parts: Array = []
	for sc in _scores:
		parts.append("%d%%" % int(round(float(sc) * 100.0)))
	_done_recap.text = "Vuruşlar:  " + "   ".join(parts)
	_done_box.visible = true
	if bool(result.get("wasted", false)):
		_result_box.add_theme_color_override("font_color", UITheme.BAD)
		_result_box.text = "Fire!  (%s)" % Quality.label(String(result.get("quality", "")))
		AudioManager.play("error")
	else:
		_result_box.add_theme_color_override("font_color", UITheme.GOOD)
		_result_box.text = "Tamam: %s  —  %s" % [GameState.recipe_name(recipe_id), Quality.label(String(result.get("quality", "")))]
		AudioManager.play("confirm")
	_result_timer = 0.55  # short guard so a mashed Boşluk can't skip the plate
	_done_btn.disabled = true
	_refresh_all()  # title is just "tarif • örs" once _running is false
	# Quench to grey steel in ~0.5 s; a good piece flashes first.
	var q := String(result.get("quality", ""))
	if q == Quality.MUKEMMEL:
		_heat = 1.0
		_flash.color = Color(0.996, 0.906, 0.380, 0.45)
	elif q == Quality.IYI:
		_heat = 0.82
		_flash.color = Color(0.996, 0.682, 0.204, 0.28)
	_refresh_meters()
	var cool := create_tween()
	if q == Quality.MUKEMMEL or q == Quality.IYI:
		cool.tween_property(_flash, "color:a", 0.0, 0.12)
		cool.parallel().tween_method(_cool_to, _heat, 0.0, 0.50)
	else:
		cool.tween_method(_cool_to, _heat, 0.0, 0.50)
	cool.tween_callback(_cool_to.bind(0.0))
	set_meta("result", result)


func _cool_to(v: float) -> void:
	_heat = v
	_refresh_meters()


func _arm_done() -> void:
	_armed = true
	_done_btn.disabled = false


func _on_done_pressed() -> void:
	if _armed:
		_emit_and_close()


func _emit_and_close() -> void:
	_running = false
	_armed = false
	_js_closed = true
	if FX.web_hooks_enabled():
		JavaScriptBridge.eval("window._kh=null;")
	var result: Dictionary = get_meta("result", {})
	finished.emit(result)
	queue_free()


func _refresh_all() -> void:
	# One header line: the hammer's swing area stays clear of a second text row.
	_title.text = "%s  •  %s" % [GameState.recipe_name(recipe_id), String(_cfg.get("name", "Örs"))]
	if _running:
		_title.text += "  •  Vuruş %d / %d" % [mini(_hit_index + 1, _hits_needed), _hits_needed]
	_hit_label.text = ""
	_hit_label.visible = false
	_note.text = _last_note
	_refresh_meters()


func _heat_level(h: float) -> int:
	if h < 0.10:
		return 0
	if h < 0.22:
		return 1
	if h < 0.36:
		return 2
	if h < 0.50:
		return 3
	if h < 0.70:
		return 4
	return 5


func _stage_for(hits_done: int) -> int:
	# raw bar -> rough blade -> blade + guard -> finished piece (on the last hit).
	if hits_done <= 0:
		return 0
	if hits_done >= _hits_needed:
		return 3
	return mini(2, 1 + int(float(hits_done - 1) * 2.0 / float(maxi(_hits_needed - 2, 1))))


func _load_work() -> void:
	var path := "res://assets/game/work_sheet_%s.png" % recipe_id
	if not ResourceLoader.exists(path):
		path = "res://assets/game/work_sheet_short_sword.png"
	_blade.texture = load(path)


func _refresh_meters() -> void:
	if _blade.texture == null:
		_load_work()
	var lvl := _heat_level(_heat)
	_blade.frame = _stage_idx * HEAT_LEVELS + lvl
	var glow_a := clampf((_heat - 0.30) * 1.2, 0.0, 1.0)
	if _glow:
		var gc := Color("f77622")
		_glow.modulate = Color(gc.r, gc.g, gc.b, glow_a * 0.16)
		_glow.scale = Vector2(1.2 + _heat * 0.8, 0.6 + _heat * 0.4)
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
	var hits := _hits_needed
	JavaScriptBridge.eval(
		"window._kh={m:%.4f,r:%.4f,run:%d,btw:%d,res:%.3f,n:%d,hit:%d,fin:%d,arm:%d,st:%d,hf:%d,h:%.3f};"
		% [_marker, _ready_left, run, btw, _result_timer, hits, _hit_index, 1 if _result_box.visible else 0, 1 if _armed else 0, _stage_idx, _hammer.frame, _heat]
	)

