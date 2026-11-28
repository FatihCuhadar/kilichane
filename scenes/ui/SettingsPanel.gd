extends CanvasLayer
## Compact volume panel. Close with the button or Escape.


func _ready() -> void:
	layer = 60
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_close()
	)
	add_child(dim)

	var root := Control.new()
	root.theme = UITheme.theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(200, 112)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.10, 0.07, 0.05, 0.97)
	st.border_color = Color(0.85, 0.62, 0.28)
	st.set_border_width_all(2)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", st)
	panel.position = Vector2(60, 34)
	root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	panel.add_child(v)
	v.add_child(UITheme.label("Ayarlar", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	v.add_child(_vol_row("Müzik", func() -> float: return AudioManager.music_vol, AudioManager.set_music_volume))
	v.add_child(_vol_row("Efekt", func() -> float: return AudioManager.sfx_vol, AudioManager.set_sfx_volume))

	var mute := UITheme.button("Sesi kapat" if not AudioManager.is_muted() else "Sesi aç", Vector2(120, 16), 9)
	mute.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mute.pressed.connect(func() -> void:
		AudioManager.toggle_mute()
		mute.text = "Sesi kapat" if not AudioManager.is_muted() else "Sesi aç"
	)
	v.add_child(mute)

	var close := UITheme.button("Kapat", Vector2(80, 16), 9)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close)
	v.add_child(close)


func _vol_row(caption: String, getter: Callable, setter: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var cap := UITheme.label(caption, 9, UITheme.CREAM)
	cap.custom_minimum_size = Vector2(36, 14)
	row.add_child(cap)
	var val := UITheme.label("%d%%" % int(round(float(getter.call()) * 100.0)), 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	val.custom_minimum_size = Vector2(32, 14)
	var minus := UITheme.button("-", Vector2(16, 14), 9)
	var plus := UITheme.button("+", Vector2(16, 14), 9)
	var apply := func(delta: float) -> void:
		setter.call(clampf(float(getter.call()) + delta, 0.0, 1.0))
		val.text = "%d%%" % int(round(float(getter.call()) * 100.0))
	minus.pressed.connect(func() -> void: apply.call(-0.1))
	plus.pressed.connect(func() -> void: apply.call(0.1))
	row.add_child(minus)
	row.add_child(val)
	row.add_child(plus)
	return row


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	AudioManager.play("select")
	queue_free()
