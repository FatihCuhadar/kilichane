extends Node2D
## Cozy 320×180 forge shop: zones, lights, walking characters, HUD.

const FORGE_SCENE := preload("res://scenes/forge/ForgeMinigame.tscn")
const DAY_SCENE := preload("res://scenes/ui/DaySummary.tscn")
const CARD_SCRIPT := preload("res://scenes/ui/ChapterCard.gd")
const WalkerScr := preload("res://scenes/actors/Walker.gd")

const FIRE_POS := Vector2(136, 20)
const ANVIL_POS := Vector2(138, 47)  # 48×40 frame (anvil + stump + ground shadow), base on y=87
const SMITH_ANVIL := Vector2(190, 74)
const SMITH_COUNTER := Vector2(150, 92)
const MERCHANT_POS := Vector2(36, 90)  # behind the stall counter
const DOOR_POS := Vector2(292, 108)
const CUST_COUNTER := Vector2(230, 106)
const RACK_POS := Vector2(216, 34)  # 68×40 standing weapon rack
const RACK_SLOTS := 8
const SHOWCASE_SLOTS := 6
const ANVIL_ZONE := Rect2(136, 46, 74, 46)  # anvil + smith, keep bubble out
const SKINS := {
	"Alparslan": "cust_alparslan", "Turgut": "cust_turgut", "Leyla": "cust_leyla",
	"Baybars": "cust_baybars", "Selcan": "cust_selcan", "Gökhan": "cust_gokhan",
}

var _source: OrderSource
var _order: Order
var _forging: bool = false
var _summary_open: bool = false
var _world: Node2D
var _props: Node2D
var _cam: Camera2D
var _anvil_spr: Sprite2D
var _anvil_fx: CPUParticles2D
var _fire: AnimatedSprite2D
var _smith: Node2D
var _merchant: Node2D
var _customer: Node2D
var _display: Array = []
var _showcase: Array = []
var _card_open: bool = false
var _selling: bool = false
var _hud_rep: Label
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
var _bubble_icon: TextureRect
var _toasts: Panel
var _btn_reject: Button
var _unlock_frame: int = -1
var _unlock_n: int = 0
var _actions: HBoxContainer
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
	EventBus.chapter_changed.connect(_on_chapter_changed)
	_on_state_refresh()
	_on_tutorial(GameState.tutorial_step)
	if not GameState.has_save():
		GameState.save_game()
	await get_tree().create_timer(0.5).timeout
	_maybe_show_card()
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


func _walk_frames(skin: String) -> Array:
	return [
		_tex("res://assets/game/anim/%s_walk0.png" % skin),
		_tex("res://assets/game/anim/%s_walk1.png" % skin),
		_tex("res://assets/game/anim/%s_walk2.png" % skin),
		_tex("res://assets/game/anim/%s_walk1.png" % skin),
	]


