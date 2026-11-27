extends Node2D
## Top-down shop with anchored HUD, tutorial, day loop and upgrade juice.

const FORGE_SCENE := preload("res://scenes/forge/ForgeMinigame.tscn")
const DAY_SCENE := preload("res://scenes/ui/DaySummary.tscn")

var _source: OrderSource
var _order: Order
var _forging: bool = false
var _summary_open: bool = false
var _warrior: Sprite2D
var _anvil_spr: Sprite2D
var _fire: AnimatedSprite2D
var _cam: Camera2D
var _bubble: Label
var _hud_gold: Label
var _hud_iron: Label
var _hud_copper: Label
var _hud_stock: Label
var _hud_anvil: Label
var _hud_day: Label
var _log: Label
var _tutorial: Label
var _btn_buy: Button
var _btn_buy_cu: Button
var _btn_buy_coal: Button
var _btn_smelt: Button
var _btn_forge: Button
var _btn_sell: Button
var _btn_upgrade: Button
var _recipe_row: HBoxContainer
var _hud_root: Control
var _stock_spr: Sprite2D


func _ready() -> void:
	_source = LocalOrderSource.new()
	AudioManager.play_music("tavern")
	_build_world()
	_build_hud()
	EventBus.gold_changed.connect(_on_state_refresh)
	EventBus.inventory_changed.connect(_on_state_refresh)
	EventBus.anvil_changed.connect(_on_anvil)
	EventBus.message_sent.connect(_on_message)
	EventBus.tutorial_changed.connect(_on_tutorial)
	EventBus.recipe_unlocked.connect(_on_recipe_unlocked)
	_on_state_refresh()
	_on_tutorial(GameState.tutorial_step)
	await get_tree().create_timer(0.6).timeout
	_arrive_customer()


