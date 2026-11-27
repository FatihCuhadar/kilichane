extends Node
## Persistent slice state: gold, stock, anvil, reputation, finished goods.

const STARTING_GOLD := 50

var gold: int = STARTING_GOLD
var materials: Dictionary = {"iron": 0, "copper": 0, "coal": 0, "steel": 0}
## Finished items: Array of {recipe_id, quality}
var stock: Array = []
var anvil_level: int = 1
var reputation: int = 0
var sales_count: int = 0
var last_quality: String = ""
var recipes: Array = []
var materials_meta: Dictionary = {}
var anvil_tiers: Array = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	reload_data()
	reset_run()


func reload_data() -> void:
	var rec: Variant = _load_json("res://data/recipes.json")
	if typeof(rec) == TYPE_DICTIONARY:
		recipes = rec.get("recipes", [])
		materials_meta = rec.get("materials", {})
	var up: Variant = _load_json("res://data/upgrades.json")
	if typeof(up) == TYPE_DICTIONARY:
		anvil_tiers = up.get("anvil", [])


func reset_run() -> void:
	gold = STARTING_GOLD
	materials = {"iron": 0, "copper": 0, "coal": 0, "steel": 0}
	stock.clear()
	anvil_level = 1
	reputation = 0
	sales_count = 0
	last_quality = ""
	# Keep data-file unlock flags as authored (only short_sword starts open).
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	EventBus.anvil_changed.emit(anvil_level)


func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Missing data file: %s" % path)
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed == null:
		push_error("Invalid JSON: %s" % path)
		return {}
	return parsed


func recipe(id: String) -> Dictionary:
	for r in recipes:
		if String(r.get("id", "")) == id:
			return r
	return {}


func recipe_name(id: String) -> String:
	var r := recipe(id)
	return String(r.get("name", id))


func is_unlocked(id: String) -> bool:
	var r := recipe(id)
	if r.is_empty():
		return false
	return bool(r.get("unlocked", false))


func iron() -> int:
	return int(materials.get("iron", 0))


func swords_of(id: String = "short_sword") -> int:
	var n := 0
	for item in stock:
		if String(item.get("recipe_id", "")) == id:
			n += 1
	return n


func best_item(id: String) -> Dictionary:
	var best: Dictionary = {}
	var best_rank := -1
	for item in stock:
		if String(item.get("recipe_id", "")) != id:
			continue
		var rank := Quality.ORDER.find(String(item.get("quality", Quality.NORMAL)))
		if rank > best_rank:
			best_rank = rank
			best = item
	return best


func anvil_config(level: int = -1) -> Dictionary:
	var lv := anvil_level if level < 0 else level
	for t in anvil_tiers:
		if int(t.get("level", 0)) == lv:
			return t
	return {
		"level": lv,
		"name": "Örs",
		"window": 0.18,
		"heat_decay": 0.14,
		"waste": 0.15,
		"heat_sweet": [0.55, 0.85],
		"period": 1.15,
		"bellows_power": 0.12,
		"max_quality": Quality.IYI,
		"cost": 0,
	}


func next_anvil_tier() -> Dictionary:
	return anvil_config(anvil_level + 1)


func anvil_upgrade_cost() -> int:
	var nxt := next_anvil_tier()
	if nxt.is_empty() or int(nxt.get("level", 0)) <= anvil_level:
		return -1
	return int(nxt.get("cost", -1))


func can_upgrade_anvil() -> bool:
	var cost := anvil_upgrade_cost()
	return cost >= 0 and gold >= cost and anvil_level < 5


func iron_price() -> int:
	var meta: Dictionary = materials_meta.get("iron", {})
	return int(meta.get("buy_price", 5))


func can_buy_iron() -> bool:
	return gold >= iron_price()


