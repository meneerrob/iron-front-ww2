class_name OrderPath
extends Node2D
## Laat van de gekozen units zien welke bevelen nog komen: een lijn langs elke plek.

const WIDTH: float = 3.0
const ALPHA: float = 0.7
const DOT: float = 7.0

var _goals: Array[QueuedOrder] = []
var _from: PackedVector2Array = PackedVector2Array()


## Elk beeld aanroepen. Zonder bevelen in de wacht valt er niets te tekenen.
func update(units: Array[Unit]) -> void:
	var had_goals: bool = not _goals.is_empty()
	_goals = find_goals(units)
	_from = _get_start(units)
	if had_goals or not _goals.is_empty():
		queue_redraw()


## De langste rij bevelen in de groep; de anderen gaan langs dezelfde plekken.
static func find_goals(units: Array[Unit]) -> Array[QueuedOrder]:
	var longest: Array[QueuedOrder] = []
	for unit: Unit in units:
		if unit.orders.size() > longest.size():
			longest = unit.orders.duplicate()
	return longest


## Het midden van de groep, en waar die nu heen gaat.
func _get_start(units: Array[Unit]) -> PackedVector2Array:
	var center: Vector2 = Vector2.ZERO
	var target: Vector2 = Vector2.ZERO
	var count: int = 0
	for unit: Unit in units:
		if unit.orders.is_empty():
			continue
		count += 1
		center += unit.position
		target += Vector2(unit.movement.target) if unit.movement.has_target else unit.position
	if count == 0:
		return PackedVector2Array()
	return [IsoMath.ground_to_screen(center / count), IsoMath.ground_to_screen(target / count)]


func _draw() -> void:
	if _goals.is_empty() or _from.is_empty():
		return
	draw_line(_from[0], _from[1], Color(OrderMarker.MOVE_COLOR, ALPHA), WIDTH, true)
	var last: Vector2 = _from[1]
	for order: QueuedOrder in _goals:
		var is_attack: bool = order.kind in [QueuedOrder.Kind.ADVANCE, QueuedOrder.Kind.ATTACK]
		var color: Color = OrderMarker.ATTACK_COLOR if is_attack else OrderMarker.MOVE_COLOR
		var next: Vector2 = IsoMath.ground_to_screen(order.goal)
		draw_line(last, next, Color(color, ALPHA), WIDTH, true)
		draw_set_transform(next, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, DOT, Color(color, ALPHA))
		draw_set_transform(Vector2.ZERO)
		last = next
