extends Node2D
## Top-down shop: buy iron, forge a short sword, sell to one warrior, upgrade the anvil.

const FORGE_SCENE := preload("res://scenes/forge/ForgeMinigame.tscn")
const TEX_BG := preload("res://assets/game/shop_bg.png")
const TEX_ANVIL := preload("res://assets/game/anvil.png")
const TEX_FURNACE := preload("res://assets/game/furnace_32.png")
const TEX_SMITH := preload("res://assets/game/smith.png")
const TEX_WARRIOR := preload("res://assets/game/warrior.png")
const TEX_MERCHANT := preload("res://assets/game/merchant.png")
const TEX_SWORD := preload("res://assets/game/sword_short.png")
const TEX_IRON := preload("res://assets/game/iron.png")
const TEX_COIN := preload("res://assets/game/coin.png")

var _source: OrderSource
var _order: Order
var _forging: bool = false
var _warrior: Sprite2D
var _bubble: Label
var _hud_gold: Label
var _hud_iron: Label
var _hud_sword: Label
var _hud_anvil: Label
var _hud_rep: Label
var _hud_quality: Label
var _log: Label
var _btn_buy: Button
var _btn_forge: Button
var _btn_sell: Button
var _btn_upgrade: Button
var _status: Label


func _ready() -> void:
	_source = LocalOrderSource.new()
	_build_world()
	_build_hud()
	EventBus.gold_changed.connect(_on_state_refresh)
	EventBus.inventory_changed.connect(_on_state_refresh)
	EventBus.anvil_changed.connect(_on_anvil)
	EventBus.message_sent.connect(_on_message)
	_on_state_refresh()
	await get_tree().create_timer(0.7).timeout
	_arrive_customer()


func _build_world() -> void:
	var bg := Sprite2D.new()
	bg.texture = TEX_BG
	bg.centered = false
	bg.position = Vector2(0, 0)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)

	var furnace := Sprite2D.new()
	furnace.texture = TEX_FURNACE
	furnace.centered = false
	furnace.position = Vector2(64, 48)
	furnace.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(furnace)

	var anvil := Sprite2D.new()
	anvil.texture = TEX_ANVIL
	anvil.centered = false
	anvil.position = Vector2(96, 80)
	anvil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(anvil)

	var smith := Sprite2D.new()
	smith.texture = TEX_SMITH
	smith.centered = false
	smith.position = Vector2(132, 92)
	smith.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	smith.scale = Vector2(1.5, 1.5)
	add_child(smith)

	var merchant := Sprite2D.new()
	merchant.texture = TEX_MERCHANT
	merchant.centered = false
	merchant.position = Vector2(88, 208)
	merchant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	merchant.scale = Vector2(1.5, 1.5)
	add_child(merchant)

	_warrior = Sprite2D.new()
	_warrior.texture = TEX_WARRIOR
	_warrior.centered = false
	_warrior.position = Vector2(440, 300)
	_warrior.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warrior.scale = Vector2(1.5, 1.5)
	_warrior.visible = false
	add_child(_warrior)

	# World-space clickables via Button nodes in a CanvasLayer, positioned over spots.
	# (Buttons in world would need a Control root; we use Area-like TextureButtons later in HUD.)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var top := Panel.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 28
	top.offset_top = 0
	layer.add_child(top)
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color(0.08, 0.05, 0.04, 0.88)
	top.add_theme_stylebox_override("panel", top_style)

	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	bar.add_theme_constant_override("separation", 14)
	top.add_child(bar)
	_hud_gold = _stat(bar, "Altın")
	_hud_iron = _stat(bar, "Demir")
	_hud_sword = _stat(bar, "Kılıç")
	_hud_anvil = _stat(bar, "Örs")
	_hud_rep = _stat(bar, "İtibar")
	_hud_quality = _stat(bar, "Son")

	var bottom := Panel.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.anchor_top = 1.0
	bottom.offset_top = -56
	bottom.offset_bottom = 0
	layer.add_child(bottom)
	var bot_style := StyleBoxFlat.new()
	bot_style.bg_color = Color(0.08, 0.05, 0.04, 0.92)
	bottom.add_theme_stylebox_override("panel", bot_style)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	col.add_theme_constant_override("separation", 3)
	bottom.add_child(col)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)

	_btn_buy = _action("Demir al (5 altın)")
	_btn_buy.pressed.connect(_on_buy)
	actions.add_child(_btn_buy)
	_btn_forge = _action("Örste döv")
	_btn_forge.pressed.connect(_on_forge)
	actions.add_child(_btn_forge)
	_btn_sell = _action("Teslim et")
	_btn_sell.pressed.connect(_on_sell)
	actions.add_child(_btn_sell)
	_btn_upgrade = _action("Örsü yükselt")
	_btn_upgrade.pressed.connect(_on_upgrade)
	actions.add_child(_btn_upgrade)

	_log = Label.new()
	_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log.add_theme_font_size_override("font_size", 10)
	_log.add_theme_color_override("font_color", Color(0.85, 0.78, 0.62))
	_log.text = "Toptancıdan demir al, örste kısa kılıç döv, savaşçıya teslim et."
	col.add_child(_log)

	_bubble = Label.new()
	_bubble.visible = false
	_bubble.position = Vector2(360, 150)
	_bubble.size = Vector2(220, 36)
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.add_theme_font_size_override("font_size", 11)
	_bubble.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
	_bubble.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_bubble.add_theme_constant_override("shadow_offset_x", 1)
	_bubble.add_theme_constant_override("shadow_offset_y", 1)
	layer.add_child(_bubble)

	_status = Label.new()
	_status.position = Vector2(8, 32)
	_status.size = Vector2(280, 40)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 10)
	_status.add_theme_color_override("font_color", Color(0.8, 0.75, 0.65))
	_status.text = "Sol: ocak ve örs  •  Alt sol: toptancı  •  Sağ: tezgâh"
	layer.add_child(_status)

	# Invisible click zones over world spots (Control in canvas, same viewport).
	layer.add_child(_hotspot(Rect2(56, 44, 80, 72), "Örs / ocak", _on_forge))
	layer.add_child(_hotspot(Rect2(48, 176, 96, 72), "Toptancı", _on_buy))
	layer.add_child(_hotspot(Rect2(368, 160, 160, 56), "Tezgâh", _on_sell))