func buy_iron() -> bool:
	var price := iron_price()
	if gold < price:
		EventBus.message_sent.emit("Yeterli altın yok.", "error")
		return false
	gold -= price
	materials["iron"] = iron() + 1
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	EventBus.message_sent.emit("Demir cevheri alındı (−%d altın)." % price, "ok")
	return true


func can_forge(recipe_id: String) -> bool:
	if not is_unlocked(recipe_id):
		return false
	var r := recipe(recipe_id)
	if r.is_empty():
		return false
	var inputs: Dictionary = r.get("inputs", {})
	for key in inputs.keys():
		if int(materials.get(key, 0)) < int(inputs[key]):
			return false
	return true


func consume_for_forge(recipe_id: String) -> bool:
	if not can_forge(recipe_id):
		return false
	var inputs: Dictionary = recipe(recipe_id).get("inputs", {})
	for key in inputs.keys():
		materials[key] = int(materials.get(key, 0)) - int(inputs[key])
	EventBus.inventory_changed.emit()
	return true


func finish_forge(recipe_id: String, scores: Array) -> Dictionary:
	var avg := 0.0
	if scores.size() > 0:
		var total := 0.0
		for s in scores:
			total += float(s)
		avg = total / float(scores.size())
	var cfg := anvil_config()
	var quality := Quality.from_average(avg, String(cfg.get("max_quality", Quality.IYI)))
	var wasted := Economy.rolled_waste(quality, float(cfg.get("waste", 0.0)), rng)
	last_quality = quality
	var result := {"quality": quality, "wasted": wasted, "average": avg, "recipe_id": recipe_id}
	if wasted:
		EventBus.message_sent.emit("İş bozuldu, cevher kayboldu. (Kötü iş, fire)", "error")
		EventBus.forge_finished.emit(recipe_id, quality, true)
		return result
	stock.append({"recipe_id": recipe_id, "quality": quality})
	EventBus.inventory_changed.emit()
	EventBus.message_sent.emit(
		"%s dövüldü — %s." % [recipe_name(recipe_id), Quality.label(quality)],
		"ok"
	)
	EventBus.forge_finished.emit(recipe_id, quality, false)
	return result


func has_item(recipe_id: String) -> bool:
	return swords_of(recipe_id) > 0


func sell_item(order: Order) -> Dictionary:
	var empty := {"ok": false, "gold": 0, "quality": ""}
	if order == null:
		return empty
	var item := best_item(order.recipe_id)
	if item.is_empty():
		EventBus.message_sent.emit("Teslim edecek iş yok.", "error")
		return empty
	var quality := String(item.get("quality", Quality.NORMAL))
	var base := int(recipe(order.recipe_id).get("base_price", 0))
	var price := Economy.sale_price(base, quality)
	stock.erase(item)
	gold += price
	sales_count += 1
	reputation += Economy.reputation_gain(quality)
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	EventBus.message_sent.emit(
		"%s, %s işini %d altına aldı." % [order.customer_name, Quality.label(quality), price],
		"ok"
	)
	return {"ok": true, "gold": price, "quality": quality}


func upgrade_anvil() -> bool:
	if not can_upgrade_anvil():
		if anvil_upgrade_cost() < 0:
			EventBus.message_sent.emit("Örs zaten en yüksek seviyede.", "error")
		else:
			EventBus.message_sent.emit("Örs yükseltmesi için %d altın gerekir." % anvil_upgrade_cost(), "error")
		return false
	var nxt := next_anvil_tier()
	var cost := int(nxt.get("cost", 0))
	gold -= cost
	anvil_level = int(nxt.get("level", anvil_level + 1))
	EventBus.gold_changed.emit(gold)
	EventBus.anvil_changed.emit(anvil_level)
	EventBus.message_sent.emit(
		"Örs Sv.%d (%s)! Fire azaldı, isabet penceresi genişledi, ısı daha yavaş kaçar." % [
			anvil_level, String(nxt.get("name", "Örs"))
		],
		"ok"
	)
	return true
