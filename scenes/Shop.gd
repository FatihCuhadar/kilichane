extends Node2D
## Cozy 320×180 forge shop: zones, lights, walking characters, HUD.

const FORGE_SCENE := preload("res://scenes/forge/ForgeMinigame.tscn")
const DAY_SCENE := preload("res://scenes/ui/DaySummary.tscn")
const WalkerScr := preload("res://scenes/actors/Walker.gd")

const FIRE_POS := Vector2(136, 20)
const ANVIL_POS := Vector2(148, 52)
const SMITH_ANVIL := Vector2(180, 68)
const SMITH_COUNTER := Vector2(150, 96)
const MERCHANT_POS := Vector2(36, 86)
const DOOR_POS := Vector2(292, 120)
const CUST_COUNTER := Vector2(176, 128)
const DISPLAY := [Vector2(258, 40), Vector2(274, 40), Vector2(258, 52), Vector2(274, 52)]

var _source: OrderSource
var _order: Order
var _forging: bool = false
var _summary_open: bool = false
var _world: Node2D
var _cam: Camera2D
var _anvil_spr: Sprite2D
var _anvil_fx: CPUParticles2D
var _fire: AnimatedSprite2D
var _smith: Node2D
var _merchant: Node2D
var _customer: Node2D
var _display: Array = []
var _bubble: Label
var _hud_root: Control
var _hud_gold: Label
var _hud_iron: Label
var _hud_copper: Label
var _hud_stock: Label
var _hud_anvil: Label
var _hud_day: Label
var _tutorial: Label
var _tooltip: Label
var _btn_buy: Button
var _btn_buy_cu: Button
var _btn_buy_coal: Button
var _btn_smelt: Button
var _btn_forge: Button
var _btn_sell: Button
var _btn_upgrade: Button
var _recipe_row: HBoxContainer
var _recipe_icon: TextureRect
var _recipe_name: Label
var _btn_recipe_prev: Button
var _btn_recipe_next: Button
var _bubble_tail: TextureRect
var _toast: Label
var _happy: Texture2D
var _angry: Texture2D


func _ready() -> void:
	_source = LocalOrderSource.new()
	_happy = load("res://assets/game/emote_happy.png")
	_angry = load("res://assets/game/emote_angry.png")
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
	if not GameState.has_save():
		GameState.save_game()
	await get_tree().create_timer(0.5).timeout
	_arrive_customer()


