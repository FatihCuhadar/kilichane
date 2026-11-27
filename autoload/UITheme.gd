extends Node
## Pixel theme for the 320×180 viewport. Kenney UI 9-patches + Pixeloid.

var font: FontFile
var theme: Theme
var _btn_tex: Texture2D
var _btn_disabled_tex: Texture2D
var _panel_tex: Texture2D

const GOLD := Color(0.93, 0.78, 0.38)
const GOLD_DIM := Color(0.75, 0.62, 0.32)
const CREAM := Color(0.93, 0.88, 0.78)
const MUTED := Color(0.70, 0.62, 0.52)
const INK := Color(0.12, 0.08, 0.05)
const PANEL := Color(0.14, 0.09, 0.07, 0.94)
const PANEL_EDGE := Color(0.72, 0.55, 0.28)
const GOOD := Color(0.70, 0.90, 0.45)
const BAD := Color(0.95, 0.42, 0.32)
const BG := Color(0.08, 0.05, 0.04)
const DISABLED_INK := Color(0.22, 0.18, 0.14)


func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/PixeloidSans.ttf"):
		font = load("res://assets/fonts/PixeloidSans.ttf")
	if ResourceLoader.exists("res://assets/ui/btn_yellow.png"):
		_btn_tex = load("res://assets/ui/btn_yellow.png")
	if ResourceLoader.exists("res://assets/ui/btn_grey.png"):
		_btn_disabled_tex = load("res://assets/ui/btn_grey.png")
	if ResourceLoader.exists("res://assets/ui/panel.png"):
		_panel_tex = load("res://assets/ui/panel.png")
	theme = Theme.new()
	if font:
		theme.default_font = font
	theme.default_font_size = 9
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_disabled_color", "Button", DISABLED_INK)
	theme.set_stylebox("normal", "Button", _btn_box(_btn_tex, Color(0.90, 0.74, 0.40)))
	theme.set_stylebox("hover", "Button", _btn_box(_btn_tex, Color(0.98, 0.86, 0.52)))
	theme.set_stylebox("pressed", "Button", _btn_box(_btn_tex, Color(0.72, 0.56, 0.24)))
	# Light stone grey — dark text stays readable when disabled.
	theme.set_stylebox("disabled", "Button", _btn_box(_btn_disabled_tex, Color(0.76, 0.72, 0.64)))
	theme.set_stylebox("panel", "Panel", _panel_box())
	theme.set_constant("h_separation", "Button", 4)


func _btn_box(tex: Texture2D, fallback: Color) -> StyleBox:
	if tex:
		var s := StyleBoxTexture.new()
		s.texture = tex
		s.texture_margin_left = 6
		s.texture_margin_right = 6
		s.texture_margin_top = 4
		s.texture_margin_bottom = 4
		s.content_margin_left = 5
		s.content_margin_right = 5
		s.content_margin_top = 2
		s.content_margin_bottom = 2
		return s
	return _flat(fallback, Color(0.25, 0.16, 0.08), 1, 5, 2)


func _panel_box() -> StyleBox:
	if _panel_tex:
		var s := StyleBoxTexture.new()
		s.texture = _panel_tex
		s.texture_margin_left = 8
		s.texture_margin_right = 8
		s.texture_margin_top = 8
		s.texture_margin_bottom = 8
		s.content_margin_left = 6
		s.content_margin_right = 6
		s.content_margin_top = 5
		s.content_margin_bottom = 5
		return s
	return _flat(PANEL, PANEL_EDGE, 2, 6, 4)


func _flat(fill: Color, edge: Color, bw: int, cmx: int, cmy: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(bw)
	s.content_margin_left = cmx
	s.content_margin_right = cmx
	s.content_margin_top = cmy
	s.content_margin_bottom = cmy
	return s


func label(text: String, size: int = 9, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l


func button(text: String, min_size: Vector2 = Vector2(56, 16), font_size: int = 9) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.theme = theme
	if font:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", font_size)
	return b


func icon(path: String) -> TextureRect:
	var t := TextureRect.new()
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = Vector2(10, 10)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return t


func full_rect(node: Control) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH
