class_name OrderSource
extends RefCounted
## Abstraction over who places orders.
## LocalOrderSource feeds the single-player shop.
## A later LiveOrderSource can implement the same two methods
## and turn comments/gifts into Order objects — the shop does not change.


func has_pending() -> bool:
	return false


func next_order() -> Order:
	return null