func _spr(path: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world.add_child(s)
	return s


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D


func _build_world() -> void:
	_cam = Camera2D.new()
	_cam.enabled = true
	_cam.position = Vector2(160, 90)
	add_child(_cam)
	FX.set_camera(_cam)

	_world = Node2D.new()
	_world.modulate = Color(0.88, 0.76, 0.64)
	add_child(_world)

	_spr("res://assets/game/shop_bg.png", Vector2.ZERO)
	if ResourceLoader.exists("res://assets/game/ore_stall.png"):
		_spr("res://assets/game/ore_stall.png", Vector2(0, 48))

	# Lights (warm forge pool + soft door fill).
	if ResourceLoader.exists("res://assets/fx/light_cookie.png"):
		var cookie: Texture2D = load("res://assets/fx/light_cookie.png")
		var forge_l := PointLight2D.new()
		forge_l.texture = cookie
		forge_l.position = Vector2(152, 48)
		forge_l.color = Color(1.0, 0.62, 0.28)
		forge_l.energy = 1.35
		forge_l.texture_scale = 1.6
		_world.add_child(forge_l)
		var door_l := PointLight2D.new()
		door_l.texture = cookie
		door_l.position = Vector2(280, 126)
		door_l.color = Color(0.95, 0.85, 0.65)
		door_l.energy = 0.55
		door_l.texture_scale = 0.9
		_world.add_child(door_l)

	_fire = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation("burn")
	frames.set_animation_speed("burn", 7.0)
	frames.set_animation_loop("burn", true)
	for i in range(4):
		frames.add_frame("burn", load("res://assets/game/fire_%d.png" % i))
	_fire.sprite_frames = frames
	_fire.centered = false
	_fire.position = FIRE_POS
	_fire.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fire.play("burn")
	_world.add_child(_fire)

	_anvil_spr = _spr("res://assets/game/anvil.png", ANVIL_POS)

	_smith = WalkerScr.new()
	var ham: Array = []
	if ResourceLoader.exists("res://assets/game/anim/smith_hammer0.png"):
		ham = [
			_tex("res://assets/game/anim/smith_hammer0.png"),
			_tex("res://assets/game/anim/smith_hammer1.png"),
		]
	_smith.setup(
		_tex("res://assets/game/anim/smith_idle.png"),
		[_tex("res://assets/game/anim/smith_walk0.png"), _tex("res://assets/game/anim/smith_walk1.png")],
		ham
	)
	_smith.position = SMITH_ANVIL
	_world.add_child(_smith)

	_merchant = WalkerScr.new()
	_merchant.setup(
		_tex("res://assets/game/anim/merchant_0.png"),
		[_tex("res://assets/game/anim/merchant_0.png"), _tex("res://assets/game/anim/merchant_1.png")]
	)
	_merchant.position = MERCHANT_POS
	_world.add_child(_merchant)

	_customer = WalkerScr.new()
	_customer.setup(
		_tex("res://assets/game/anim/warrior_0.png"),
		[_tex("res://assets/game/anim/warrior_0.png"), _tex("res://assets/game/anim/warrior_1.png")]
	)
	_customer.position = DOOR_POS
	_customer.visible = false
	_world.add_child(_customer)

	for i in range(DISPLAY.size()):
		var d := Sprite2D.new()
		d.centered = false
		d.position = DISPLAY[i]
		d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		d.visible = false
		_world.add_child(d)
		_display.append(d)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud_root = Control.new()
	_hud_root.theme = UITheme.theme
	UITheme.full_rect(_hud_root)
	layer.add_child(_hud_root)

	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.10, 0.07, 0.05, 0.96)
	bar_style.border_color = Color(0.45, 0.32, 0.16)
	bar_style.border_width_bottom = 1
	var top := Panel.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 16
	top.add_theme_stylebox_override("panel", bar_style)
	_hud_root.add_child(top)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	bar.add_theme_constant_override("separation", 2)
	top.add_child(bar)

	bar.add_child(UITheme.icon("res://assets/ui/icon_gold.png"))
	_hud_gold = _stat(bar, "")
	bar.add_child(UITheme.icon("res://assets/ui/icon_iron.png"))
	_hud_iron = _stat(bar, "")
	bar.add_child(UITheme.icon("res://assets/ui/icon_copper.png"))
	_hud_copper = _stat(bar, "")
	bar.add_child(UITheme.icon("res://assets/ui/icon_sep.png"))
	bar.add_child(UITheme.icon("res://assets/ui/icon_stock.png"))
	_hud_stock = _stat(bar, "")
	bar.add_child(UITheme.icon("res://assets/ui/icon_anvil.png"))
	_hud_anvil = _stat(bar, "")
	bar.add_child(UITheme.icon("res://assets/ui/icon_day.png"))
	_hud_day = _stat(bar, "")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var settings_btn := UITheme.button("Ses", Vector2(28, 12), 9)
	settings_btn.pressed.connect(_on_settings)
	bar.add_child(settings_btn)

	# Compact tutorial plate — not full-width, so the wall stays visible at the sides.
	var tip := Panel.new()
	var tip_style := StyleBoxFlat.new()
	tip_style.bg_color = Color(0.08, 0.05, 0.04, 0.94)
	tip_style.border_color = Color(0.85, 0.62, 0.28)
	tip_style.set_border_width_all(1)
	tip_style.content_margin_left = 6
	tip_style.content_margin_right = 6
	tip_style.content_margin_top = 2
	tip_style.content_margin_bottom = 2
	tip.add_theme_stylebox_override("panel", tip_style)
	tip.position = Vector2(40, 18)
	tip.size = Vector2(240, 14)
	_hud_root.add_child(tip)
	_tutorial = UITheme.label("", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_tutorial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tutorial.autowrap_mode = TextServer.AUTOWRAP_OFF
	tip.add_child(_tutorial)
	_tutorial.set_meta("panel", tip)

	# Bottom dock 42px: paged recipe picker + action row, with padding.
	var bot_style := StyleBoxFlat.new()
	bot_style.bg_color = Color(0.10, 0.07, 0.05, 0.96)
	bot_style.border_color = Color(0.45, 0.32, 0.16)
	bot_style.border_width_top = 1
	var bottom := Panel.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.anchor_top = 1.0
	bottom.offset_top = -42
	bottom.offset_bottom = 0
	bottom.add_theme_stylebox_override("panel", bot_style)
	_hud_root.add_child(bottom)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	col.add_theme_constant_override("separation", 3)
	bottom.add_child(col)

	_recipe_row = HBoxContainer.new()
	_recipe_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_recipe_row.add_theme_constant_override("separation", 3)
	col.add_child(_recipe_row)
	_btn_recipe_prev = UITheme.button("<", Vector2(16, 12), 9)
	_btn_recipe_prev.pressed.connect(func() -> void: _cycle_recipe(-1))
	_recipe_row.add_child(_btn_recipe_prev)
	_recipe_icon = UITheme.icon("")
	_recipe_icon.custom_minimum_size = Vector2(14, 14)
	_recipe_row.add_child(_recipe_icon)
	_recipe_name = UITheme.label("Kısa Kılıç", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_recipe_name.custom_minimum_size = Vector2(90, 12)
	_recipe_name.mouse_filter = Control.MOUSE_FILTER_STOP
	_recipe_row.add_child(_recipe_name)
	_btn_recipe_next = UITheme.button(">", Vector2(16, 12), 9)
	_btn_recipe_next.pressed.connect(func() -> void: _cycle_recipe(1))
	_recipe_row.add_child(_btn_recipe_next)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 3)
	col.add_child(actions)
	_btn_buy = UITheme.button("Demir", Vector2(44, 16), 9)
	_btn_buy.pressed.connect(_on_buy_iron)
	_hook_tip(_btn_buy, "Demir cevheri satın al.")
	actions.add_child(_btn_buy)
	_btn_buy_cu = UITheme.button("Bakır", Vector2(44, 16), 9)
	_btn_buy_cu.pressed.connect(_on_buy_copper)
	_hook_tip(_btn_buy_cu, "Bakır cevheri satın al.")
	actions.add_child(_btn_buy_cu)
	_btn_buy_coal = UITheme.button("Kömür", Vector2(44, 16), 9)
	_btn_buy_coal.pressed.connect(_on_buy_coal)
	actions.add_child(_btn_buy_coal)
	_btn_smelt = UITheme.button("Çelik", Vector2(44, 16), 9)
	_btn_smelt.pressed.connect(_on_smelt)
	actions.add_child(_btn_smelt)
	_btn_forge = UITheme.button("Döv", Vector2(48, 16), 9)
	_btn_forge.pressed.connect(_on_forge)
	actions.add_child(_btn_forge)
	_btn_sell = UITheme.button("Teslim", Vector2(48, 16), 9)
	_btn_sell.pressed.connect(_on_sell)
	actions.add_child(_btn_sell)
	_btn_upgrade = UITheme.button("Örs", Vector2(52, 16), 9)
	_btn_upgrade.pressed.connect(_on_upgrade)
	actions.add_child(_btn_upgrade)

	_toast = UITheme.label("", 9, UITheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.position = Vector2(20, 34)
	_toast.size = Vector2(280, 12)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_toast)

	_tooltip = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	var tip_bg := Panel.new()
	tip_bg.visible = false
	tip_bg.z_index = 20
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0.08, 0.05, 0.04, 0.95)
	ts.border_color = Color(0.72, 0.55, 0.28)
	ts.set_border_width_all(1)
	ts.content_margin_left = 4
	ts.content_margin_right = 4
	ts.content_margin_top = 2
	ts.content_margin_bottom = 2
	tip_bg.add_theme_stylebox_override("panel", ts)
	_tooltip.set_meta("panel", tip_bg)
	tip_bg.add_child(_tooltip)
	_hud_root.add_child(tip_bg)

	var bubble_panel := Panel.new()
	bubble_panel.visible = false
	var bstyle := StyleBoxTexture.new()
	if ResourceLoader.exists("res://assets/ui/bubble.png"):
		bstyle.texture = load("res://assets/ui/bubble.png")
		bstyle.texture_margin_left = 5
		bstyle.texture_margin_right = 5
		bstyle.texture_margin_top = 5
		bstyle.texture_margin_bottom = 5
	else:
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color(0.08, 0.05, 0.04, 0.94)
		fb.border_color = Color(0.85, 0.62, 0.28)
		fb.set_border_width_all(1)
		bubble_panel.add_theme_stylebox_override("panel", fb)
	if bstyle.texture:
		bubble_panel.add_theme_stylebox_override("panel", bstyle)
	_bubble = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_bubble.autowrap_mode = TextServer.AUTOWRAP_OFF
	bubble_panel.add_child(_bubble)
	_hud_root.add_child(bubble_panel)
	_bubble.set_meta("panel", bubble_panel)
	_bubble_tail = TextureRect.new()
	_bubble_tail.visible = false
	if ResourceLoader.exists("res://assets/ui/bubble_tail.png"):
		_bubble_tail.texture = load("res://assets/ui/bubble_tail.png")
	_bubble_tail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bubble_tail.size = Vector2(11, 7)
	_hud_root.add_child(_bubble_tail)

	_hud_root.add_child(_hotspot(Rect2(128, 16, 80, 80), "Örste döv", _on_forge))
	_hud_root.add_child(_hotspot(Rect2(2, 48, 86, 80), "Cevher toptancısı", _on_buy_iron))
	_hud_root.add_child(_hotspot(Rect2(64, 108, 176, 28), "Tezgâh / teslim", _on_sell))


