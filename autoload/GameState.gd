extends Node
## Run state: inventory, anvil, reputation, days, recipe unlocks, tutorial.

const STARTING_GOLD := 50
const TUTORIAL_DONE := 5
const SAVE_PATH := "user://kilichane_save.json"

var gold: int = STARTING_GOLD
var materials: Dictionary = {"iron": 0, "copper": 0, "coal": 0, "steel": 0}
var stock: Array = []
var anvil_level: int = 1
var reputation: int = 0
var sales_count: int = 0
var last_quality: String = ""
var recipes: Array = []
var materials_meta: Dictionary = {}
var anvil_tiers: Array = []
var rng := RandomNumberGenerator.new()

var day: int = 1
var customers_today: int = 0
var customers_per_day: int = 4
var day_income: int = 0
var day_expenses: int = 0
var day_qualities: Array = []
var selected_recipe: String = "short_sword"
var tutorial_step: int = 0
var unlocked: Dictionary = {}
var newly_unlocked: Array = []
## Story: current chapter (1-5, 6 = epilogue), last chapter card shown.
var chapter: int = 1
var chapter_seen: int = 0
var story: Dictionary = {}
## Per-recipe sale counts and visit memory of each named customer.
var sold: Dictionary = {}
var visits: Dictionary = {}
## One piece of every recipe type sold so far, shown on the counter.
var showcase: Array = []
## Last finished pieces (newest last) — they fill the weapon rack.
var forged_log: Array = []
var credit_given: int = 0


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
	var st: Variant = _load_json("res://data/story.json")
	if typeof(st) == TYPE_DICTIONARY:
		story = st


func reset_run() -> void:
	gold = STARTING_GOLD
	materials = {"iron": 0, "copper": 0, "coal": 0, "steel": 0}
	stock.clear()
	anvil_level = 1
	reputation = 0
	sales_count = 0
	last_quality = ""
	day = 1
	customers_today = 0
	customers_per_day = 4
	day_income = 0
	day_expenses = 0
	day_qualities.clear()
	selected_recipe = "short_sword"
	tutorial_step = 0
	newly_unlocked.clear()
	unlocked.clear()
	chapter = 1
	chapter_seen = 0
	sold.clear()
	visits.clear()
	showcase.clear()
	forged_log.clear()
	credit_given = 0
	_rebuild_unlocks(false)
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	EventBus.anvil_changed.emit(anvil_level)
	EventBus.day_started.emit(day)
	EventBus.tutorial_changed.emit(tutorial_step)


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
	return bool(unlocked.get(id, false))


func unlocked_ids() -> Array:
	var out: Array = []
	for r in recipes:
		var id := String(r.get("id", ""))
		if is_unlocked(id):
			out.append(id)
	return out


func _rebuild_unlocks(announce: bool) -> void:
	for r in recipes:
		var id := String(r.get("id", ""))
		var was := bool(unlocked.get(id, false))
		# Unlocks are permanent within a run (a reputation dip never re-locks a weapon).
		var now := was or _eval_unlock(r.get("unlock", {}), id, bool(r.get("unlocked", false)))
		unlocked[id] = now
		if announce and now and not was:
			newly_unlocked.append(id)
			EventBus.recipe_unlocked.emit(id)
			EventBus.message_sent.emit("Yeni silah: %s" % recipe_name(id), "story")


func _eval_unlock(cond: Variant, id: String, json_flag: bool) -> bool:
	if json_flag:
		return true
	if typeof(cond) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = cond
	var typ := String(d.get("type", ""))
	match typ:
		"start":
			return true
		"sales":
			return sales_count >= int(d.get("count", 0))
		"anvil":
			return anvil_level >= int(d.get("level", 1))
		"chapter":
			return chapter >= int(d.get("level", 1))
		"reputation":
			return reputation >= int(d.get("value", 0))
		"recipe":
			return is_unlocked(String(d.get("id", "")))
		"and":
			for c in d.get("all", []):
				if not _eval_unlock(c, id, false):
					return false
			return true
		"or":
			for c in d.get("any", []):
				if _eval_unlock(c, id, false):
					return true
			return false
		_:
			return false


func advance_tutorial(step: int) -> void:
	if step > tutorial_step and tutorial_step < TUTORIAL_DONE:
		tutorial_step = mini(step, TUTORIAL_DONE)
		EventBus.tutorial_changed.emit(tutorial_step)


