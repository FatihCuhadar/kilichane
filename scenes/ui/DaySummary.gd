extends CanvasLayer
signal closed

func _ready() -> void:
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
	panel.custom_minimum_size = Vector2(360, 250)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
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
		v.add_child(UITheme.label("Yeni tarifler: %s" % ", ".join(names), 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var btn := UITheme.button("Yeni güne başla", Vector2(200, 30))
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_close)
	v.add_child(btn)
	AudioManager.play("confirm")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("strike"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	AudioManager.play("select")
	closed.emit()
	queue_free()