func _stat(parent: Control, caption: String) -> Label:
	var val := UITheme.label("0" if caption == "" else "%s 0" % caption, 9, UITheme.GOLD)
	val.set_meta("caption", caption)
	parent.add_child(val)
	return val


func _hook_tip(btn: Control, text: String) -> void:
	btn.set_meta("tip", text)
	if not bool(btn.get_meta("tip_hooked", false)):
		btn.set_meta("tip_hooked", true)
		btn.mouse_entered.connect(_on_btn_hover.bind(btn))
		btn.mouse_exited.connect(_hide_tip)


func _on_btn_hover(btn: Control) -> void:
	_show_tip(String(btn.get_meta("tip", "")), btn)


func _show_tip(text: String, around: Control) -> void:
	var panel: Panel = _tooltip.get_meta("panel")
	_tooltip.text = text
	_tooltip.visible = true
	panel.visible = true
	var sz := _tooltip.get_minimum_size()
	panel.size = Vector2(maxf(sz.x + 8, 40), maxf(sz.y + 4, 12))
	_tooltip.position = Vector2(4, 2)
	_tooltip.size = Vector2(panel.size.x - 8, panel.size.y - 4)
	var gp := around.get_global_rect()
	var ty := gp.position.y - panel.size.y - 3
	# Keep tooltips out of the bottom HUD (y 150–180) and the top bar.
	if gp.position.y >= 140.0:
		ty = minf(ty, 148.0 - panel.size.y)
	panel.position = Vector2(clampf(gp.position.x, 2, 320 - panel.size.x - 2), clampf(ty, 28, 136))