## Locked weapons in progression order: [{id, name, text}].
func locked_recipes() -> Array:
	var out: Array = []
	for r in recipes:
		var id := String(r.get("id", ""))
		if not is_unlocked(id):
			out.append({"id": id, "name": String(r.get("name", id)), "text": String(r.get("unlock_text", ""))})
	return out


func next_lock_hint() -> String:
	var l := locked_recipes()
	if l.is_empty():
		return "Tüm silahlar açık."
	return "Sıradaki silah: %s – %s." % [l[0]["name"], l[0]["text"]]


func iron() -> int:
	return int(materials.get("iron", 0))


func copper() -> int:
	return int(materials.get("copper", 0))


func coal() -> int:
	return int(materials.get("coal", 0))


func steel() -> int:
	return int(materials.get("steel", 0))


func swords_of(id: String = "short_sword") -> int:
	var n := 0
	for item in stock:
		if String(item.get("recipe_id", "")) == id:
			n += 1
	return n


func stock_count() -> int:
	return stock.size()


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
		"level": lv, "name": "Örs", "window": 0.18, "heat_decay": 0.14,
		"waste": 0.15, "heat_sweet": [0.55, 0.85], "period": 1.15,
		"bellows_power": 0.12, "max_quality": Quality.IYI, "cost": 0,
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


func material_price(id: String) -> int:
	var meta: Dictionary = materials_meta.get(id, {})
	return int(meta.get("buy_price", 5))


func copper_unlocked() -> bool:
	return anvil_level >= 2 or sales_count >= 4


func coal_unlocked() -> bool:
	return anvil_level >= 2


func can_smelt_steel() -> bool:
	return anvil_level >= 3 and iron() >= 2 and coal() >= 1


func smelt_steel() -> bool:
	if not can_smelt_steel():
		EventBus.message_sent.emit("Çelik için Örs Sv.3, 2 demir ve 1 kömür gerekir.", "error")
		return false
	materials["iron"] = iron() - 2
	materials["coal"] = coal() - 1
	materials["steel"] = steel() + 1
	EventBus.inventory_changed.emit()
	EventBus.message_sent.emit("Çelik külçe eritildi.", "ok")
	save_game()
	return true


func can_buy(mat: String) -> bool:
	if mat == "copper" and not copper_unlocked():
		return false
	if mat == "coal" and not coal_unlocked():
		return false
	if mat == "steel":
		return false
	return gold >= material_price(mat)


func buy_material(mat: String) -> bool:
	if not can_buy(mat):
		EventBus.message_sent.emit("Bunu şimdi alamazsın.", "error")
		return false
	var price := material_price(mat)
	gold -= price
	materials[mat] = int(materials.get(mat, 0)) + 1
	day_expenses += price
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	var pretty := String(materials_meta.get(mat, {}).get("name", mat))
	EventBus.message_sent.emit("%s alındı (−%d altın)." % [pretty, price], "ok")
	if mat == "iron" and iron() >= 2:
		advance_tutorial(1)
	save_game()
	return true


func buy_iron() -> bool:
	return buy_material("iron")


func iron_price() -> int:
	return material_price("iron")


func can_buy_iron() -> bool:
	return can_buy("iron")


## True when the player holds the piece or can still buy what it needs.
func can_afford_recipe(recipe_id: String) -> bool:
	if has_item(recipe_id):
		return true
	var inputs: Dictionary = recipe(recipe_id).get("inputs", {})
	var cost := 0
	for k in inputs.keys():
		var missing := maxi(int(inputs[k]) - int(materials.get(k, 0)), 0)
		if missing > 0 and ((String(k) == "copper" and not copper_unlocked()) or (String(k) == "coal" and not coal_unlocked())):
			return false  # that ore is not on sale yet
		if String(k) == "steel":
			if missing > 0 and anvil_level < 3:
				return false  # steel can only be smelted from Örs Sv.3
			cost += missing * (2 * material_price("iron") + material_price("coal"))
		else:
			cost += missing * material_price(String(k))
	return cost <= gold


## True when nothing can be sold or forged and the gold can't buy the starter piece.
func is_stuck() -> bool:
	if stock_count() > 0:
		return false
	for id in unlocked_ids():
		if can_forge(String(id)):
			return false
	return not can_afford_recipe("short_sword")


## Halil sells 2 iron on credit when the player is stuck (no gold, no ore, no stock).
func rescue_if_stuck() -> bool:
	if not is_stuck():
		return false
	var need: Dictionary = recipe("short_sword").get("inputs", {"iron": 2})
	for k in need.keys():
		materials[k] = int(materials.get(k, 0)) + int(need[k])
	credit_given += 1
	EventBus.inventory_changed.emit()
	save_game()
	return true


