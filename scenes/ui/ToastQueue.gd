extends Panel
## Single-slot toast queue: one message at a time in a slim strip that replaces the
## goal line (y 13–25), so a toast never covers the hearth, anvil or customers.

var _queue: Array[Dictionary] = []
var _busy: bool = false
var _label: Label
var _tween: Tween

const SHOW_SECS := 2.05
const FADE_SECS := 0.28
const STRIP_Y := 13.0
const STRIP_H := 13.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 25
	position = Vector2(0, STRIP_Y)
	size = Vector2(320, STRIP_H)
	visible = false
	clip_contents = true
	var st := StyleBoxFlat.new()
	st.bg_color = UITheme.PANEL
	st.border_color = UITheme.PANEL_EDGE_DIM
	st.border_width_top = 1
	st.border_width_bottom = 1
	st.content_margin_left = 4
	st.content_margin_right = 4
	st.content_margin_top = 0
	st.content_margin_bottom = 0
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
	# Full-width strip, one line; long messages shrink a pixel rather than wrap.
	size = Vector2(320, STRIP_H)
	position = Vector2(0, STRIP_Y)
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.clip_text = true
	_label.position = Vector2(4, 0)
	_label.size = Vector2(312, STRIP_H)
	var font := _label.get_theme_font("font")
	var fs := 9
	if font != null and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 310.0:
		fs = 8
	_label.add_theme_font_size_override("font_size", fs)
