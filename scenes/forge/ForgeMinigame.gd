extends CanvasLayer
## Full-view close-up forge: glowing blade, rhythm window, hit-stop and sparks.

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
var _last_note: String = "Isıyı yeşil bölgeye getir, sonra vur."
var _cfg: Dictionary = {}
var _hitstop: float = 0.0
var _ready_left: float = 0.40

var _blade: TextureRect
var _heat_fill: ColorRect
var _window_rect: ColorRect
var _marker_rect: ColorRect
var _track: Control
var _title: Label
var _hit_label: Label
var _heat_label: Label
var _note: Label
var _result_box: Label
var _flash: ColorRect
var _fx_host: Node2D
var _panel: Panel
var _shake_time: float = 0.0
var _shake_amp: float = 0.0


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
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.01, 0.90)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UITheme.full_rect(dim)
	add_child(dim)

	_panel = Panel.new()
	_panel.position = Vector2(4, 2)
	_panel.size = Vector2(312, 176)
	_panel.theme = UITheme.theme
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.10, 0.07, 0.05, 0.98)
	pstyle.border_color = Color(0.85, 0.62, 0.28)
	pstyle.set_border_width_all(2)
	pstyle.content_margin_left = 8
	pstyle.content_margin_right = 8
	pstyle.content_margin_top = 5
	pstyle.content_margin_bottom = 5
	_panel.add_theme_stylebox_override("panel", pstyle)
	add_child(_panel)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	v.add_theme_constant_override("separation", 2)
	_panel.add_child(v)

	_title = UITheme.label("", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_title)
	_hit_label = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_hit_label)

	# Blade stage — large glowing close-up
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 52)
	v.add_child(stage)
	_blade = TextureRect.new()
	_blade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_blade.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_blade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_blade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_blade)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.9, 0.5, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_flash)

	var heat_row := HBoxContainer.new()
	v.add_child(heat_row)
	var heat_cap := UITheme.label("Isı  (F: körük)", 9, UITheme.MUTED)
	heat_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heat_row.add_child(heat_cap)
	_heat_label = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	heat_row.add_child(_heat_label)
	var heat_track := _bar_track()
	v.add_child(heat_track)
	_heat_fill = ColorRect.new()
	heat_track.add_child(_heat_fill)
	var sweet := ColorRect.new()
	sweet.name = "Sweet"
	sweet.color = Color(0.30, 0.75, 0.30, 0.40)
	heat_track.add_child(sweet)
	heat_track.move_child(sweet, 0)
	heat_track.resized.connect(_layout_heat.bind(heat_track))

	var rhythm_cap := UITheme.label("Vuruş  (Boşluk)", 9, UITheme.MUTED)
	v.add_child(rhythm_cap)
	_track = _bar_track()
	_track.custom_minimum_size = Vector2(0, 14)
	v.add_child(_track)
	_window_rect = ColorRect.new()
	_window_rect.color = Color(0.28, 0.72, 0.28, 0.75)
	_track.add_child(_window_rect)
	_marker_rect = ColorRect.new()
	_marker_rect.color = Color(0.98, 0.92, 0.65)
	_marker_rect.size = Vector2(3, 14)
	_track.add_child(_marker_rect)
	_track.resized.connect(_layout_window)

	_note = UITheme.label("", 9, Color(0.95, 0.85, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_note)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var b1 := UITheme.button("Körük (F)", Vector2(90, 16), 9)
	b1.pressed.connect(_pump)
	row.add_child(b1)
	var b2 := UITheme.button("Vur (Boşluk)", Vector2(100, 16), 9)
	b2.pressed.connect(_strike)
	row.add_child(b2)

	var rplate := Panel.new()
	rplate.visible = false
	rplate.z_index = 20
	rplate.position = Vector2(40, 34)
	rplate.size = Vector2(232, 22)
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0.06, 0.04, 0.03, 0.92)
	rs.border_color = Color(0.85, 0.62, 0.28)
	rs.set_border_width_all(1)
	rplate.add_theme_stylebox_override("panel", rs)
	_panel.add_child(rplate)
	_result_box = UITheme.label("", 9, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER)
	_result_box.visible = false
	_result_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_box.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rplate.add_child(_result_box)
	_result_box.set_meta("plate", rplate)

	# Sparks must draw above the panel.
	_fx_host = Node2D.new()
	_fx_host.z_index = 80
	add_child(_fx_host)


func _bar_track() -> Control:
	var t := ColorRect.new()
	t.color = Color(0.06, 0.05, 0.04)
	t.custom_minimum_size = Vector2(0, 10)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return t


