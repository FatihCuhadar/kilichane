extends Control
## Centered title on the 320×180 viewport. Full-rect root; no center offsets.

func _ready() -> void:
	theme = UITheme.theme
	UITheme.full_rect(self)
	AudioManager.play_music("peasantry")

	var bg_tex := TextureRect.new()
	bg_tex.texture = load("res://assets/game/shop_bg.png")
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_tex.modulate = Color(0.45, 0.36, 0.30)
	UITheme.full_rect(bg_tex)
	add_child(bg_tex)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.62)
	UITheme.full_rect(dim)
	add_child(dim)

	var center := CenterContainer.new()
	UITheme.full_rect(center)
	add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(280, 0)
	center.add_child(col)

	col.add_child(UITheme.label("KILIÇHANE", 18, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UITheme.label("Demirci dükkânı", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	var hint := UITheme.label(
		"Cevher al, örste döv, savaşçıya sat, örsü yükselt.",
		9, UITheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER
	)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)

	var start := UITheme.button("Başla", Vector2(96, 18), 9)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(_on_start)
	col.add_child(start)
	start.pivot_offset = Vector2(48, 9)
	var tw := create_tween().set_loops()
	tw.tween_property(start, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(start, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

	col.add_child(UITheme.label(
		"Ücretsiz dilim  •  Godot 4.7  •  CC0",
		9, Color(0.5, 0.45, 0.4), HORIZONTAL_ALIGNMENT_CENTER
	))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("strike"):
		_on_start()
		get_viewport().set_input_as_handled()


func _on_start() -> void:
	AudioManager.play("confirm")
	GameState.reset_run()
	get_tree().change_scene_to_file("res://scenes/Shop.tscn")
