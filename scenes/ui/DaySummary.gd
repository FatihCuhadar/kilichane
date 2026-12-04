extends CanvasLayer
signal closed

func _ready() -> void:
	layer = 50
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UITheme.full_rect(dim)
	var root := Control.new()
	root.theme = UITheme.theme
	UITheme.full_rect(root)
	add_child(root)
	root.add_child(dim)

	var center := CenterContainer.new()
	UITheme.full_rect(center)
	root.add_child(center)

	var panel := Panel.new()
	var has_unlocks: bool = (GameState.day_summary().get("unlocks", []) as Array).size() > 0
	panel.custom_minimum_size = Vector2(260, 172 if has_unlocks else 158)
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = UITheme.PANEL
	pstyle.border_color = UITheme.PANEL_EDGE
	pstyle.set_border_width_all(2)
	pstyle.content_margin_left = 10
	pstyle.content_margin_right = 10
	pstyle.content_margin_top = 8
	pstyle.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	panel.add_child(v)

	var s: Dictionary = GameState.day_summary()
	v.add_child(UITheme.label("Gün %d bitti" % int(s.get("day", 1)), 18, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.label("Satış: %d" % int(s.get("sales", 0)), 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.label("Ciro: +%d altın" % int(s.get("income", 0)), 9, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.label("Gider: −%d altın" % int(s.get("expenses", 0)), 9, UITheme.BAD, HORIZONTAL_ALIGNMENT_CENTER))
	var net := int(s.get("net", 0))
	var net_c := UITheme.GOOD if net >= 0 else UITheme.BAD
	v.add_child(UITheme.label("Net: %s%d" % ["+" if net >= 0 else "", net], 9, net_c, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.label("Ortalama kalite çarpanı: %s" % str(s.get("average", "—")), 9, UITheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.label("İtibar: %d  •  %s" % [GameState.reputation, String(GameState.chapter_data().get("title", "Usta İşareti"))], 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var cost := int(s.get("anvil_cost", -1))
	if cost >= 0:
		var left: int = cost - GameState.gold
		if left > 0:
			v.add_child(UITheme.label("Örs yükseltmesine %d altın kaldı." % left, 9, UITheme.GOLD_DIM, HORIZONTAL_ALIGNMENT_CENTER))
		else:
			v.add_child(UITheme.label("Örs yükseltmesi için altın yeterli!", 9, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER))
	var unlocks: Array = s.get("unlocks", [])
	if unlocks.size() > 0:
		var names: Array = []
		for id in unlocks:
			names.append(GameState.recipe_name(String(id)))
		v.add_child(UITheme.label("Yeni silah: %s" % ", ".join(names), 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	v.add_child(spacer)

	var btn := UITheme.button("Yeni güne başla", Vector2(140, 16), 9)
	btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	btn.offset_left = -70
	btn.offset_right = 70
	btn.offset_top = -24
	btn.offset_bottom = -8
	btn.pressed.connect(_close)
	panel.add_child(btn)
	AudioManager.play("confirm")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("strike"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	AudioManager.play("select")
	closed.emit()
	queue_free()