func _layout_heat(track: Control) -> void:
	if track.size.x <= 0:
		return
	var sweet: Array = _cfg.get("heat_sweet", [0.40, 0.85])
	var lo := float(sweet[0])
	var hi := float(sweet[1])
	var s: ColorRect = track.get_node("Sweet")
	s.position = Vector2(lo * track.size.x, 0)
	s.size = Vector2((hi - lo) * track.size.x, track.size.y)
	_heat_fill.position = Vector2.ZERO
	_heat_fill.size = Vector2(_heat * track.size.x, track.size.y)


func _layout_window() -> void:
	if _track.size.x <= 0:
		return
	var window := float(_cfg.get("window", 0.30))
	var w := window * _track.size.x
	_window_rect.size = Vector2(w, _track.size.y)
	_window_rect.position = Vector2((_track.size.x - w) * 0.5, 0)
	_marker_rect.size = Vector2(3, _track.size.y)
	_marker_rect.position = Vector2(_marker * _track.size.x - 1.5, 0)


func _process(delta: float) -> void:
	if _shake_time > 0.0 and _panel:
		_shake_time -= delta
		var k := maxf(_shake_time, 0.0)
		_panel.position = Vector2(4, 2) + Vector2(
			randf_range(-_shake_amp, _shake_amp) * k * 8.0,
			randf_range(-_shake_amp, _shake_amp) * k * 8.0
		)
		if _shake_time <= 0.0:
			_panel.position = Vector2(4, 2)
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
	_last_note = "%s  (%.0f%%)" % [String(hit["note"]), float(hit["score"]) * 100.0]
	var origin := Vector2(160, 58)
	if bool(hit["in_window"]):
		AudioManager.play("hammer1" if _hit_index % 2 == 1 else "hammer2")
		FX.shake(3.0 if bool(hit["in_sweet"]) else 1.8, 0.12)
		_shake_amp = 2.4 if bool(hit["in_sweet"]) else 1.4
		_shake_time = 0.16
		FX.sparks(origin, _fx_host)
		_hitstop = 0.07 if bool(hit["in_sweet"]) else 0.04
		_flash.color = Color(1, 0.9, 0.5, 0.45 if bool(hit["in_sweet"]) else 0.25)
		var tw := create_tween()
		tw.tween_property(_flash, "color:a", 0.0, 0.16)
	else:
		AudioManager.play("metal_click")
		FX.shake(1.0, 0.08)
	_refresh_all()
	if _hit_index >= _hits_needed:
		_finish()
	else:
		_between_hits = true
		get_tree().create_timer(0.28).timeout.connect(_next_hit)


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
	if bool(result.get("wasted", false)):
		_result_box.add_theme_color_override("font_color", UITheme.BAD)
		_result_box.text = "Fire!  (%s)" % Quality.label(String(result.get("quality", "")))
		AudioManager.play("error")
	else:
		_result_box.add_theme_color_override("font_color", UITheme.GOOD)
		_result_box.text = "Tamam: %s  —  %s" % [GameState.recipe_name(recipe_id), Quality.label(String(result.get("quality", "")))]
		AudioManager.play("confirm")
	_result_timer = 0.95
	set_meta("result", result)


func _emit_and_close() -> void:
	var result: Dictionary = get_meta("result", {})
	finished.emit(result)
	queue_free()


func _refresh_all() -> void:
	_title.text = "%s  •  %s" % [GameState.recipe_name(recipe_id), String(_cfg.get("name", "Örs"))]
	_hit_label.text = "Vuruş %d / %d" % [mini(_hit_index + 1, _hits_needed) if _running else _hits_needed, _hits_needed]
	_note.text = _last_note
	_refresh_meters()


func _refresh_meters() -> void:
	# Blade heat frames 0..4
	var idx := clampi(int(round(_heat * 4.0)), 0, 4)
	var path := "res://assets/game/blade_%d.png" % idx
	if ResourceLoader.exists(path):
		_blade.texture = load(path)
	var sweet: Array = _cfg.get("heat_sweet", [0.40, 0.85])
	var in_sweet := _heat >= float(sweet[0]) and _heat <= float(sweet[1])
	_heat_fill.color = Color(0.95, 0.55, 0.15) if in_sweet else Color(0.50, 0.42, 0.70) if _heat < float(sweet[0]) else Color(0.92, 0.20, 0.14)
	if _heat_fill.get_parent() is Control:
		_layout_heat(_heat_fill.get_parent())
	_heat_label.text = "%d%%%s" % [int(round(_heat * 100.0)), "  •  tatlı" if in_sweet else ""]
	_layout_window()