func _build_world() -> void:
	_cam = Camera2D.new()
	_cam.enabled = true
	_cam.position = Vector2(320, 180)
	add_child(_cam)
	FX.set_camera(_cam)

	var bg := Sprite2D.new()
	bg.texture = load("res://assets/game/shop_bg.png")
	bg.centered = false
	bg.position = Vector2.ZERO
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)

	_fire = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation("burn")
	frames.set_animation_speed("burn", 6.0)
	frames.set_animation_loop("burn", true)
	for i in range(4):
		frames.add_frame("burn", load("res://assets/game/fire_%d.png" % i))
	_fire.sprite_frames = frames
	_fire.centered = false
	_fire.position = Vector2(64, 44)
	_fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fire.play("burn")
	add_child(_fire)

	_anvil_spr = Sprite2D.new()
	_anvil_spr.texture = load("res://assets/game/anvil.png")
	_anvil_spr.centered = false
	_anvil_spr.position = Vector2(100, 80)
	_anvil_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_anvil_spr)

	var smith := Sprite2D.new()
	smith.texture = load("res://assets/game/smith.png")
	smith.centered = false
	smith.position = Vector2(136, 88)
	smith.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	smith.scale = Vector2(1.5, 1.5)
	add_child(smith)

	var merchant := Sprite2D.new()
	merchant.texture = load("res://assets/game/merchant.png")
	merchant.centered = false
	merchant.position = Vector2(88, 208)
	merchant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	merchant.scale = Vector2(1.5, 1.5)
	add_child(merchant)

	_warrior = Sprite2D.new()
	_warrior.texture = load("res://assets/game/warrior.png")
	_warrior.centered = false
	_warrior.position = Vector2(600, 196)
	_warrior.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warrior.scale = Vector2(1.5, 1.5)
	_warrior.visible = false
	add_child(_warrior)

	_stock_spr = Sprite2D.new()
	_stock_spr.texture = load("res://assets/game/sword_short.png")
	_stock_spr.centered = false
	_stock_spr.position = Vector2(400, 168)
	_stock_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stock_spr.visible = false
	add_child(_stock_spr)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud_root = Control.new()
	_hud_root.theme = UITheme.theme
	UITheme.full_rect(_hud_root)
	layer.add_child(_hud_root)

	var top := Panel.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 24
	_hud_root.add_child(top)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	bar.add_theme_constant_override("separation", 12)
	top.add_child(bar)
	_hud_gold = _stat(bar, "Altın")
	_hud_iron = _stat(bar, "Demir")
	_hud_copper = _stat(bar, "Bakır")
	_hud_stock = _stat(bar, "Stok")
	_hud_anvil = _stat(bar, "Örs")
	_hud_day = _stat(bar, "Gün")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var mute := UITheme.button("Ses", Vector2(40, 16), 9)
	mute.pressed.connect(_on_mute)
	bar.add_child(mute)

	var tip_panel := Panel.new()
	tip_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tip_panel.offset_top = 24
	tip_panel.offset_bottom = 48
	var tip_style := StyleBoxFlat.new()
	tip_style.bg_color = Color(0.08, 0.05, 0.04, 0.88)
	tip_style.content_margin_left = 8
	tip_style.content_margin_right = 8
	tip_panel.add_theme_stylebox_override("panel", tip_style)
	_hud_root.add_child(tip_panel)
	_tutorial = UITheme.label("", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_tutorial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_panel.add_child(_tutorial)
	_tutorial.set_meta("panel", tip_panel)

	var bottom := Panel.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_top = -64
	bottom.offset_bottom = 0
	bottom.offset_left = 0
	bottom.offset_right = 0
	_hud_root.add_child(bottom)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	col.add_theme_constant_override("separation", 3)
	bottom.add_child(col)

	_recipe_row = HBoxContainer.new()
	_recipe_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_recipe_row.add_theme_constant_override("separation", 4)
	col.add_child(_recipe_row)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 6)
	col.add_child(actions)
	_btn_buy = UITheme.button("Demir al", Vector2(80, 18), 9)
	_btn_buy.pressed.connect(_on_buy_iron)
	actions.add_child(_btn_buy)
	_btn_buy_cu = UITheme.button("Bakır al", Vector2(80, 18), 9)
	_btn_buy_cu.pressed.connect(_on_buy_copper)
	actions.add_child(_btn_buy_cu)
	_btn_buy_coal = UITheme.button("Kömür al", Vector2(80, 18), 9)
	_btn_buy_coal.pressed.connect(_on_buy_coal)
	actions.add_child(_btn_buy_coal)
	_btn_smelt = UITheme.button("Çelik erit", Vector2(86, 18), 9)
	_btn_smelt.pressed.connect(_on_smelt)
	actions.add_child(_btn_smelt)
	_btn_forge = UITheme.button("Örste döv", Vector2(110, 18), 9)
	_btn_forge.pressed.connect(_on_forge)
	actions.add_child(_btn_forge)
	_btn_sell = UITheme.button("Teslim et", Vector2(84, 18), 9)
	_btn_sell.pressed.connect(_on_sell)
	actions.add_child(_btn_sell)
	_btn_upgrade = UITheme.button("Örsü yükselt", Vector2(110, 18), 9)
	_btn_upgrade.pressed.connect(_on_upgrade)
	actions.add_child(_btn_upgrade)

	_log = UITheme.label("Toptancıdan demir al, örste döv, savaşçıya teslim et.", 9, UITheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(_log)

	var bubble_panel := Panel.new()
	bubble_panel.visible = false
	bubble_panel.size = Vector2(200, 40)
	var bstyle := StyleBoxFlat.new()
	bstyle.bg_color = Color(0.08, 0.05, 0.04, 0.9)
	bstyle.border_color = Color(0.72, 0.55, 0.28)
	bstyle.set_border_width_all(1)
	bstyle.content_margin_left = 6
	bstyle.content_margin_right = 6
	bstyle.content_margin_top = 3
	bstyle.content_margin_bottom = 3
	bubble_panel.add_theme_stylebox_override("panel", bstyle)
	_bubble = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.size = Vector2(188, 34)
	bubble_panel.add_child(_bubble)
	_hud_root.add_child(bubble_panel)
	_bubble.set_meta("panel", bubble_panel)

	# World hotspots in screen space (640x360, camera centered on the room).
	_hud_root.add_child(_hotspot(Rect2(56, 40, 90, 80), "Örs / ocak", _on_forge))
	_hud_root.add_child(_hotspot(Rect2(48, 184, 100, 72), "Toptancı", _on_buy_iron))
	_hud_root.add_child(_hotspot(Rect2(368, 168, 180, 56), "Tezgâh", _on_sell))


func _stat(parent: Control, caption: String) -> Label:
	var val := UITheme.label("%s —" % caption, 9, UITheme.GOLD)
	val.set_meta("caption", caption)
	parent.add_child(val)
	return val


func _hotspot(rect: Rect2, tooltip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tooltip
	b.modulate = Color(1, 1, 1, 0)
	b.pressed.connect(cb)
	return b


func _rebuild_recipes() -> void:
	for c in _recipe_row.get_children():
		c.queue_free()
	for id in GameState.unlocked_ids():
		var rec := GameState.recipe(String(id))
		var b := UITheme.button(String(rec.get("name", id)), Vector2(70, 16), 9)
		if String(id) == GameState.selected_recipe:
			b.modulate = Color(1.15, 1.05, 0.75)
		var captured := String(id)
		b.pressed.connect(func() -> void:
			GameState.select_recipe(captured)
			AudioManager.play("select")
			_on_state_refresh()
		)
		_recipe_row.add_child(b)


func _on_state_refresh(_arg: Variant = null) -> void:
	_hud_gold.text = "Altın %d" % GameState.gold
	_hud_iron.text = "Demir %d" % GameState.iron()
	_hud_copper.text = "Bakır %d" % GameState.copper()
	_hud_stock.text = "Stok %d" % GameState.stock_count()
	if _stock_spr:
		_stock_spr.visible = GameState.stock_count() > 0
	var cfg := GameState.anvil_config()
	_hud_anvil.text = "Örs Sv.%d" % GameState.anvil_level
	_hud_day.text = "Gün %d (%d/%d)" % [GameState.day, GameState.customers_today, GameState.customers_per_day]
	_btn_buy.disabled = _busy() or not GameState.can_buy_iron()
	_btn_buy.text = "Demir (%d)" % GameState.iron_price()
	_btn_buy_cu.visible = GameState.copper_unlocked()
	_btn_buy_cu.disabled = _busy() or not GameState.can_buy("copper")
	_btn_buy_cu.text = "Bakır (%d)" % GameState.material_price("copper")
	_btn_buy_coal.visible = GameState.coal_unlocked()
	_btn_buy_coal.disabled = _busy() or not GameState.can_buy("coal")
	_btn_buy_coal.text = "Kömür (%d)" % GameState.material_price("coal")
	_btn_smelt.visible = GameState.anvil_level >= 3
	_btn_smelt.disabled = _busy() or not GameState.can_smelt_steel()
	var sel := GameState.selected_recipe
	_btn_forge.disabled = _busy() or not GameState.can_forge(sel)
	_btn_forge.text = "Döv: %s" % GameState.recipe_name(sel)
	_btn_sell.disabled = _busy() or _order == null or not GameState.has_item(_order.recipe_id if _order else "")
	var cost := GameState.anvil_upgrade_cost()
	if cost < 0:
		_btn_upgrade.text = "Örs en üstte"
		_btn_upgrade.disabled = true
	else:
		_btn_upgrade.text = "Örs Sv.%d (%d)" % [GameState.anvil_level + 1, cost]
		_btn_upgrade.disabled = _busy() or not GameState.can_upgrade_anvil()
	_rebuild_recipes()
	_refresh_bubble()
	_refresh_anvil_sprite()


func _busy() -> bool:
	return _forging or _summary_open


func _refresh_anvil_sprite() -> void:
	var path := "res://assets/game/anvil.png"
	if GameState.anvil_level >= 3 and ResourceLoader.exists("res://assets/game/anvil_lv3.png"):
		path = "res://assets/game/anvil_lv3.png"
	elif GameState.anvil_level >= 2 and ResourceLoader.exists("res://assets/game/anvil_lv2.png"):
		path = "res://assets/game/anvil_lv2.png"
	_anvil_spr.texture = load(path)


func _on_anvil(level: int) -> void:
	_on_state_refresh()
	FX.flash(Color(1, 0.85, 0.4, 0.4), 0.28)
	FX.shake(6.0, 0.3)
	FX.popup("ÖRS SV.%d!" % level, Vector2(280, 120), UITheme.GOLD)


func _on_recipe_unlocked(id: String) -> void:
	FX.popup("Açıldı: %s" % GameState.recipe_name(id), Vector2(280, 140), UITheme.GOOD)


func _on_tutorial(step: int) -> void:
	var texts := {
		0: "1. Toptancıdan 2 demir al (her biri 5 altın).",
		1: "2. Örste Kısa Kılıç döv. Körükle ısıyı yeşil bölgeye getir, sonra vur.",
		2: "Isı tatlı bölgedeyken yeşil pencerede Boşluk veya sol tık ile vur.",
		3: "3. Kılıç hazır. Sağdaki savaşçıya teslim et.",
		4: "Kazancını örs yükseltmesine biriktir — yeni tarifler açılacak.",
	}
	var tip_panel: Panel = _tutorial.get_meta("panel") if _tutorial.has_meta("panel") else null
	if step >= GameState.TUTORIAL_DONE:
		_tutorial.text = ""
		if tip_panel:
			tip_panel.visible = false
	else:
		if tip_panel:
			tip_panel.visible = true
		_tutorial.text = String(texts.get(step, ""))


func _on_message(text: String, kind: String) -> void:
	_log.text = text
	_log.add_theme_color_override("font_color", UITheme.BAD if kind == "error" else UITheme.GOOD)


func _on_mute() -> void:
	var muted := AudioManager.toggle_mute()
	EventBus.message_sent.emit("Ses kapalı." if muted else "Ses açık.", "ok")


func _on_buy_iron() -> void:
	if _busy():
		return
	if GameState.buy_iron():
		AudioManager.play("coins2")
		FX.popup("−%d" % GameState.iron_price(), Vector2(80, 200), UITheme.BAD)
	else:
		AudioManager.play("error")


func _on_buy_copper() -> void:
	if _busy():
		return
	if GameState.buy_material("copper"):
		AudioManager.play("coins2")
	else:
		AudioManager.play("error")


func _on_buy_coal() -> void:
	if _busy():
		return
	if GameState.buy_material("coal"):
		AudioManager.play("coins2")
	else:
		AudioManager.play("error")


func _on_smelt() -> void:
	if _busy():
		return
	if GameState.smelt_steel():
		AudioManager.play("confirm")
		FX.popup("Çelik!", Vector2(120, 90), UITheme.GOLD)
	else:
		AudioManager.play("error")


func _on_forge() -> void:
	if _busy():
		return
	var id := GameState.selected_recipe
	if not GameState.can_forge(id):
		EventBus.message_sent.emit("%s için malzeme yetmiyor." % GameState.recipe_name(id), "error")
		AudioManager.play("error")
		return
	if not GameState.consume_for_forge(id):
		return
	_forging = true
	_on_state_refresh()
	GameState.advance_tutorial(2)
	EventBus.forge_started.emit(id)
	var forge: CanvasLayer = FORGE_SCENE.instantiate()
	if forge.has_method("setup"):
		forge.setup(id)
	forge.finished.connect(_on_forge_finished)
	add_child(forge)


func _on_forge_finished(_result: Dictionary) -> void:
	_forging = false
	_on_state_refresh()


func _on_sell() -> void:
	if _busy() or _order == null:
		return
	var result := GameState.sell_item(_order)
	if bool(result.get("ok", false)):
		AudioManager.play("coins")
		FX.popup("+%d" % int(result.get("gold", 0)), Vector2(400, 160), UITheme.GOOD)
		FX.shake(2.0, 0.12)
		var day_done := bool(result.get("day_done", false))
		await _depart_customer()
		if day_done:
			_open_summary()
		else:
			await get_tree().create_timer(0.45).timeout
			_arrive_customer()
	else:
		AudioManager.play("error")


func _on_upgrade() -> void:
	if _busy():
		return
	if GameState.upgrade_anvil():
		AudioManager.play("confirm")
	else:
		AudioManager.play("error")


func _arrive_customer() -> void:
	if _order != null or _summary_open:
		return
	if not _source.has_pending():
		return
	_order = _source.next_order()
	if _order == null:
		return
	_warrior.visible = true
	_warrior.position = Vector2(600, 196)
	AudioManager.play("door_open")
	var tw := create_tween()
	tw.tween_property(_warrior, "position", Vector2(416, 184), 0.7).set_trans(Tween.TRANS_SINE)
	tw.finished.connect(_refresh_bubble)
	EventBus.order_changed.emit()
	EventBus.message_sent.emit(_order.request_label(GameState.recipe_name(_order.recipe_id)), "ok")
	_on_state_refresh()


func _depart_customer() -> void:
	_bubble.visible = false
	var panel: Panel = _bubble.get_meta("panel") if _bubble.has_meta("panel") else null
	if panel:
		panel.visible = false
	_order = null
	EventBus.order_changed.emit()
	_on_state_refresh()
	var tw := create_tween()
	tw.tween_property(_warrior, "position", Vector2(620, 196), 0.55).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_warrior.visible = false
	AudioManager.play("door_close")


func _open_summary() -> void:
	_summary_open = true
	_on_state_refresh()
	var popup: CanvasLayer = DAY_SCENE.instantiate()
	popup.closed.connect(_on_summary_closed)
	add_child(popup)


func _on_summary_closed() -> void:
	_summary_open = false
	GameState.start_next_day()
	_on_state_refresh()
	await get_tree().create_timer(0.4).timeout
	_arrive_customer()


func _refresh_bubble() -> void:
	var panel: Panel = _bubble.get_meta("panel") if _bubble.has_meta("panel") else null
	if _order == null:
		if panel:
			panel.visible = false
		else:
			_bubble.visible = false
		return
	_bubble.text = _order.request_label(GameState.recipe_name(_order.recipe_id))
	_bubble.visible = true
	_bubble.autowrap_mode = TextServer.AUTOWRAP_OFF
	if panel:
		panel.visible = true
		var sz := _bubble.get_minimum_size()
		panel.size = Vector2(maxf(sz.x + 14, 80), maxf(sz.y + 10, 18))
		panel.position = Vector2(_warrior.position.x - panel.size.x * 0.35, _warrior.position.y - panel.size.y - 8)
		_bubble.position = Vector2(6, 4)
		_bubble.size = Vector2(panel.size.x - 12, panel.size.y - 6)
	else:
		_bubble.visible = true
		_bubble.position = Vector2(_warrior.position.x - 70, _warrior.position.y - 30)


func _unhandled_input(event: InputEvent) -> void:
	if _busy():
		return
	if event.is_action_pressed("ui_accept"):
		if _order and GameState.has_item(_order.recipe_id):
			_on_sell()
		elif GameState.can_forge(GameState.selected_recipe):
			_on_forge()
		get_viewport().set_input_as_handled()
