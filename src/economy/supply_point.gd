class_name SupplyPoint
extends RefCounted
## Voorraad op de kaart waar vrachtwagens laden. Iedereen mag hem gebruiken. Hij
## vult zichzelf langzaam aan, zodat een verre plek altijd wat blijft opleveren.

const FOOTPRINT: Vector2i = Vector2i(2, 2)
## Aanvulling per seconde.
const GROWTH: float = 12.0
## Onder deze hoeveelheid loont een rit niet en heet de voorraad leeg.
const MIN_LOAD: int = 100

var cell: Vector2i
var amount: int
var initial_amount: int

var _growth: float = 0.0


func _init(at_cell: Vector2i, supplies: int) -> void:
	cell = at_cell
	amount = supplies
	initial_amount = supplies


func get_area() -> Rect2i:
	return Rect2i(cell, FOOTPRINT)


func is_empty() -> bool:
	return amount < MIN_LOAD


func grow(delta: float) -> void:
	if amount >= initial_amount:
		_growth = 0.0
		return
	_growth += GROWTH * delta
	var whole: int = floori(_growth)
	amount = mini(initial_amount, amount + whole)
	_growth -= whole


func take(wanted: int) -> int:
	var taken: int = mini(wanted, amount)
	amount -= taken
	return taken