func _hide_tip() -> void:
	_tooltip.visible = false
	(_tooltip.get_meta("panel") as Panel).visible = false


func _hotspot(rect: Rect2, tip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.flat = true
	b.modulate = Color(1, 1, 1, 0)
	b.tooltip_text = tip
	b.pressed.connect(cb)
	return b


func _busy() -> bool:
	return _forging or _summary_open


func _on_state_refresh(_arg: Variant = null) -> void:
	_hud_gold.text = str(GameState.gold)
	_hud_iron.text = str(GameState.iron())
	_hud_copper.text = str(GameState.copper())
	_hud_stock.text = str(GameState.stock_count())
	_hud_anvil.text = str(GameState.anvil_level)
	_hud_day.text = "%d (%d/%d)" % [GameState.day, GameState.customers_today, GameState.customers_per_day]
	_btn_buy.disabled = _busy() or not GameState.can_buy_iron()
	_btn_buy.text = "Demir %d" % GameState.iron_price()
	_btn_buy_cu.visible = GameState.copper_unlocked()
	_btn_buy_cu.disabled = _busy() or not GameState.can_buy("copper")
	_btn_buy_cu.text = "Bakır %d" % GameState.material_price("copper")
	_btn_buy_coal.visible = GameState.coal_unlocked()
	_btn_buy_coal.disabled = _busy() or not GameState.can_buy("coal")
	_btn_buy_coal.text = "Kömür %d" % GameState.material_price("coal")
	_btn_smelt.visible = GameState.anvil_level >= 3
	_btn_smelt.disabled = _busy() or not GameState.can_smelt_steel()
	var sel := GameState.selected_recipe
	_btn_forge.disabled = _busy() or not GameState.can_forge(sel)
	_btn_forge.text = "Döv"
	_btn_forge.set_meta("tip", _recipe_tip(sel))
	_btn_sell.disabled = _busy() or _order == null or not GameState.has_item(_order.recipe_id if _order else "")
	var cost := GameState.anvil_upgrade_cost()
	if cost < 0:
		_btn_upgrade.text = "Örs max"
		_btn_upgrade.disabled = true
	else:
		_btn_upgrade.text = "Örs %d" % cost
		_btn_upgrade.disabled = _busy() or not GameState.can_upgrade_anvil()
	_btn_upgrade.set_meta("tip", "Örsü Sv.%d yap (%d altın)." % [GameState.anvil_level + 1, cost] if cost >= 0 else "Örs en üst seviyede.")
	_rebuild_recipes()
	_refresh_display()
	_refresh_anvil_sprite()
	_refresh_bubble()


func _recipe_tip(id: String) -> String:
	var rec := GameState.recipe(id)
	var bits: PackedStringArray = []
	var inputs: Dictionary = rec.get("inputs", {})
	for k in inputs.keys():
		var names := {"iron": "Demir", "copper": "Bakır", "coal": "Kömür", "steel": "Çelik"}
		bits.append("%d %s" % [int(inputs[k]), String(names.get(k, k))])
	return "%s: %s. Taban %d altın." % [GameState.recipe_name(id), " + ".join(bits), int(rec.get("base_price", 0))]


func _cycle_recipe(dir: int) -> void:
	var ids: Array = GameState.unlocked_ids()
	if ids.is_empty():
		return
	var i := ids.find(GameState.selected_recipe)
	if i < 0:
		i = 0
	i = (i + dir + ids.size()) % ids.size()
	GameState.select_recipe(String(ids[i]))
	_on_state_refresh()


func _rebuild_recipes() -> void:
	var id := GameState.selected_recipe
	_recipe_name.text = GameState.recipe_name(id)
	_hook_tip(_recipe_name, _recipe_tip(id))
	var icon_path := "res://assets/ui/recipe_%s.png" % id
	if ResourceLoader.exists(icon_path):
		_recipe_icon.texture = load(icon_path)
	else:
		_recipe_icon.texture = null
	var ids: Array = GameState.unlocked_ids()
	var many := ids.size() > 1
	_btn_recipe_prev.disabled = not many
	_btn_recipe_next.disabled = not many


func _refresh_display() -> void:
	var items: Array = GameState.stock
	for i in range(_display.size()):
		var spr: Sprite2D = _display[i]
		if i < items.size():
			spr.visible = true
			var id := String(items[i].get("recipe_id", "short_sword"))
			var path := "res://assets/game/sword_short.png"
			if id.find("dagger") >= 0 or id.find("knife") >= 0:
				path = "res://assets/game/sword_dagger.png"
			elif id.find("spear") >= 0:
				path = "res://assets/game/sword_long.png"
			elif id.find("pala") >= 0 or id.find("yatagan") >= 0:
				path = "res://assets/game/sword_saber.png"
			elif id.find("shield") >= 0:
				path = "res://assets/game/shield.png"
			spr.texture = load(path)
		else:
			spr.visible = false


func _refresh_anvil_sprite() -> void:
	var path := "res://assets/game/anvil.png"
	if GameState.anvil_level >= 3 and ResourceLoader.exists("res://assets/game/anvil_lv3.png"):
		path = "res://assets/game/anvil_lv3.png"
	elif GameState.anvil_level >= 2 and ResourceLoader.exists("res://assets/game/anvil_lv2.png"):
		path = "res://assets/game/anvil_lv2.png"
	_anvil_spr.texture = load(path)
	if _anvil_fx == null:
		_anvil_fx = CPUParticles2D.new()
		_anvil_fx.position = ANVIL_POS + Vector2(16, 6)
		_anvil_fx.amount = 18
		_anvil_fx.lifetime = 0.9
		_anvil_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_anvil_fx.emission_sphere_radius = 10.0
		_anvil_fx.direction = Vector2(0, -1)
		_anvil_fx.spread = 80.0
		_anvil_fx.gravity = Vector2(0, -18)
		_anvil_fx.initial_velocity_min = 8.0
		_anvil_fx.initial_velocity_max = 22.0
		_anvil_fx.scale_amount_min = 0.6
		_anvil_fx.scale_amount_max = 1.4
		_world.add_child(_anvil_fx)
	_anvil_fx.emitting = GameState.anvil_level >= 2
	_anvil_fx.color = Color(0.55, 0.75, 1.0) if GameState.anvil_level >= 2 else Color(1, 0.7, 0.3)
	if GameState.anvil_level >= 3:
		_anvil_fx.color = Color(1.0, 0.82, 0.30)


func _refresh_bubble() -> void:
	var panel: Panel = _bubble.get_meta("panel")
	if _forging or _order == null or not _customer.visible or _customer.position.distance_to(CUST_COUNTER) > 8.0:
		_bubble.visible = false
		panel.visible = false
		_bubble_tail.visible = false
		return
	_bubble.text = _order.request_label(GameState.recipe_name(_order.recipe_id))
	_bubble.visible = true
	panel.visible = true
	_bubble_tail.visible = true
	var sz := _bubble.get_minimum_size()
	panel.size = Vector2(maxf(sz.x + 12, 52), maxf(sz.y + 8, 14))
	_bubble.position = Vector2(6, 3)
	_bubble.size = Vector2(panel.size.x - 12, panel.size.y - 6)
	var cx: float = _customer.position.x + 8.0
	var top: float = _customer.position.y
	panel.position = Vector2(
		clampf(cx - panel.size.x * 0.5, 4, 320 - panel.size.x - 4),
		maxf(top - panel.size.y - 8, 18)
	)
	_bubble_tail.position = Vector2(
		clampf(cx - 5.0, panel.position.x + 4, panel.position.x + panel.size.x - 15),
		panel.position.y + panel.size.y - 1
	)


func _on_tutorial(step: int) -> void:
	var texts := {
		0: "1. Soldaki toptancıdan 2 demir al.",
		1: "2. Örste döv: körükle ısıt, yeşil pencerede vur.",
		2: "Isı yeşilken Boşluk veya sol tık ile vur.",
		3: "3. Tezgâhtaki savaşçıya teslim et.",
		4: "Kazancını örse yatır — yeni tarifler açılır.",
	}
	var tip_panel: Panel = _tutorial.get_meta("panel")
	if step >= GameState.TUTORIAL_DONE:
		_tutorial.text = ""
		tip_panel.visible = false
	else:
		tip_panel.visible = true
		_tutorial.text = String(texts.get(step, ""))
		var w := clampf(_tutorial.get_minimum_size().x + 16, 80, 280)
		tip_panel.size = Vector2(w, 14)
		tip_panel.position = Vector2((320.0 - w) * 0.5, 18)


func _on_message(text: String, kind: String) -> void:
	# Don't echo the customer's request — the speech bubble already shows it.
	if _order != null and text == _order.request_label(GameState.recipe_name(_order.recipe_id)):
		return
	_toast.text = text
	_toast.add_theme_color_override("font_color", UITheme.BAD if kind == "error" else UITheme.GOOD)
	_toast.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 0.0, 0.4).set_delay(2.0)


