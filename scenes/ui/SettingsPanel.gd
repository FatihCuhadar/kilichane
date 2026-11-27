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

	v.add_child(_vol_row("Müzik", AudioManager.music_vol, func(val: float) -> void:
		AudioManager.set_music_volume(val)
	))
	v.add_child(_vol_row("Efekt", AudioManager.sfx_vol, func(val: float) -> void:
		AudioManager.set_sfx_volume(val)
	))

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


func _vol_row(caption: String, value: float, cb: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var cap := UITheme.label(caption, 9, UITheme.CREAM)
	cap.custom_minimum_size = Vector2(36, 12)
	row.add_child(cap)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = 1
	sl.step = 0.05
	sl.value = value
	sl.custom_minimum_size = Vector2(100, 12)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(cb)
	row.add_child(sl)
	return row


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	AudioManager.play("select")
	queue_free()
