extends Node
## Shared pixel font, colors and control styles. Apply `theme` on root Controls.

var font: FontFile
var theme: Theme

const GOLD := Color(0.93, 0.78, 0.38)
const GOLD_DIM := Color(0.75, 0.62, 0.32)
const CREAM := Color(0.93, 0.88, 0.78)
const MUTED := Color(0.70, 0.62, 0.52)
const INK := Color(0.10, 0.07, 0.05)
const PANEL := Color(0.14, 0.09, 0.07, 0.94)
const PANEL_EDGE := Color(0.72, 0.55, 0.28)
const GOOD := Color(0.70, 0.90, 0.45)
const BAD := Color(0.95, 0.42, 0.32)
const BG := Color(0.08, 0.05, 0.04)


func _ready() -> void:
	var path := "res://assets/fonts/PixeloidSans.ttf"
	if ResourceLoader.exists(path):
		font = load(path)
	theme = Theme.new()
	if font:
		theme.default_font = font
	theme.default_font_size = 9
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color(0.35, 0.3, 0.25))
	theme.set_stylebox("normal", "Button", _btn(Color(0.85, 0.70, 0.38)))
	theme.set_stylebox("hover", "Button", _btn(Color(0.96, 0.84, 0.50)))
	theme.set_stylebox("pressed", "Button", _btn(Color(0.70, 0.55, 0.22)))
	theme.set_stylebox("disabled", "Button", _btn(Color(0.35, 0.28, 0.20)))
	theme.set_stylebox("panel", "Panel", _panel(PANEL, PANEL_EDGE))
	theme.set_constant("h_separation", "Button", 8)


func _btn(fill: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = Color(0.25, 0.16, 0.08)
	s.set_border_width_all(1)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


func _panel(fill: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(2)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func label(text: String, size: int = 9, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l


func button(text: String, min_size: Vector2 = Vector2(120, 24), font_size: int = 9) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.theme = theme
	if font:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", font_size)
	return b


func full_rect(node: Control) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH
