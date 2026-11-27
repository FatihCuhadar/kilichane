class_name LocalOrderSource
extends OrderSource
## Generates warrior customers who want the slice recipe (Kısa Kılıç).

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
	return true


func next_order() -> Order:
	var entry: Dictionary = _warriors[_index % _warriors.size()]
	_index += 1
	var order := Order.new()
	order.customer_name = String(entry.get("name", "Savaşçı"))
	order.customer_title = String(entry.get("title", ""))
	order.recipe_id = "short_sword"
	order.urgency = 0.0
	order.patience = 1.0
	order.source = "shop_day"
	return order
