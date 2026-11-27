class_name Order
extends RefCounted
## A single customer request. source is "shop_day" now, "live" later.

var customer_name: String = ""
var customer_title: String = ""
var recipe_id: String = "short_sword"
var urgency: float = 0.0
var patience: float = 1.0
var source: String = "shop_day"


func request_label(recipe_name: String) -> String:
	if customer_title.is_empty():
		return "%s: %s ister." % [customer_name, recipe_name]
	return "%s (%s): %s ister." % [customer_name, customer_title, recipe_name]
