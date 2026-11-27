extends CanvasLayer
## Sequential 3–5 hit heat + rhythm forge. Emits finished(result) when done.

signal finished(result: Dictionary)

var recipe_id: String = "short_sword"
var _hits_needed: int = 4
var _hit_index: int = 0
var _scores: Array = []
var _heat: float = 0.22
var _marker: float = 0.0
var _marker_dir: float = 1.0
var _running: bool = false
var _between_hits: bool = false
var _bellows_cd: float = 0.0
var _result_timer: float = -1.0
var _last_note: String = "Isıyı tatlı bölgeye getir, sonra vur."
var _cfg: Dictionary = {}

var _heat_fill: ColorRect
var _marker_rect: ColorRect
var _window_rect: ColorRect
var _track: Control
var _title: Label
var _hit_label: Label
var _note: Label
var _heat_label: Label
var _result_box: Label


func setup(p_recipe_id: String) -> void:
	recipe_id = p_recipe_id
	var rec := GameState.recipe(recipe_id)
	_hits_needed = int(rec.get("hits", 4))
	_cfg = GameState.anvil_config()
	_hit_index = 0
	_scores.clear()
	_heat = 0.22
	_marker = 0.0
	_marker_dir = 1.0
	_running = true
	_between_hits = false
	_result_timer = -1.0


func _ready() -> void:
	_build_ui()
	if _cfg.is_empty():
		setup(recipe_id)
	_refresh_labels()
	_layout_window()


func _build_ui() -> void:
	var root := Control.new()
	root.theme = UITheme.theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(center)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(400, 288)
	center.add_child(panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.09, 0.07, 0.96)
	style.border_color = Color(0.72, 0.55, 0.28)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 18)
	_title.add_theme_color_override("font_color", Color(0.93, 0.78, 0.38))
	v.add_child(_title)

	_hit_label = Label.new()
	_hit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hit_label.add_theme_font_size_override("font_size", 9)
	v.add_child(_hit_label)

	var heat_caption := Label.new()
	heat_caption.text = "Isı  (F / sağ tık: körük)"
	heat_caption.add_theme_font_size_override("font_size", 9)
	heat_caption.add_theme_color_override("font_color", Color(0.75, 0.68, 0.58))
	v.add_child(heat_caption)

	var heat_track := ColorRect.new()
	heat_track.custom_minimum_size = Vector2(0, 18)
	heat_track.color = Color(0.08, 0.07, 0.07)
	v.add_child(heat_track)

	# Sweet zone overlay + fill as children, laid out in _process via sizes.
	heat_track.resized.connect(_layout_heat.bind(heat_track))
	_heat_fill = ColorRect.new()
	_heat_fill.color = Color(0.85, 0.45, 0.15)
	heat_track.add_child(_heat_fill)
	var sweet := ColorRect.new()
	sweet.name = "Sweet"
	sweet.color = Color(0.35, 0.7, 0.3, 0.35)
	heat_track.add_child(sweet)
	# Keep fill above the sweet tint? Draw fill first then sweet on top is ok if translucent.
	heat_track.move_child(sweet, 0)

	_heat_label = Label.new()
	_heat_label.add_theme_font_size_override("font_size", 9)
	v.add_child(_heat_label)

	var rhythm_caption := Label.new()
	rhythm_caption.text = "Vuruş  (Boşluk / sol tık)"
	rhythm_caption.add_theme_font_size_override("font_size", 9)
	rhythm_caption.add_theme_color_override("font_color", Color(0.75, 0.68, 0.58))
	v.add_child(rhythm_caption)

	_track = ColorRect.new()
	_track.custom_minimum_size = Vector2(0, 28)
	_track.color = Color(0.08, 0.07, 0.07)
	v.add_child(_track)
	_track.resized.connect(_layout_window)

	_window_rect = ColorRect.new()
	_window_rect.color = Color(0.28, 0.62, 0.28, 0.7)
	_track.add_child(_window_rect)
	_marker_rect = ColorRect.new()
	_marker_rect.color = Color(0.95, 0.9, 0.7)
	_marker_rect.size = Vector2(4, 28)
	_track.add_child(_marker_rect)

	_note = Label.new()
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_size_override("font_size", 9)
	_note.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	v.add_child(_note)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var b1 := Button.new()
	b1.text = "Körük (F)"
	b1.custom_minimum_size = Vector2(140, 26)
	b1.pressed.connect(_pump)
	row.add_child(b1)
	var b2 := Button.new()
	b2.text = "Vur (Boşluk)"
	b2.custom_minimum_size = Vector2(140, 26)
	b2.pressed.connect(_strike)
	row.add_child(b2)

	var help := Label.new()
	help.text = "Isı tatlı (yeşil) bölgedeyken yeşil pencereye vur. %d vuruş." % _hits_needed
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size", 9)
	help.add_theme_color_override("font_color", Color(0.6, 0.55, 0.48))
	v.add_child(help)

	_result_box = Label.new()
	_result_box.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_box.add_theme_font_size_override("font_size", 18)
	_result_box.visible = false
	v.add_child(_result_box)


func _layout_heat(track: Control) -> void:
	if track.size.x <= 0:
		return
	var sweet: Array = _cfg.get("heat_sweet", [0.55, 0.85])
	var lo := float(sweet[0]) if sweet.size() > 0 else 0.55
	var hi := float(sweet[1]) if sweet.size() > 1 else 0.85
	var s: ColorRect = track.get_node("Sweet")
	s.position = Vector2(lo * track.size.x, 0)
	s.size = Vector2(maxf((hi - lo) * track.size.x, 2), track.size.y)