## Highest-priced piece in the bag (any recipe); {} when the bag is empty.
func best_stock_item() -> Dictionary:
	var best: Dictionary = {}
	var best_price := -1
	for item in stock:
		var rid := String(item.get("recipe_id", ""))
		var price := Economy.sale_price(int(recipe(rid).get("base_price", 0)), String(item.get("quality", Quality.NORMAL)))
		if price > best_price:
			best_price = price
			best = item
	return best


## Cheapest unlocked recipe the player can pay for right now ("" if none).
func affordable_recipe() -> String:
	var pick := ""
	var pick_price := 1 << 30
	for id in unlocked_ids():
		var rid := String(id)
		if not can_afford_recipe(rid):
			continue
		var price := int(recipe(rid).get("base_price", 0))
		if rid == "short_sword":
			return rid
		if price < pick_price:
			pick_price = price
			pick = rid
	return pick


## True when this order can be finished: the piece is in the bag, or it can be
## forged from what the player holds / can still buy.
func order_is_doable(recipe_id: String) -> bool:
	return has_item(recipe_id) or can_forge(recipe_id) or can_afford_recipe(recipe_id)


## Progress guarantee. Called for every new customer and every state change.
## Returns "" when the order is fine, else the exit that was taken:
##   "stock"  – the customer takes what is in the bag ("Elindekini alırım.")
##   "swap"   – the customer asks for something the player can make
##   "credit" – Halil lends iron and the order becomes the starter piece
func ensure_progress(order: Order) -> String:
	if order == null:
		return "credit" if rescue_if_stuck() else ""
	if order_is_doable(order.recipe_id):
		return ""
	if stock_count() > 0:
		order.recipe_id = String(best_stock_item().get("recipe_id", "short_sword"))
		return "stock"
	var alt := affordable_recipe()
	if alt != "":
		order.recipe_id = alt
		return "swap"
	order.recipe_id = "short_sword"
	rescue_if_stuck()
	return "credit"


## Why "Teslim" is off (for the tooltip). "" when delivery is possible.
func deliver_hint(order: Order) -> String:
	if order == null:
		return "Müşteri yok."
	if has_item(order.recipe_id):
		return ""
	var want := recipe_name(order.recipe_id)
	if stock.is_empty():
		return "Müşteri %s istiyor. Çantan boş: önce dövmelisin." % want
	var counts := {}
	for item in stock:
		var n := recipe_name(String(item.get("recipe_id", "")))
		counts[n] = int(counts.get(n, 0)) + 1
	var bits: PackedStringArray = []
	for k in counts.keys():
		bits.append("%s ×%d" % [k, counts[k]])
	return "Müşteri %s istiyor; çantanda %s var. Doğru işi döv ya da müşteriyi gönder." % [want, ", ".join(bits)]


## Always-available exit: send the customer away. Costs a point of reputation.
func reject_order(order: Order) -> Dictionary:
	if order == null:
		return {"ok": false}
	var lost := 1 if reputation > 0 else 0
	reputation -= lost
	customers_today += 1
	EventBus.inventory_changed.emit()
	EventBus.message_sent.emit(
		"%s gönderildi.%s" % [order.customer_name, "  İtibar −1" if lost > 0 else ""], "error")
	save_game()
	return {"ok": true, "lost": lost, "day_done": customers_today >= customers_per_day}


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
		save_game()
		return result
	stock.append({"recipe_id": recipe_id, "quality": quality})
	forged_log.append(recipe_id)
	while forged_log.size() > 8:
		forged_log.pop_front()
	EventBus.inventory_changed.emit()
	EventBus.message_sent.emit(
		"%s dövüldü — %s." % [recipe_name(recipe_id), Quality.label(quality)],
		"ok"
	)
	EventBus.forge_finished.emit(recipe_id, quality, false)
	advance_tutorial(3)
	save_game()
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
	var rep_gain := Economy.reputation_gain(quality)
	reputation += rep_gain
	sold[order.recipe_id] = int(sold.get(order.recipe_id, 0)) + 1
	if not showcase.has(order.recipe_id):
		showcase.append(order.recipe_id)
	visits[order.customer_name] = {
		"n": int(visits.get(order.customer_name, {}).get("n", 0)) + 1,
		"q": quality,
	}
	day_income += price
	day_qualities.append(quality)
	customers_today += 1
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	var rep_txt := "  İtibar +%d" % rep_gain if rep_gain > 0 else ""
	EventBus.message_sent.emit(
		"%s: %s, +%d altın.%s" % [order.customer_name, Quality.label(quality), price, rep_txt],
		"ok"
	)
	_rebuild_unlocks(true)
	advance_tutorial(4)
	check_story()
	save_game()
	return {"ok": true, "gold": price, "quality": quality, "day_done": customers_today >= customers_per_day}


