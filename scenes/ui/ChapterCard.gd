extends CanvasLayer
## Chapter title card: "BÖLÜM n", title, two short lines and the goal.
signal closed

var chapter: int = 1
var _btn: Button
var _done := false


func _ready() -> void:
	layer = 45
	var root := Control.new()
	root.theme = UITheme.theme
	UITheme.full_rect(root)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.094, 0.078, 0.145, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UITheme.full_rect(dim)
	root.add_child(dim)

	var ending := chapter > GameState.chapter_count()
	var d: Dictionary = GameState.story.get("ending", {}) if ending else GameState.chapter_data(chapter)

	var center := CenterContainer.new()
	UITheme.full_rect(center)
	root.add_child(center)
	var panel := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = UITheme.PANEL
	st.border_color = UITheme.PANEL_EDGE
	st.set_border_width_all(2)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 5
	st.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	panel.add_child(v)
	var kicker := "SON" if ending else "BÖLÜM %d / %d" % [chapter, GameState.chapter_count()]
	v.add_child(UITheme.label(kicker, 9, UITheme.GOLD_DIM, HORIZONTAL_ALIGNMENT_CENTER))
	var title := UITheme.label(String(d.get("title", "")), 18, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_outline_color", Color("3e2731"))
	title.add_theme_constant_override("outline_size", 2)
	v.add_child(title)
	for line in d.get("lines", []):
		var l := UITheme.label(String(line), 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(256, 0)
		v.add_child(l)
	if not ending:
		v.add_child(UITheme.label("Hedef: %s" % String(d.get("goal", "")), 9, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 3)
	v.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	_btn = UITheme.button("Devam", Vector2(64, 16), 9)
	_btn.pressed.connect(_close)
	row.add_child(_btn)
	AudioManager.play("confirm")
	call_deferred("_publish")


func button_center() -> Vector2:
	return _btn.global_position + _btn.size * 0.5 if _btn else Vector2.ZERO


func _publish() -> void:
	if FX.web_hooks_enabled():
		var c := button_center()
		JavaScriptBridge.eval("window._khCard={x:%.1f,y:%.1f,ch:%d};" % [c.x, c.y, chapter])


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("strike"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	if _done:
		return
	_done = true
	if FX.web_hooks_enabled():
		JavaScriptBridge.eval("window._khCard=null;")
	AudioManager.play("select")
	closed.emit()
	queue_free()