func _layout_window() -> void:
	if _track == null or _track.size.x <= 0 or _cfg.is_empty():
		return
	var window := float(_cfg.get("window", 0.18))
	var w := window * _track.size.x
	_window_rect.size = Vector2(w, _track.size.y)
	_window_rect.position = Vector2((_track.size.x - w) * 0.5, 0)
	_marker_rect.size = Vector2(4, _track.size.y)


func _process(delta: float) -> void:
	if _result_timer >= 0.0:
		_result_timer -= delta
		if _result_timer <= 0.0:
			_emit_and_close()
		return
	if not _running or _between_hits:
		return
	var decay := float(_cfg.get("heat_decay", 0.14))
	_heat = clampf(_heat - decay * delta, 0.0, 1.0)
	_bellows_cd = maxf(0.0, _bellows_cd - delta)
	var period := float(_cfg.get("period", 1.15))
	# Bounce 0..1 in `period` seconds for a one-way trip.
	_marker += _marker_dir * (delta / period)
	if _marker >= 1.0:
		_marker = 1.0
		_marker_dir = -1.0
	elif _marker <= 0.0:
		_marker = 0.0
		_marker_dir = 1.0
	_refresh_meters()


func _unhandled_input(event: InputEvent) -> void:
	if not _running:
		return
	if event.is_action_pressed("strike"):
		_strike()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("bellows"):
		_pump()
		get_viewport().set_input_as_handled()


func _pump() -> void:
	if not _running or _between_hits or _result_timer >= 0.0:
		return
	if _bellows_cd > 0.0:
		return
	_heat = clampf(_heat + float(_cfg.get("bellows_power", 0.12)), 0.0, 1.0)
	_bellows_cd = 0.16
	AudioManager.play("bellows")
	_refresh_meters()


func _strike() -> void:
	if not _running or _between_hits or _result_timer >= 0.0:
		return
	var window := float(_cfg.get("window", 0.18))
	var sweet: Array = _cfg.get("heat_sweet", [0.55, 0.85])
	var hit := Quality.score_hit(_marker, _heat, window, sweet)
	_scores.append(float(hit["score"]))
	_hit_index += 1
	_last_note = "%s  (%.0f%%)" % [String(hit["note"]), float(hit["score"]) * 100.0]
	if bool(hit["in_window"]):
		AudioManager.play("hammer1" if _hit_index % 2 == 1 else "hammer2")
		FX.shake(3.5 if bool(hit["in_sweet"]) else 2.0, 0.14)
		FX.sparks(Vector2(320, 180))
	else:
		AudioManager.play("metal_click")
		FX.shake(1.2, 0.08)
	_refresh_labels()
	if _hit_index >= _hits_needed:
		_finish()
	else:
		# Brief pause so the player reads the note, then the next pass starts.
		_between_hits = true
		get_tree().create_timer(0.35).timeout.connect(_next_hit)


func _next_hit() -> void:
	_between_hits = false
	_marker = 0.0
	_marker_dir = 1.0


func _finish() -> void:
	_running = false
	var result := GameState.finish_forge(recipe_id, _scores)
	_result_box.visible = true
	if bool(result.get("wasted", false)):
		_result_box.add_theme_color_override("font_color", Color(0.9, 0.35, 0.25))
		_result_box.text = "Fire! Cevher kayboldu. (%s)" % Quality.label(String(result.get("quality", "")))
		AudioManager.play("error")
	else:
		_result_box.add_theme_color_override("font_color", Color(0.7, 0.9, 0.45))
		_result_box.text = "Tamam: %s  —  %s" % [
			GameState.recipe_name(recipe_id),
			Quality.label(String(result.get("quality", "")))
		]
		AudioManager.play("confirm")
	_result_timer = 1.15
	# Stash to emit on close.
	set_meta("result", result)


func _emit_and_close() -> void:
	var result: Dictionary = get_meta("result", {})
	finished.emit(result)
	queue_free()


func _refresh_labels() -> void:
	_title.text = "%s — Dövme  •  %s" % [
		GameState.recipe_name(recipe_id),
		String(_cfg.get("name", "Örs Sv.%d" % GameState.anvil_level))
	]
	_hit_label.text = "Vuruş %d / %d" % [mini(_hit_index + 1, _hits_needed) if _running else _hits_needed, _hits_needed]
	if not _running and _scores.size() >= _hits_needed:
		_hit_label.text = "Vuruş %d / %d" % [_hits_needed, _hits_needed]
	_note.text = _last_note
	_refresh_meters()


func _refresh_meters() -> void:
	if _heat_fill and _heat_fill.get_parent() is Control:
		var track: Control = _heat_fill.get_parent()
		if track.size.x > 0:
			_heat_fill.position = Vector2(0, 0)
			_heat_fill.size = Vector2(_heat * track.size.x, track.size.y)
			var sweet: Array = _cfg.get("heat_sweet", [0.55, 0.85])
			var in_sweet := _heat >= float(sweet[0]) and _heat <= float(sweet[1])
			_heat_fill.color = Color(0.9, 0.55, 0.15) if in_sweet else Color(0.55, 0.45, 0.7) if _heat < float(sweet[0]) else Color(0.9, 0.2, 0.15)
		_layout_heat(track)
	if _heat_label:
		var pct := int(round(_heat * 100.0))
		_heat_label.text = "Isı: %%%d" % pct
	if _marker_rect and _track and _track.size.x > 0:
		_marker_rect.position = Vector2(_marker * _track.size.x - 2.0, 0)
