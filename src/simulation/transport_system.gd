class_name TransportSystem
extends RefCounted
## Soldaten die in een halftrack stappen en er weer uit. Aan boord staan ze niet
## op de kaart; hun toestand reist mee in Unit.passengers.

const BOARD_DISTANCE: float = 2.1
const RETRY_INTERVAL: int = 20
## Tikken tussen twee soldaten die uitstappen.
const UNLOAD_INTERVAL: int = 4
## Wat er van de conditie overblijft als het voertuig vernietigd wordt.
const CRASH_SHARE: float = 0.5

var _movement: MovementSystem
## Haalt een unit van de kaart, zonder dat hij gesneuveld is.
var _leave_map: Callable
## Zet een unit naast een cel op de kaart. Geeft false als er geen plek is.
var _enter_map: Callable


func _init(movement: MovementSystem, leave_map: Callable, enter_map: Callable) -> void:
	_movement = movement
	_leave_map = leave_map
	_enter_map = enter_map


static func can_board(unit: Unit, transport: Unit) -> bool:
	return (
		unit.is_on_foot() and transport.type.seats > 0 and unit.team == transport.team
		and not transport.combat.is_dead()
	)


func order_boarding(unit: Unit, transport: Unit) -> void:
	unit.combat.clear_target()
	unit.combat.stop_assault()
	unit.boarding = transport
	_movement.set_target(unit, transport.get_cell(), 0)


func tick(units: Array[Unit], tick_count: int) -> void:
	for unit: Unit in units.duplicate():
		if unit.boarding != null:
			_approach(unit, tick_count)
		elif unit.is_unloading and tick_count % UNLOAD_INTERVAL == 0:
			_unload_next(unit)


## Bij een vernietigd transport springt iedereen eruit, gewond.
func bail_out(transport: Unit) -> void:
	for passenger: Unit in transport.passengers:
		passenger.combat.health *= CRASH_SHARE
		_put_down(passenger, transport)
	transport.passengers.clear()


func _approach(unit: Unit, tick_count: int) -> void:
	var transport: Unit = unit.boarding
	var is_full: bool = transport.passengers.size() >= transport.type.seats
	if transport.combat.is_dead() or is_full:
		unit.boarding = null
		_movement.halt(unit)
		return
	if unit.movement.is_stepping:
		return
	if unit.position.distance_to(transport.position) <= BOARD_DISTANCE:
		take_aboard(unit, transport)
	elif unit.movement.is_idle() or tick_count % RETRY_INTERVAL == 0:
		_movement.set_target(unit, transport.get_cell(), 0)


## Meteen aan boord, zonder erheen te lopen.
func take_aboard(unit: Unit, transport: Unit) -> void:
	unit.boarding = null
	unit.patient = null
	unit.is_holding = false
	unit.orders.clear()
	unit.combat.clear_target()
	unit.combat.stop_assault()
	unit.combat.dig_progress = 0.0
	unit.combat.is_aboard = true
	transport.is_unloading = false
	transport.passengers.append(unit)
	_leave_map.call(unit)


func _unload_next(transport: Unit) -> void:
	if transport.passengers.is_empty():
		transport.is_unloading = false
	elif not transport.movement.is_stepping and _put_down(transport.passengers[0], transport):
		transport.passengers.remove_at(0)


func _put_down(passenger: Unit, transport: Unit) -> bool:
	passenger.combat.is_aboard = false
	if _enter_map.call(passenger, transport.get_cell()):
		return true
	passenger.combat.is_aboard = true
	return false