func _stat(parent: Control, caption: String) -> Label:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 0)
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 8)
	cap.add_theme_color_override("font_color", Color(0.6, 0.55, 0.45))
	wrap.add_child(cap)
	var val := Label.new()
	val.text = "—"
	val.add_theme_font_size_override("font_size", 12)
	val.add_theme_color_override("font_color", Color(0.95, 0.86, 0.55))
	wrap.add_child(val)
	parent.add_child(wrap)
	return val


func _action(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 22)
	b.add_theme_font_size_override("font_size", 11)
	return b


func _hotspot(rect: Rect2, tooltip: String, cb: Callable) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.tooltip_text = tooltip
	b.modulate = Color(1, 1, 1, 0)
	b.pressed.connect(cb)
	return b


func _on_state_refresh(_arg: Variant = null) -> void:
	_hud_gold.text = str(GameState.gold)
	_hud_iron.text = str(GameState.iron())
	_hud_sword.text = str(GameState.swords_of("short_sword"))
	var cfg := GameState.anvil_config()
	_hud_anvil.text = "Sv.%d %s" % [GameState.anvil_level, String(cfg.get("name", ""))]
	_hud_rep.text = str(GameState.reputation)
	if GameState.last_quality.is_empty():
		_hud_quality.text = "—"
	else:
		_hud_quality.text = Quality.label(GameState.last_quality)
	_btn_buy.disabled = _forging or not GameState.can_buy_iron()
	_btn_forge.disabled = _forging or not GameState.can_forge("short_sword")
	_btn_sell.disabled = _forging or _order == null or not GameState.has_item("short_sword")
	var cost := GameState.anvil_upgrade_cost()
	if cost < 0:
		_btn_upgrade.text = "Örs en üstte"
		_btn_upgrade.disabled = true
	else:
		_btn_upgrade.text = "Örsü yükselt (%d altın)" % cost
		_btn_upgrade.disabled = _forging or not GameState.can_upgrade_anvil()
	_refresh_bubble()


func _on_anvil(_level: int) -> void:
	_on_state_refresh()


func _on_message(text: String, kind: String) -> void:
	_log.text = text
	if kind == "error":
		_log.add_theme_color_override("font_color", Color(0.95, 0.45, 0.35))
	else:
		_log.add_theme_color_override("font_color", Color(0.85, 0.9, 0.6))


func _on_buy() -> void:
	if _forging:
		return
	if GameState.buy_iron():
		AudioManager.play("coins2")
	else:
		AudioManager.play("error")


func _on_forge() -> void:
	if _forging:
		return
	if not GameState.can_forge("short_sword"):
		EventBus.message_sent.emit("Kısa kılıç için 2 demir gerekir.", "error")
		AudioManager.play("error")
		return
	if not GameState.consume_for_forge("short_sword"):
		return
	_forging = true
	_on_state_refresh()
	EventBus.forge_started.emit("short_sword")
	var forge: CanvasLayer = FORGE_SCENE.instantiate()
	if forge.has_method("setup"):
		forge.setup("short_sword")
	forge.finished.connect(_on_forge_finished)
	add_child(forge)


func _on_forge_finished(_result: Dictionary) -> void:
	_forging = false
	_on_state_refresh()


func _on_sell() -> void:
	if _forging or _order == null:
		return
	var result := GameState.sell_item(_order)
	if bool(result.get("ok", false)):
		AudioManager.play("coins")
		_depart_customer()
	else:
		AudioManager.play("error")


func _on_upgrade() -> void:
	if _forging:
		return
	if GameState.upgrade_anvil():
		AudioManager.play("confirm")
	else:
		AudioManager.play("error")


func _arrive_customer() -> void:
	if _order != null:
		return
	if not _source.has_pending():
		return
	_order = _source.next_order()
	_warrior.visible = true
	_warrior.position = Vector2(440, 300)
	AudioManager.play("door_open")
	var tw := create_tween()
	tw.tween_property(_warrior, "position", Vector2(416, 176), 0.7)
	tw.finished.connect(_refresh_bubble)
	EventBus.order_changed.emit()
	EventBus.message_sent.emit(_order.request_label(GameState.recipe_name(_order.recipe_id)), "ok")
	_on_state_refresh()


func _depart_customer() -> void:
	_bubble.visible = false
	var leaving := _order
	_order = null
	EventBus.order_changed.emit()
	_on_state_refresh()
	var tw := create_tween()
	tw.tween_property(_warrior, "position", Vector2(440, 310), 0.6)
	await tw.finished
	_warrior.visible = false
	AudioManager.play("door_close")
	# Next warrior after a short pause — same source abstraction.
	await get_tree().create_timer(1.2).timeout
	if leaving != null:
		_arrive_customer()


func _refresh_bubble() -> void:
	if _order == null:
		_bubble.visible = false
		return
	_bubble.visible = true
	_bubble.position = Vector2(_warrior.position.x - 40, _warrior.position.y - 28)
	_bubble.text = _order.request_label(GameState.recipe_name(_order.recipe_id))
