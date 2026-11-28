extends Node2D
## Title with glowing forge backdrop, Continue / New game / Settings.


func _ready() -> void:
	AudioManager.play_music("peasantry")
	_build_backdrop()
	_build_menu()


func _build_backdrop() -> void:
	var cam := Camera2D.new()
	cam.enabled = true
	cam.position = Vector2(160, 90)
	add_child(cam)
	var world := Node2D.new()
	world.modulate = Color(0.55, 0.46, 0.38)
	add_child(world)
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/game/shop_bg.png")
	bg.centered = false
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(bg)
	if ResourceLoader.exists("res://assets/game/ore_stall.png"):
		var stall := Sprite2D.new()
		stall.texture = load("res://assets/game/ore_stall.png")
		stall.centered = false
		stall.position = Vector2(0, 48)
		stall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		world.add_child(stall)
	var fire := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation("burn")
	frames.set_animation_speed("burn", 7.0)
	frames.set_animation_loop("burn", true)
	for i in range(4):
		var p := "res://assets/game/fire_%d.png" % i
		if ResourceLoader.exists(p):
			frames.add_frame("burn", load(p))
	fire.sprite_frames = frames
	fire.centered = false
	fire.position = Vector2(136, 20)
	fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fire.play("burn")
	world.add_child(fire)
	var anvil := Sprite2D.new()
	anvil.texture = load("res://assets/game/anvil.png")
	anvil.centered = false
	anvil.position = Vector2(148, 52)
	anvil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.add_child(anvil)
	if ResourceLoader.exists("res://assets/fx/light_cookie.png"):
		var cookie: Texture2D = load("res://assets/fx/light_cookie.png")
		var light := PointLight2D.new()
		light.texture = cookie
		light.position = Vector2(152, 48)
		light.color = Color(1.0, 0.62, 0.28)
		light.energy = 0.85
		light.texture_scale = 1.6
		world.add_child(light)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.02, 0.55)
	dim.size = Vector2(320, 180)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	if ResourceLoader.exists("res://assets/game/title_vignette.png"):
		var vig := Sprite2D.new()
		vig.texture = load("res://assets/game/title_vignette.png")
		vig.centered = false
		vig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vig.z_index = 1
		add_child(vig)


func _build_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.theme = UITheme.theme
	UITheme.full_rect(root)
	layer.add_child(root)

	var center := CenterContainer.new()
	UITheme.full_rect(center)
	root.add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size = Vector2(252, 0)
	center.add_child(col)

	col.add_child(_logo_block())

	var panel := PanelContainer.new()
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.07, 0.04, 0.03, 0.94)
	pst.border_color = Color(0.72, 0.55, 0.28)
	pst.set_border_width_all(2)
	pst.content_margin_left = 10
	pst.content_margin_right = 10
	pst.content_margin_top = 8
	pst.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", pst)
	col.add_child(panel)
	var menu := VBoxContainer.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 4)
	panel.add_child(menu)

	var cont := UITheme.button("Devam et", Vector2(120, 18), 9)
	cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cont.disabled = not GameState.has_save()
	# Dimmed gold — same yellow 9-slice, not a grey "broken" button.
	if cont.disabled:
		var dim_s := StyleBoxTexture.new()
		if UITheme._btn_tex:
			dim_s.texture = UITheme._btn_tex
			dim_s.texture_margin_left = 6
			dim_s.texture_margin_right = 6
			dim_s.texture_margin_top = 4
			dim_s.texture_margin_bottom = 4
		dim_s.content_margin_left = 5
		dim_s.content_margin_right = 5
		dim_s.content_margin_top = 2
		dim_s.content_margin_bottom = 2
		dim_s.modulate_color = Color(0.58, 0.48, 0.28, 1)
		cont.add_theme_stylebox_override("disabled", dim_s)
		cont.add_theme_color_override("font_disabled_color", Color(0.32, 0.22, 0.10, 0.95))
		cont.tooltip_text = "Kayıt bulunamadı"
	cont.pressed.connect(_on_continue)
	menu.add_child(cont)

	var neu := UITheme.button("Yeni oyun", Vector2(120, 18), 9)
	neu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	neu.pressed.connect(_on_new)
	menu.add_child(neu)
	neu.pivot_offset = Vector2(60, 9)
	if cont.disabled:
		var tw := create_tween().set_loops()
		tw.tween_property(neu, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(neu, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

	var stg := UITheme.button("Ayarlar", Vector2(120, 18), 9)
	stg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stg.pressed.connect(_on_settings)
	menu.add_child(stg)

	col.add_child(UITheme.label(
		"Ücretsiz dilim  •  Godot 4.7  •  CC0",
		9, Color(0.62, 0.56, 0.48), HORIZONTAL_ALIGNMENT_CENTER
	))



func _logo_block() -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(252, 36)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Soft gold glow behind the title.
	var glow := UITheme.label("KILIÇHANE", 18, Color(1.0, 0.78, 0.28, 0.0), HORIZONTAL_ALIGNMENT_CENTER)
	glow.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	glow.offset_top = 0
	glow.offset_bottom = 24
	glow.add_theme_constant_override("outline_size", 8)
	glow.add_theme_color_override("font_outline_color", Color(0.95, 0.62, 0.18, 0.42))
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(glow)
	var logo := UITheme.label("KILIÇHANE", 18, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	logo.offset_top = 0
	logo.offset_bottom = 24
	logo.add_theme_constant_override("outline_size", 4)
	logo.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02, 1))
	logo.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	logo.add_theme_constant_override("shadow_offset_x", 1)
	logo.add_theme_constant_override("shadow_offset_y", 1)
	logo.add_theme_constant_override("shadow_outline_size", 2)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(logo)
	var sub := UITheme.label("Demirci dükkânı", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = 22
	sub.offset_bottom = 36
	sub.add_theme_constant_override("outline_size", 3)
	sub.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02, 1))
	sub.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	sub.add_theme_constant_override("shadow_offset_x", 1)
	sub.add_theme_constant_override("shadow_offset_y", 1)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(sub)
	return wrap


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("strike"):
		if GameState.has_save():
			_on_continue()
		else:
			_on_new()
		get_viewport().set_input_as_handled()


func _on_continue() -> void:
	if not GameState.has_save():
		AudioManager.play("error")
		return
	AudioManager.play("confirm")
	if GameState.load_game():
		get_tree().change_scene_to_file("res://scenes/Shop.tscn")
	else:
		AudioManager.play("error")


func _on_new() -> void:
	AudioManager.play("confirm")
	GameState.reset_run()
	GameState.delete_save()
	get_tree().change_scene_to_file("res://scenes/Shop.tscn")


func _on_settings() -> void:
	AudioManager.play("select")
	add_child(preload("res://scenes/ui/SettingsPanel.gd").new())
