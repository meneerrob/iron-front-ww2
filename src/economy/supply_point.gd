class_name SupplyPoint
extends RefCounted
## Voorraad op de kaart waar vrachtwagens laden. Iedereen mag hem gebruiken.

const FOOTPRINT: Vector2i = Vector2i(2, 2)

var cell: Vector2i
var amount: int
var initial_amount: int


func _init(at_cell: Vector2i, supplies: int) -> void:
	cell = at_cell
	amount = supplies
	initial_amount = supplies


func get_area() -> Rect2i:
	return Rect2i(cell, FOOTPRINT)


func is_empty() -> bool:
	return amount <= 0


func take(wanted: int) -> int:
	var taken: int = mini(wanted, amount)
	amount -= taken
	return taken
