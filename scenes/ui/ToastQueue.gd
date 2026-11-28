extends Panel
## Single-slot toast queue: one pixel panel under the HUD, one message at a time.

var _queue: Array[Dictionary] = []
var _busy: bool = false
var _label: Label
var _tween: Tween

const SHOW_SECS := 2.05
const FADE_SECS := 0.28


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 25
	position = Vector2(36, 30)
	size = Vector2(248, 22)
	visible = false
	clip_contents = true
	var st := StyleBoxFlat.new()
	st.bg_color = UITheme.PANEL
	st.border_color = UITheme.PANEL_EDGE
	st.set_border_width_all(1)
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	add_theme_stylebox_override("panel", st)
	_label = UITheme.label("", 9, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.clip_text = true
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func push(text: String, kind: String = "ok") -> void:
	var t := text.strip_edges()
	if t.is_empty():
		return
	# Drop exact duplicate of the currently shown or last queued item.
	if _busy and _label.text == t:
		return
	if not _queue.is_empty() and String(_queue.back().get("text", "")) == t:
		return
	_queue.append({"text": t, "kind": kind})
	if not _busy:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		_busy = false
		visible = false
		return
	_busy = true
	var item: Dictionary = _queue.pop_front()
	var kind := String(item.get("kind", "ok"))
	_label.text = String(item.get("text", ""))
	var col := UITheme.GOOD
	if kind == "error":
		col = UITheme.BAD
	elif kind == "story":
		col = UITheme.CREAM
	_label.add_theme_color_override("font_color", col)
	_fit_panel()
	modulate.a = 1.0
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(SHOW_SECS + (0.8 if kind == "story" else 0.0))
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECS)
	_tween.tween_callback(_show_next)


func _fit_panel() -> void:
	var font := _label.get_theme_font("font")
	var fs := _label.get_theme_font_size("font_size")
	if font == null:
		font = ThemeDB.fallback_font
		fs = 9
	var max_w := 248.0
	var inner := max_w - 16.0
	var one := font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var wrap := one.x + 16.0 > max_w
	var w := max_w if wrap else clampf(one.x + 16.0, 80.0, max_w)
	var h := 28.0 if wrap else 18.0
	size = Vector2(w, h)
	position = Vector2((320.0 - w) * 0.5, 30.0)
	clip_contents = true
	_label.clip_text = true
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size = Vector2(w - 12, h - 4)
	_label.position = Vector2(6, 2)
