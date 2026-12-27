class_name OrderQueue
extends RefCounted
## Bevelen achter elkaar. Elke unit gaat verder zodra hij zelf klaar is met het vorige bevel.

## Kijken of iemand klaar is, gebeurt om de paar tikken.
const INTERVAL: int = 5
const MAX_ORDERS: int = 20

## Voert een bevel uit voor één unit.
var _start_order: Callable
var _map: MapData
var _grid: UnitGrid


func _init(start_order: Callable, map: MapData, grid: UnitGrid) -> void:
	_start_order = start_order
	_map = map
	_grid = grid


static func can_queue(command: Command) -> bool:
	return (
		command is MoveCommand or command is AttackMoveCommand or command is AttackCommand
		or command is UnloadCommand or command is EnterCommand
	)


## Of een unit niets meer te doen heeft van een eerder bevel.
static func is_ready(unit: Unit) -> bool:
	return (
		unit.movement.is_idle() and unit.boarding == null and unit.entering == null and not unit.is_unloading
		and not unit.combat.is_assaulting() and not unit.combat.is_pursuing
	)


func add(command: Command, order_id: int) -> void:
	if command is MoveCommand:
		_add_places(
			QueuedOrder.Kind.MOVE, command.units, (command as MoveCommand).goal, order_id
		)
	elif command is AttackMoveCommand:
		_add_places(
			QueuedOrder.Kind.ADVANCE, command.units.filter(Simulation.can_advance),
			(command as AttackMoveCommand).goal, order_id
		)
	elif command is AttackCommand:
		var target: Entity = (command as AttackCommand).target
		for unit: Unit in command.units:
			if unit.type.weapon != null:
				_append(unit, QueuedOrder.Kind.ATTACK, Vector2i(target.position.round()), target)
	elif command is EnterCommand:
		var house: Obstacle = (command as EnterCommand).house
		for unit: Unit in command.units:
			_append(unit, QueuedOrder.Kind.ENTER, Vector2i(house.position.round()), house)
	elif command is UnloadCommand:
		for unit: Unit in command.units:
			if unit.type.seats > 0:
				_append(unit, QueuedOrder.Kind.UNLOAD, _get_last_goal(unit))


func tick(units: Array[Unit], tick_count: int) -> void:
	if tick_count % INTERVAL != 0:
		return
	for unit: Unit in units:
		if not unit.orders.is_empty() and is_ready(unit):
			_start_order.call(unit, unit.orders.pop_front())


func _add_places(
	kind: QueuedOrder.Kind, units: Array[Unit], goal: Vector2i, order_id: int
) -> void:
	var places: Dictionary[Unit, Vector2i] = Formation.assign(units, goal, _map, _grid)
	for unit: Unit in places:
		var order: QueuedOrder = _append(unit, kind, goal)
		order.cell = places[unit]
		order.order_id = order_id


func _append(
	unit: Unit, kind: QueuedOrder.Kind, goal: Vector2i, target: Entity = null
) -> QueuedOrder:
	var order: QueuedOrder = QueuedOrder.new()
	order.kind = kind
	order.goal = goal
	order.target = target
	if unit.orders.size() < MAX_ORDERS:
		unit.orders.append(order)
	return order


static func _get_last_goal(unit: Unit) -> Vector2i:
	if not unit.orders.is_empty():
		return unit.orders[-1].goal
	return unit.movement.target if unit.movement.has_target else unit.get_cell()