func _build_world() -> void:
	_cam = Camera2D.new()
	_cam.enabled = true
	_cam.position = Vector2(160, 90)
	add_child(_cam)
	FX.set_camera(_cam)

	_world = Node2D.new()
	# No colour wash: the art is already locked to Endesga 32.
	_world.modulate = Color(1, 1, 1)
	add_child(_world)
	# Props (anvil) sit outside the warm wash so steel stays readable.
	_props = Node2D.new()
	_props.z_index = 1
	add_child(_props)

	_spr("res://assets/game/shop_bg.png", Vector2.ZERO)
	# The merchant stands behind the stall, so it is added before the stall.
	_merchant = WalkerScr.new()
	_merchant.setup(_tex("res://assets/game/anim/merchant_idle.png"), [])
	_merchant.position = MERCHANT_POS
	_world.add_child(_merchant)
	if ResourceLoader.exists("res://assets/game/ore_stall.png"):
		_spr("res://assets/game/ore_stall.png", Vector2(0, 48))
	_spr("res://assets/game/weapon_rack.png", RACK_POS)

	# Lights (warm forge pool + soft door fill).
	if ResourceLoader.exists("res://assets/fx/light_cookie.png"):
		var cookie: Texture2D = load("res://assets/fx/light_cookie.png")
		var forge_l := PointLight2D.new()
		forge_l.texture = cookie
		forge_l.position = Vector2(152, 48)
		forge_l.color = Color(1.0, 0.62, 0.28)
		forge_l.energy = 0.55
		forge_l.texture_scale = 1.3
		_world.add_child(forge_l)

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

	_anvil_spr = Sprite2D.new()
	_anvil_spr.texture = load("res://assets/game/anvil.png")
	_anvil_spr.centered = false
	_anvil_spr.position = ANVIL_POS
	_anvil_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anvil_spr.z_index = 0
	_props.add_child(_anvil_spr)

	_smith = WalkerScr.new()
	var ham: Array = []
	if ResourceLoader.exists("res://assets/game/anim/smith_hammer0.png"):
		ham = [
			_tex("res://assets/game/anim/smith_hammer0.png"),
			_tex("res://assets/game/anim/smith_hammer1.png"),
		]
	_smith.setup(
		_tex("res://assets/game/anim/smith_idle.png"),
		[
			_tex("res://assets/game/anim/smith_walk0.png"), _tex("res://assets/game/anim/smith_walk1.png"),
			_tex("res://assets/game/anim/smith_walk2.png"), _tex("res://assets/game/anim/smith_walk1.png"),
		],
		ham
	)
	_smith.position = SMITH_ANVIL
	_smith.z_index = 2
	_world.add_child(_smith)

	_customer = WalkerScr.new()
	_customer.setup(_tex("res://assets/game/anim/cust_alparslan_idle.png"), _walk_frames("cust_alparslan"))
	_customer.position = DOOR_POS
	_customer.visible = false
	_world.add_child(_customer)

	# Finished, unsold work hangs on the rack (2 rows × 4 pegs).
	for i in range(RACK_SLOTS):
		var d := Sprite2D.new()
		d.centered = false
		d.position = RACK_POS + Vector2(3 + (i % 4) * 16, 6 + (i / 4) * 18)
		d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		d.visible = false
		_world.add_child(d)
		_display.append(d)
	# One piece of every recipe sold so far lies on the counter.
	for i in range(SHOWCASE_SLOTS):
		var sc := Sprite2D.new()
		sc.centered = false
		sc.position = Vector2(96 + i * 16, 101)
		sc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sc.visible = false
		sc.z_index = 1
		_world.add_child(sc)
		_showcase.append(sc)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud_root = Control.new()
	_hud_root.theme = UITheme.theme
	UITheme.full_rect(_hud_root)
	layer.add_child(_hud_root)

	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = UITheme.PANEL
	bar_style.border_color = UITheme.PANEL_EDGE_DIM
	bar_style.border_width_bottom = 1
	var top := Panel.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	# 26px dark band, then a 2px gap so it does not sit on the wall tiles.
	top.offset_bottom = 26
	top.add_theme_stylebox_override("panel", bar_style)
	_hud_root.add_child(top)
	var top_col := VBoxContainer.new()
	top_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 1)
	top_col.add_theme_constant_override("separation", 0)
	top.add_child(top_col)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	bar.custom_minimum_size = Vector2(0, 12)
	top_col.add_child(bar)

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
	bar.add_child(UITheme.icon("res://assets/ui/icon_rep.png"))
	_hud_rep = _stat(bar, "")
	_hook_tip(_hud_rep, "İtibar: iyi ve mükemmel işler artırır.")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var settings_btn := UITheme.button("Ses", Vector2(28, 12), 9)
	settings_btn.pressed.connect(_on_settings)
	bar.add_child(settings_btn)

	_tutorial = UITheme.label("", 9, UITheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_tutorial.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tutorial.custom_minimum_size = Vector2(0, 11)
	top_col.add_child(_tutorial)

	# Bottom dock 42px: paged recipe picker + action row, with padding.
	var bot_style := StyleBoxFlat.new()
	bot_style.bg_color = UITheme.PANEL
	bot_style.border_color = UITheme.PANEL_EDGE_DIM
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
	_recipe_icon.custom_minimum_size = Vector2(16, 12)
	_recipe_row.add_child(_recipe_icon)
	_recipe_name = UITheme.label("Kısa Kılıç", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_recipe_name.custom_minimum_size = Vector2(90, 12)
	_recipe_name.mouse_filter = Control.MOUSE_FILTER_STOP
	_recipe_row.add_child(_recipe_name)
	_btn_recipe_next = UITheme.button(">", Vector2(16, 12), 9)
	_btn_recipe_next.pressed.connect(func() -> void: _cycle_recipe(1))
	_recipe_row.add_child(_btn_recipe_next)
	# Always-available exit: send the customer away (costs a point of reputation).
	_btn_reject = UITheme.button("Gönder", Vector2(45, 12), 9)
	_btn_reject.position = Vector2(271, 142)
	_btn_reject.pressed.connect(_on_reject)
	_hook_tip(_btn_reject, "Müşteriyi gönder. İtibar −1 (en az 0).")
	_hud_root.add_child(_btn_reject)
	_btn_reject.size = Vector2(45, 15)

	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions.add_theme_constant_override("separation", 3)
	col.add_child(_actions)
	var actions := _actions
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

	_toasts = preload("res://scenes/ui/ToastQueue.gd").new()
	_hud_root.add_child(_toasts)

	_tooltip = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	var tip_bg := Panel.new()
	tip_bg.visible = false
	tip_bg.z_index = 20
	var ts := StyleBoxFlat.new()
	ts.bg_color = UITheme.PANEL
	ts.border_color = UITheme.PANEL_EDGE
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
		fb.bg_color = UITheme.PANEL
		fb.border_color = UITheme.PANEL_EDGE
		fb.set_border_width_all(1)
		bubble_panel.add_theme_stylebox_override("panel", fb)
	if bstyle.texture:
		bubble_panel.add_theme_stylebox_override("panel", bstyle)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 2)
	brow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	bubble_panel.add_child(brow)
	_bubble_icon = UITheme.icon("")
	_bubble_icon.custom_minimum_size = Vector2(16, 12)
	brow.add_child(_bubble_icon)
	_bubble = UITheme.label("", 9, UITheme.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_bubble.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bubble.custom_minimum_size = Vector2(20, 10)
	brow.add_child(_bubble)
	_hud_root.add_child(bubble_panel)
	_bubble.set_meta("panel", bubble_panel)
	_bubble.set_meta("row", brow)
	_bubble_tail = TextureRect.new()
	_bubble_tail.visible = false
	if ResourceLoader.exists("res://assets/ui/bubble_tail.png"):
		_bubble_tail.texture = load("res://assets/ui/bubble_tail.png")
	_bubble_tail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bubble_tail.size = Vector2(11, 7)
	_hud_root.add_child(_bubble_tail)

	_hud_root.add_child(_hotspot(Rect2(128, 16, 80, 80), "Örste döv", _on_forge))
	_hud_root.add_child(_hotspot(Rect2(2, 48, 86, 80), "Cevher toptancısı", _on_buy_iron))
	_hud_root.add_child(_hotspot(Rect2(64, 96, 200, 32), "Tezgâh / teslim", _on_sell))


func _stat(parent: Control, caption: String) -> Label:
	var val := UITheme.label("0" if caption == "" else "%s 0" % caption, 9, UITheme.GOLD)
	val.set_meta("caption", caption)
	val.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(val)
	return val


func _hook_tip(btn: Control, text: String) -> void:
	btn.set_meta("tip", text)
	if not bool(btn.get_meta("tip_hooked", false)):
		btn.set_meta("tip_hooked", true)
		btn.mouse_entered.connect(_on_btn_hover.bind(btn))
		btn.mouse_exited.connect(_hide_tip)


func _on_btn_hover(btn: Control) -> void:
	if _busy():
		return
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
	panel.position = Vector2(clampf(gp.position.x, 2, 320 - panel.size.x - 2), clampf(ty, 30, 136))


func _hide_tip() -> void:
	if _tooltip == null:
		return
	_tooltip.visible = false
	(_tooltip.get_meta("panel") as Panel).visible = false


func _hotspot(rect: Rect2, tip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.flat = true
	b.modulate = Color(1, 1, 1, 0)
	# Own tooltip (HUD layer) instead of the native popup, which would float
	# above the chapter card / summary when the mouse rests on a hotspot.
	_hook_tip(b, tip)
	b.pressed.connect(cb)
	return b


func _progress_check() -> void:
	# Progress guarantee: every order must be deliverable from the bag, or makeable
	# from the gold and ore at hand. If not, take an automatic exit.
	if _busy() or _forging or _selling:
		return
	var code := GameState.ensure_progress(_order)
	if code == "":
		return
	if _order != null and GameState.is_unlocked(_order.recipe_id):
		GameState.select_recipe(_order.recipe_id)
	match code:
		"stock":
			EventBus.message_sent.emit("%s: Elindekini alırım." % (_order.customer_name if _order else "Müşteri"), "story")
		"swap":
			EventBus.message_sent.emit("%s: Bunu yapamazsın, %s olur." % [_order.customer_name, GameState.recipe_name(_order.recipe_id)], "story")
		"credit":
			EventBus.message_sent.emit("Halil veresiye 2 demir verdi.", "story")
	if _order != null:
		EventBus.order_changed.emit()
	_refresh_bubble()


func _busy() -> bool:
	return _forging or _summary_open or _card_open


func _on_state_refresh(_arg: Variant = null) -> void:
	_progress_check()
	_hud_gold.text = str(GameState.gold)
	_hud_iron.text = str(GameState.iron())
	_hud_copper.text = str(GameState.copper())
	_hud_stock.text = str(GameState.stock_count())
	_hud_anvil.text = str(GameState.anvil_level)
	_hud_day.text = "%d (%d/%d)" % [GameState.day, GameState.customers_today, GameState.customers_per_day]
	_hud_rep.text = str(GameState.reputation)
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
	var hint := GameState.deliver_hint(_order)
	_hook_tip(_btn_sell, hint if hint != "" else "Müşteriye %s teslim et." % GameState.recipe_name(_order.recipe_id))
	_hook_tip(_hud_stock, _stock_tip())
	if _btn_reject:
		_btn_reject.visible = _order != null
		_btn_reject.disabled = _busy() or _order == null
	var cost := GameState.anvil_upgrade_cost()
	if cost < 0:
		_btn_upgrade.text = "Örs max"
		_btn_upgrade.disabled = true
	else:
		_btn_upgrade.text = "Örs %d" % cost
		_btn_upgrade.disabled = _busy() or not GameState.can_upgrade_anvil()
	_btn_upgrade.set_meta("tip", "Örsü Sv.%d yap (%d altın)." % [GameState.anvil_level + 1, cost] if cost >= 0 else "Örs en üst seviyede.")
	_rebuild_recipes()
	_pack_actions()
	_refresh_display()
	_refresh_anvil_sprite()
	_refresh_bubble()


func _stock_tip() -> String:
	if GameState.stock.is_empty():
		return "Çanta boş. Dövdüğün işler burada bekler; müşteri aynı işi isterse Teslim et."
	var counts := {}
	for item in GameState.stock:
		var n := "%s (%s)" % [GameState.recipe_name(String(item.get("recipe_id", ""))), Quality.label(String(item.get("quality", "")))]
		counts[n] = int(counts.get(n, 0)) + 1
	var bits: PackedStringArray = []
	for k in counts.keys():
		bits.append("%s ×%d" % [k, counts[k]])
	return "Çanta: %s. Müşteri tam bu işi isterse Teslim et." % ", ".join(bits)


func _recipe_tip(id: String) -> String:
	var rec := GameState.recipe(id)
	var bits: PackedStringArray = []
	var inputs: Dictionary = rec.get("inputs", {})
	for k in inputs.keys():
		var names := {"iron": "Demir", "copper": "Bakır", "coal": "Kömür", "steel": "Çelik"}
		bits.append("%d %s" % [int(inputs[k]), String(names.get(k, k))])
	return "%s: %s. Taban %d altın. %s" % [GameState.recipe_name(id), " + ".join(bits), int(rec.get("base_price", 0)), GameState.next_lock_hint()]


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
	for b in [_btn_recipe_prev, _btn_recipe_next]:
		b.disabled = not many
		b.modulate = Color(1, 1, 1) if many else Color(0.42, 0.40, 0.38)


func _refresh_display() -> void:
	# Rack: unsold stock first, then the latest finished pieces (fills over time).
	var ids: Array = []
	for it in GameState.stock:
		ids.append(String(it.get("recipe_id", "short_sword")))
	var log: Array = GameState.forged_log
	for j in range(log.size() - 1, -1, -1):
		if ids.size() >= _display.size():
			break
		ids.append(String(log[j]))
	for i in range(_display.size()):
		var spr: Sprite2D = _display[i]
		if i < ids.size():
			spr.texture = _recipe_icon_tex(String(ids[i]))
			spr.visible = spr.texture != null
		else:
			spr.visible = false
	var shown: Array = GameState.showcase
	for i in range(_showcase.size()):
		var sc: Sprite2D = _showcase[i]
		if i < shown.size():
			sc.texture = _recipe_icon_tex(String(shown[i]))
			sc.visible = sc.texture != null
		else:
			sc.visible = false


func _recipe_icon_tex(id: String) -> Texture2D:
	var path := "res://assets/ui/recipe_%s.png" % id
	if not ResourceLoader.exists(path):
		path = "res://assets/ui/recipe_short_sword.png"
	return load(path) as Texture2D


func _refresh_anvil_sprite() -> void:
	var path := "res://assets/game/anvil.png"
	if GameState.anvil_level >= 3 and ResourceLoader.exists("res://assets/game/anvil_lv3.png"):
		path = "res://assets/game/anvil_lv3.png"
	elif GameState.anvil_level >= 2 and ResourceLoader.exists("res://assets/game/anvil_lv2.png"):
		path = "res://assets/game/anvil_lv2.png"
	_anvil_spr.texture = load(path)
	_anvil_spr.modulate = Color(1, 1, 1)
	# Integer scale only: each tier has its own 48×40 art.
	_anvil_spr.scale = Vector2.ONE
	_anvil_spr.position = ANVIL_POS
	if _anvil_fx == null:
		_anvil_fx = CPUParticles2D.new()
		_anvil_fx.position = ANVIL_POS + Vector2(24, 11)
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
		_props.add_child(_anvil_fx)
	_anvil_fx.emitting = GameState.anvil_level >= 2
	_anvil_fx.color = Color(0.55, 0.75, 1.0) if GameState.anvil_level >= 2 else Color(1, 0.7, 0.3)
	if GameState.anvil_level >= 3:
		_anvil_fx.color = Color(1.0, 0.82, 0.30)


func _refresh_bubble() -> void:
	var panel: Panel = _bubble.get_meta("panel")
	if _forging or _order == null or not _customer.visible or _customer.position.distance_to(CUST_COUNTER) > 10.0:
		_bubble.visible = false
		panel.visible = false
		_bubble_tail.visible = false
		return
	var rid := _order.recipe_id
	_bubble.text = "%s?" % GameState.recipe_name(rid)
	var icon_path := "res://assets/ui/recipe_%s.png" % rid
	if ResourceLoader.exists(icon_path):
		_bubble_icon.texture = load(icon_path)
		_bubble_icon.visible = true
	else:
		_bubble_icon.texture = null
		_bubble_icon.visible = false
	_bubble.visible = true
	panel.visible = true
	_bubble_tail.visible = true
	var sz := _bubble.get_minimum_size()
	var iw := 14.0 if _bubble_icon.visible else 0.0
	panel.size = Vector2(clampf(sz.x + iw + 14.0, 48.0, 120.0), 18.0)
	var cx: float = _customer.position.x + 8.0
	var top: float = _customer.position.y + _customer.head_offset()
	var px := cx - panel.size.x * 0.5
	var py := top - panel.size.y - 3.0
	# Never cover the anvil / blacksmith.
	var zone := ANVIL_ZONE
	if px < zone.end.x and px + panel.size.x > zone.position.x and py < zone.end.y and py + panel.size.y > zone.position.y:
		px = zone.end.x + 2.0
	px = clampf(px, 4.0, 320.0 - panel.size.x - 4.0)
	py = clampf(py, 30.0, 124.0 - panel.size.y)
	# If still overlapping, drop it just above the head but to the side.
	if Rect2(Vector2(px, py), panel.size).intersects(zone):
		px = clampf(zone.end.x + 2.0, 4.0, 320.0 - panel.size.x - 4.0)
		py = clampf(top - panel.size.y - 2.0, 30.0, 124.0 - panel.size.y)
	panel.position = Vector2(px, py)
	_bubble_tail.position = Vector2(
		clampf(cx - 5.0, panel.position.x + 4, panel.position.x + panel.size.x - 15),
		panel.position.y + panel.size.y - 1
	)


func _pack_actions() -> void:
	if _actions == null:
		return
	var visible_btns: Array[Button] = []
	for b in [_btn_buy, _btn_buy_cu, _btn_buy_coal, _btn_smelt, _btn_forge, _btn_sell, _btn_upgrade]:
		if b and b.visible:
			visible_btns.append(b)
	var n := visible_btns.size()
	var sep := 2 if n >= 6 else 3
	_actions.add_theme_constant_override("separation", sep)
	# Keep the row inside 314px (3px pad each side of the 320 dock).
	var budget := 314 - sep * maxi(n - 1, 0)
	var w := int(budget / maxi(n, 1))
	w = clampi(w, 32, 52)
	for b in visible_btns:
		var prefer := 44
		if b == _btn_forge or b == _btn_sell:
			prefer = 46
		elif b == _btn_upgrade:
			prefer = 50
		b.custom_minimum_size = Vector2(mini(prefer, w), 16)
		_set_btn_pad(b, 2 if n >= 7 else 5)
	call_deferred("_publish_shop_js")


func _set_btn_pad(b: Button, pad: int) -> void:
	# Seven buttons (Sv.3) need tighter side padding to fit the 320px dock.
	if int(b.get_meta("pad", 5)) == pad:
		return
	b.set_meta("pad", pad)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := b.get_theme_stylebox(st)
		if sb == null:
			continue
		var d := sb.duplicate() as StyleBox
		d.content_margin_left = pad
		d.content_margin_right = pad
		b.add_theme_stylebox_override(st, d)


func _publish_shop_js() -> void:
	if not FX.web_hooks_enabled():
		return
	var items := {
		"demir": _btn_buy,
		"bakir": _btn_buy_cu,
		"komur": _btn_buy_coal,
		"celik": _btn_smelt,
		"dov": _btn_forge,
		"teslim": _btn_sell,
		"ors": _btn_upgrade,
		"prev": _btn_recipe_prev,
		"next": _btn_recipe_next,
		"gonder": _btn_reject,
	}
	var parts: PackedStringArray = PackedStringArray()
	for k in items:
		var b: Button = items[k]
		if b == null:
			continue
		var vis := 1 if b.visible else 0
		var en := 1 if (b.visible and not b.disabled) else 0
		var c := b.global_position + b.size * 0.5
		parts.append("%s:{x:%.1f,y:%.1f,v:%d,e:%d,w:%.1f}" % [String(k), c.x, c.y, vis, en, b.size.x])
	var sel := GameState.selected_recipe
	var inputs: Dictionary = GameState.recipe(sel).get("inputs", {})
	var need: PackedStringArray = PackedStringArray()
	for k in inputs.keys():
		need.append("%s:%d" % [String(k), int(inputs[k])])
	var mats: PackedStringArray = PackedStringArray()
	for k in GameState.materials.keys():
		mats.append("%s:%d" % [String(k), int(GameState.materials[k])])
	parts.append("sel:'%s',need:{%s},mats:{%s},gold:%d,stock:%d,card:%d,order:'%s',rep:%d,ct:%d,day:%d,unl:%d" % [
		sel, ",".join(need), ",".join(mats), GameState.gold, GameState.stock_count(), 1 if _card_open else 0,
		_order.recipe_id if _order else "", GameState.reputation, GameState.customers_today, GameState.day,
		GameState.unlocked_ids().size()
	])
	JavaScriptBridge.eval("window._khShop={%s};" % ",".join(parts))


func _on_tutorial(step: int) -> void:
	var texts := {
		0: "1. Soldaki toptancıdan 2 demir al.",
		1: "2. Örste döv: körükle ısıt, yeşil pencerede vur.",
		2: "Isı yeşilken Boşluk veya sol tık ile vur.",
		3: "3. Tezgâhtaki savaşçıya teslim et.",
		4: "Kazancını örse yatır — yeni tarifler açılır.",
	}
	if step >= GameState.TUTORIAL_DONE or String(texts.get(step, "")) == "":
		_tutorial.text = GameState.chapter_goal_text()
		_tutorial.visible = true
	else:
		_tutorial.visible = true
		_tutorial.text = String(texts.get(step, ""))


func _on_message(text: String, kind: String) -> void:
	# Don't echo the customer's request — the speech bubble already shows it.
	if _order != null and text == _order.request_label(GameState.recipe_name(_order.recipe_id)):
		return
	if _toasts:
		_toasts.push(text, kind)


func _on_chapter_changed(_ch: int) -> void:
	_on_tutorial(GameState.tutorial_step)
	_maybe_show_card()


## Show the chapter card for a chapter that has not been shown yet.
func _maybe_show_card() -> void:
	if _card_open or _forging or _summary_open or _selling:
		return
	if GameState.chapter <= GameState.chapter_seen:
		return
	_card_open = true
	_hide_tip()
	_on_state_refresh()
	var card: CanvasLayer = CARD_SCRIPT.new()
	card.chapter = GameState.chapter
	card.closed.connect(_on_card_closed)
	add_child(card)


func _on_card_closed() -> void:
	_card_open = false
	GameState.mark_chapter_seen()
	_on_tutorial(GameState.tutorial_step)
	_on_state_refresh()


func _on_anvil(level: int) -> void:
	_on_state_refresh()
	# Mild flash — not a second text layer on the anvil.
	FX.flash(Color(1, 0.85, 0.4, 0.28), 0.22)
	FX.shake(5.0, 0.28)
	FX.sparks(ANVIL_POS + Vector2(24, 12), _props)
	FX.sparks(ANVIL_POS + Vector2(28, 8), _props)


func _on_recipe_unlocked(id: String) -> void:
	# "Yeni silah: X" toast comes from GameState; add a gold popup over the anvil.
	var f := Engine.get_process_frames()
	if f != _unlock_frame:
		_unlock_frame = f
		_unlock_n = 0
	FX.popup("Yeni silah: %s" % GameState.recipe_name(id), ANVIL_POS + Vector2(24, -4 - 10 * _unlock_n), UITheme.GOLD)
	_unlock_n += 1
	AudioManager.play("confirm")
	_hook_tip(_recipe_name, _recipe_tip(GameState.selected_recipe))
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
	_hide_tip()
	_on_state_refresh()
	_smith.set_mode("hammer")
	_smith.face_left(true)
	GameState.advance_tutorial(2)
	var mini: Node = FORGE_SCENE.instantiate()
	mini.recipe_id = GameState.selected_recipe
	mini.finished.connect(_on_forge_done)
	add_child(mini)


func _on_forge_done(result: Dictionary) -> void:
	_forging = false
	_smith.set_mode("idle")
	_smith.face_left(false)
	if not bool(result.get("wasted", false)):
		GameState.advance_tutorial(3)
	_on_state_refresh()
	_maybe_show_card()


func _on_sell() -> void:
	if _busy() or _order == null:
		return
	_selling = true
	var result := GameState.sell_item(_order)
	if bool(result.get("ok", false)):
		AudioManager.play("coins")
		FX.popup("+%d" % int(result.get("gold", 0)), Vector2(_customer.position.x + 8, _customer.position.y - 4), UITheme.GOOD)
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
		_selling = false
		if day_done:
			_open_summary()
		else:
			_maybe_show_card()
			await get_tree().create_timer(0.4).timeout
			_arrive_customer()
	else:
		_selling = false
		AudioManager.play("error")


func _on_reject() -> void:
	if _busy() or _order == null:
		return
	_selling = true
	var result := GameState.reject_order(_order)
	AudioManager.play("error")
	_customer.show_emote(_angry)
	var day_done := bool(result.get("day_done", false))
	await _depart_customer()
	_selling = false
	if day_done:
		_open_summary()
	else:
		_maybe_show_card()
		await get_tree().create_timer(0.4).timeout
		_arrive_customer()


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
	_progress_check()
	if GameState.is_unlocked(_order.recipe_id):
		GameState.select_recipe(_order.recipe_id)
	var skin := String(SKINS.get(_order.customer_name, "cust_alparslan"))
	_customer.set_skins(_tex("res://assets/game/anim/%s_idle.png" % skin), _walk_frames(skin))
	_customer.visible = true
	_customer.position = DOOR_POS
	AudioManager.play("door_open")
	EventBus.order_changed.emit()
	EventBus.message_sent.emit(_order.request_label(GameState.recipe_name(_order.recipe_id)), "ok")
	_on_state_refresh()
	await _customer.walk_to(CUST_COUNTER, 0.75)
	_refresh_bubble()
	# Returning warriors bring a short line about the bazaar.
	var line := GameState.returning_line(_order.customer_name) if _order else ""
	if line != "" and _toasts:
		_toasts.push("%s: %s" % [_order.customer_name, line], "story")


func _depart_customer() -> void:
	_bubble.visible = false
	var panel: Panel = _bubble.get_meta("panel")
	panel.visible = false
	_bubble_tail.visible = false
	_order = null
	EventBus.order_changed.emit()
	_on_state_refresh()
	_smith.walk_to(SMITH_COUNTER, 0.35)
	await _customer.walk_to(DOOR_POS, 0.55)
	_customer.visible = false
	AudioManager.play("door_close")
	_smith.walk_to(SMITH_ANVIL, 0.4)


func _open_summary() -> void:
	_summary_open = true
	_hide_tip()
	_on_state_refresh()
	var popup: CanvasLayer = DAY_SCENE.instantiate()
	popup.closed.connect(_on_summary_closed)
	add_child(popup)


func _on_summary_closed() -> void:
	_summary_open = false
	GameState.start_next_day()
	_on_state_refresh()
	_maybe_show_card()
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
