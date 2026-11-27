extends Control
## Simple title screen — starts a fresh shop run.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.05, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.position = Vector2(160, 70)
	col.size = Vector2(320, 240)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	add_child(col)

	var title := Label.new()
	title.text = "KILIÇHANE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.93, 0.78, 0.38))
	col.add_child(title)

	var sub := Label.new()
	sub.text = "Demirci dükkânı"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.85, 0.75, 0.62))
	col.add_child(sub)

	var hint := Label.new()
	hint.text = "Cevher al, örste döv, savaşçıya sat, örsü yükselt."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color(0.7, 0.62, 0.52))
	col.add_child(hint)

	var start := _btn("Başla")
	start.pressed.connect(_on_start)
	col.add_child(start)

	var cred := Label.new()
	cred.text = "Ücretsiz dilim  •  Godot 4.7  •  CC0 asset’ler  •  itch yayını yok"
	cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cred.add_theme_font_size_override("font_size", 9)
	cred.add_theme_color_override("font_color", Color(0.5, 0.45, 0.4))
	col.add_child(cred)


func _btn(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(160, 28)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b


func _on_start() -> void:
	AudioManager.play("confirm")
	GameState.reset_run()
	get_tree().change_scene_to_file("res://scenes/Shop.tscn")
