class_name LocalOrderSource
extends OrderSource
## Generates warrior customers who want an unlocked recipe.

var _warriors: Array = []
var _index: int = 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	var path := "res://data/customers.json"
	if FileAccess.file_exists(path):
		var raw := FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("warriors"):
			_warriors = parsed["warriors"]
	if _warriors.is_empty():
		_warriors = [{"name": "Alparslan", "title": "Sipahi"}]


func has_pending() -> bool:
	return not GameState.day_is_over()


func next_order() -> Order:
	if GameState.day_is_over():
		return null
	var entry: Dictionary = _warriors[_index % _warriors.size()]
	_index += 1
	var ids: Array = GameState.unlocked_ids()
	var recipe_id := "short_sword"
	if ids.size() == 1:
		recipe_id = String(ids[0])
	elif ids.size() > 1:
		# Often the basic recipe, sometimes a newly unlocked one.
		if _rng.randf() < 0.55:
			recipe_id = String(ids[0])
		else:
			recipe_id = String(ids[_rng.randi_range(0, ids.size() - 1)])
	# Never ask for something the player cannot pay for (soft-lock guard).
	if not GameState.order_is_doable(recipe_id):
		var alt := GameState.affordable_recipe()
		recipe_id = alt if alt != "" else "short_sword"
	var order := Order.new()
	order.customer_name = String(entry.get("name", "Savaşçı"))
	order.customer_title = String(entry.get("title", ""))
	order.recipe_id = recipe_id
	order.urgency = 0.0
	order.patience = 1.0
	order.source = "shop_day"
	return order