func _on_anvil(level: int) -> void:
	_on_state_refresh()
	FX.flash(Color(1, 0.85, 0.4, 0.45), 0.4)
	FX.shake(6.0, 0.35)
	FX.sparks(ANVIL_POS + Vector2(16, 8), _world)
	FX.sparks(ANVIL_POS + Vector2(20, 4), _world)
	FX.popup("ÖRS SV.%d!" % level, Vector2(140, 58), UITheme.GOLD)


func _on_recipe_unlocked(id: String) -> void:
	FX.popup("Açıldı: %s" % GameState.recipe_name(id), Vector2(150, 80), UITheme.GOOD)
	_on_state_refresh()


func _on_settings() -> void:
	if _busy():
		return
	AudioManager.play("select")
	add_child(preload("res://scenes/ui/SettingsPanel.gd").new())


func _on_buy_iron() -> void:
	if _busy():
		return
	GameState.buy_iron()
	if GameState.iron() >= 2:
		GameState.advance_tutorial(1)


func _on_buy_copper() -> void:
	if not _busy():
		GameState.buy_material("copper")


func _on_buy_coal() -> void:
	if not _busy():
		GameState.buy_material("coal")


func _on_smelt() -> void:
	if not _busy():
		GameState.smelt_steel()


func _on_forge() -> void:
	if _busy() or not GameState.can_forge(GameState.selected_recipe):
		return
	if not GameState.consume_for_forge(GameState.selected_recipe):
		return
	_forging = true
	_on_state_refresh()
	_smith.set_mode("hammer")
	GameState.advance_tutorial(2)
	var mini: Node = FORGE_SCENE.instantiate()
	mini.recipe_id = GameState.selected_recipe
	mini.finished.connect(_on_forge_done)
	add_child(mini)


