extends Node
## Global, one-way signals so scenes stay loosely coupled.

signal gold_changed(amount: int)
signal inventory_changed
signal anvil_changed(level: int)
signal message_sent(text: String, kind: String)
signal order_changed
signal forge_started(recipe_id: String)
signal forge_finished(recipe_id: String, quality: String, wasted: bool)
signal recipe_unlocked(recipe_id: String)
signal day_ended(summary: Dictionary)
signal day_started(day: int)
signal tutorial_changed(step: int)
signal recipe_selected(recipe_id: String)
signal chapter_changed(chapter: int)
signal customer_spoke(name: String, line: String)
