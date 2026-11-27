extends Node
## Global, one-way signals so scenes stay loosely coupled.

signal gold_changed(amount: int)
signal inventory_changed
signal anvil_changed(level: int)
signal message_sent(text: String, kind: String)
signal order_changed
signal forge_started(recipe_id: String)
signal forge_finished(recipe_id: String, quality: String, wasted: bool)