func day_is_over() -> bool:
	return customers_today >= customers_per_day


func day_summary() -> Dictionary:
	var avg_label := "—"
	if day_qualities.size() > 0:
		var acc := 0.0
		for q in day_qualities:
			acc += Quality.multiplier(String(q))
		var avg := acc / float(day_qualities.size())
		avg_label = "%.2f" % avg
	return {
		"day": day,
		"sales": customers_today,
		"income": day_income,
		"expenses": day_expenses,
		"net": day_income - day_expenses,
		"average": avg_label,
		"gold": gold,
		"anvil_cost": anvil_upgrade_cost(),
		"unlocks": newly_unlocked.duplicate(),
	}


func start_next_day() -> void:
	day += 1
	customers_today = 0
	day_income = 0
	day_expenses = 0
	day_qualities.clear()
	newly_unlocked.clear()
	# Vitrin hissi: örs 2'den sonra günde 4 müşteri.
	customers_per_day = 5 if anvil_level >= 2 else 4
	if tutorial_step >= 4:
		advance_tutorial(TUTORIAL_DONE)
	EventBus.day_started.emit(day)
	EventBus.inventory_changed.emit()
	save_game()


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
	day_expenses += cost
	anvil_level = int(nxt.get("level", anvil_level + 1))
	EventBus.gold_changed.emit(gold)
	EventBus.anvil_changed.emit(anvil_level)
	# Announce the upgrade first so the celebration toast leads the queue;
	# unlock lines follow one-at-a-time instead of stacking on the anvil.
	EventBus.message_sent.emit(
		"Örs Sv.%d (%s)! Pencere genişledi." % [
			anvil_level, String(nxt.get("name", "Örs"))
		],
		"ok"
	)
	_rebuild_unlocks(true)
	check_story()
	save_game()
	return true


func select_recipe(id: String) -> void:
	if not is_unlocked(id):
		return
	selected_recipe = id
	EventBus.recipe_selected.emit(id)



# ------------------------------------------------------------------ story ---
func chapter_data(ch: int = -1) -> Dictionary:
	var c := chapter if ch < 0 else ch
	for d in story.get("chapters", []):
		if int(d.get("id", 0)) == c:
			return d
	return {}


func chapter_count() -> int:
	return (story.get("chapters", []) as Array).size()


func _story_cond(cond: Variant) -> bool:
	if typeof(cond) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = cond
	match String(d.get("type", "")):
		"sales":
			return sales_count >= int(d.get("count", 0))
		"anvil":
			return anvil_level >= int(d.get("level", 1))
		"reputation":
			return reputation >= int(d.get("value", 0))
		"sold":
			return int(sold.get(String(d.get("id", "")), 0)) >= int(d.get("count", 1))
		"and":
			for sub in d.get("all", []):
				if not _story_cond(sub):
					return false
			return true
	return false


## Advance through every chapter whose goal is met (one save, one signal).
func check_story() -> void:
	var moved := false
	while chapter <= chapter_count():
		var d := chapter_data()
		if d.is_empty() or not _story_cond(d.get("check", {})):
			break
		chapter += 1
		moved = true
	if moved:
		_rebuild_unlocks(true)  # chapter-gated weapons open with the chapter
		EventBus.chapter_changed.emit(chapter)


func chapter_goal_text() -> String:
	if chapter > chapter_count():
		return "Usta İşareti senin. Demirköprü'nün ustası Nesli."
	var d := chapter_data()
	return "Bölüm %d: %s · Hedef: %s" % [chapter, String(d.get("title", "")), String(d.get("goal", ""))]


## A short line from a returning customer, or "" on a first visit.
func returning_line(customer: String) -> String:
	var v: Dictionary = visits.get(customer, {})
	if int(v.get("n", 0)) <= 0:
		return ""
	var pool: Dictionary = story.get("returning", {}).get(customer, {})
	if pool.is_empty():
		return ""
	var q := String(v.get("q", ""))
	var key := "normal"
	if q == Quality.IYI or q == Quality.MUKEMMEL:
		key = "good"
	elif q == Quality.KOTU:
		key = "bad"
	var lines: Array = pool.get(key, pool.get("normal", []))
	if lines.is_empty():
		return ""
	return String(lines[(int(v.get("n", 1)) - 1) % lines.size()])


