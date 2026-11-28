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
	world.modulate = Color(0.70, 0.58, 0.48)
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
		light.energy = 1.6
		light.texture_scale = 1.8
		world.add_child(light)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.42)
	dim.size = Vector2(320, 180)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)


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
	col.add_theme_constant_override("separation", 4)
	col.custom_minimum_size = Vector2(240, 0)
	center.add_child(col)

	col.add_child(UITheme.label("KILIÇHANE", 18, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UITheme.label("Demirci dükkânı", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER))

	var cont := UITheme.button("Devam et", Vector2(120, 18), 9)
	cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cont.disabled = not GameState.has_save()
	if cont.disabled:
		cont.modulate = Color(0.45, 0.42, 0.38)
		cont.tooltip_text = "Kayıt bulunamadı"
	cont.pressed.connect(_on_continue)
	col.add_child(cont)

	var neu := UITheme.button("Yeni oyun", Vector2(120, 18), 9)
	neu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	neu.pressed.connect(_on_new)
	col.add_child(neu)
	neu.pivot_offset = Vector2(60, 9)
	if cont.disabled:
		var tw := create_tween().set_loops()
		tw.tween_property(neu, "scale", Vector2(1.06, 1.06), 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(neu, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

	var stg := UITheme.button("Ayarlar", Vector2(120, 18), 9)
	stg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stg.pressed.connect(_on_settings)
	col.add_child(stg)

	col.add_child(UITheme.label(
		"Ücretsiz dilim  •  Godot 4.7  •  CC0",
		9, Color(0.5, 0.45, 0.4), HORIZONTAL_ALIGNMENT_CENTER
	))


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