func _on_forge_done(result: Dictionary) -> void:
	_forging = false
	_smith.set_mode("idle")
	if not bool(result.get("wasted", false)):
		GameState.advance_tutorial(3)
	_on_state_refresh()


func _on_sell() -> void:
	if _busy() or _order == null:
		return
	var result := GameState.sell_item(_order)
	if bool(result.get("ok", false)):
		AudioManager.play("coins")
		FX.popup("+%d" % int(result.get("gold", 0)), Vector2(180, 110), UITheme.GOOD)
		FX.shake(2.0, 0.12)
		var q := String(result.get("quality", ""))
		if q == Quality.IYI or q == Quality.MUKEMMEL:
			_customer.show_emote(_happy)
		elif q == Quality.KOTU:
			_customer.show_emote(_angry)
		else:
			_customer.show_emote(_happy, 0.6)
		GameState.advance_tutorial(4)
		var day_done := bool(result.get("day_done", false))
		await _depart_customer()
		if day_done:
			_open_summary()
		else:
			await get_tree().create_timer(0.4).timeout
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
	if GameState.is_unlocked(_order.recipe_id):
		GameState.select_recipe(_order.recipe_id)
	var skin := "warrior"
	if _order.customer_name.hash() % 2 == 1 and ResourceLoader.exists("res://assets/game/anim/warrior_b_0.png"):
		skin = "warrior_b"
	_customer.set_skins(
		_tex("res://assets/game/anim/%s_0.png" % skin),
		[_tex("res://assets/game/anim/%s_0.png" % skin), _tex("res://assets/game/anim/%s_1.png" % skin)]
	)
	_customer.visible = true
	_customer.position = DOOR_POS
	AudioManager.play("door_open")
	EventBus.order_changed.emit()
	EventBus.message_sent.emit(_order.request_label(GameState.recipe_name(_order.recipe_id)), "ok")
	_on_state_refresh()
	await _customer.walk_to(CUST_COUNTER, 0.75)
	_refresh_bubble()


func _depart_customer() -> void:
	_bubble.visible = false
	var panel: Panel = _bubble.get_meta("panel")
	panel.visible = false
	_bubble_tail.visible = false
	_order = null
	EventBus.order_changed.emit()
	_on_state_refresh()
	_smith.walk_to(SMITH_COUNTER, 0.35)
	await _customer.walk_to(Vector2(300, 122), 0.55)
	_customer.visible = false
	AudioManager.play("door_close")
	_smith.walk_to(SMITH_ANVIL, 0.4)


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


func _unhandled_input(event: InputEvent) -> void:
	if _busy():
		return
	if event.is_action_pressed("ui_accept"):
		if _order and GameState.has_item(_order.recipe_id):
			_on_sell()
		elif GameState.can_forge(GameState.selected_recipe):
			_on_forge()
		get_viewport().set_input_as_handled()