func mark_chapter_seen() -> void:
	chapter_seen = chapter
	save_game()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func delete_save() -> void:
	if has_save():
		var dir := DirAccess.open("user://")
		if dir:
			dir.remove("kilichane_save.json")


func save_game() -> void:
	var data := {
		"v": 1,
		"gold": gold,
		"materials": materials.duplicate(),
		"stock": stock.duplicate(true),
		"anvil_level": anvil_level,
		"reputation": reputation,
		"sales_count": sales_count,
		"last_quality": last_quality,
		"day": day,
		"customers_today": customers_today,
		"customers_per_day": customers_per_day,
		"day_income": day_income,
		"day_expenses": day_expenses,
		"day_qualities": day_qualities.duplicate(),
		"selected_recipe": selected_recipe,
		"tutorial_step": tutorial_step,
		"unlocked": unlocked.duplicate(),
		"chapter": chapter,
		"chapter_seen": chapter_seen,
		"sold": sold.duplicate(),
		"visits": visits.duplicate(true),
		"showcase": showcase.duplicate(),
		"forged_log": forged_log.duplicate(),
		"credit_given": credit_given,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Kayıt yazılamadı: %s" % SAVE_PATH)
		return
	f.store_string(JSON.stringify(data))


func load_game() -> bool:
	if not has_save():
		return false
	var raw := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	gold = int(data.get("gold", STARTING_GOLD))
	var mats: Variant = data.get("materials", {})
	if typeof(mats) == TYPE_DICTIONARY:
		materials = {"iron": 0, "copper": 0, "coal": 0, "steel": 0}
		for k in mats.keys():
			materials[String(k)] = int(mats[k])
	var st: Variant = data.get("stock", [])
	stock = []
	if typeof(st) == TYPE_ARRAY:
		for item in st:
			if typeof(item) == TYPE_DICTIONARY:
				stock.append(item)
	anvil_level = int(data.get("anvil_level", 1))
	reputation = int(data.get("reputation", 0))
	sales_count = int(data.get("sales_count", 0))
	last_quality = String(data.get("last_quality", ""))
	day = int(data.get("day", 1))
	customers_today = int(data.get("customers_today", 0))
	customers_per_day = int(data.get("customers_per_day", 4))
	day_income = int(data.get("day_income", 0))
	day_expenses = int(data.get("day_expenses", 0))
	day_qualities = []
	var dq: Variant = data.get("day_qualities", [])
	if typeof(dq) == TYPE_ARRAY:
		for q in dq:
			day_qualities.append(String(q))
	selected_recipe = String(data.get("selected_recipe", "short_sword"))
	tutorial_step = int(data.get("tutorial_step", 0))
	unlocked.clear()  # old saves: unlocks are re-derived from the current rules
	chapter = int(data.get("chapter", 1))
	chapter_seen = int(data.get("chapter_seen", chapter))
	sold.clear()
	var so: Variant = data.get("sold", {})
	if typeof(so) == TYPE_DICTIONARY:
		for k in so.keys():
			sold[String(k)] = int(so[k])
	visits.clear()
	var vi: Variant = data.get("visits", {})
	if typeof(vi) == TYPE_DICTIONARY:
		for k in vi.keys():
			if typeof(vi[k]) == TYPE_DICTIONARY:
				visits[String(k)] = {"n": int(vi[k].get("n", 0)), "q": String(vi[k].get("q", ""))}
	showcase.clear()
	var sc: Variant = data.get("showcase", [])
	if typeof(sc) == TYPE_ARRAY:
		for id in sc:
			showcase.append(String(id))
	forged_log.clear()
	var fl: Variant = data.get("forged_log", [])
	if typeof(fl) == TYPE_ARRAY:
		for id in fl:
			forged_log.append(String(id))
	credit_given = int(data.get("credit_given", 0))
	_rebuild_unlocks(false)
	if not is_unlocked(selected_recipe):
		selected_recipe = "short_sword"
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	EventBus.anvil_changed.emit(anvil_level)
	EventBus.day_started.emit(day)
	EventBus.tutorial_changed.emit(tutorial_step)
	return true
