class_name MissionEvent
extends RefCounted
## Gebeurt één keer in een missie, zodra aan een voorwaarde is voldaan: een
## radiobericht, een actie in de simulatie, of allebei.

var message: RadioMessage
var is_done: bool = false
## Seconden sinds de voorwaarde voor het eerst klopte, of -1.
var waited: float = -1.0

## Krijgt de simulatie en geeft true als het zover is.
var _condition: Callable
## Krijgt de simulatie. Mag leeg zijn.
var _action: Callable
var _delay: float


func _init(
	condition: Callable, delay: float, radio: RadioMessage, action: Callable = Callable()
) -> void:
	_condition = condition
	_delay = delay
	message = radio
	_action = action


## Geeft true op het moment dat het gebeurt.
func update(simulation: Simulation, delta: float) -> bool:
	if is_done:
		return false
	if waited < 0.0:
		if not _condition.call(simulation):
			return false
		waited = 0.0
	else:
		waited += delta
	if waited < _delay:
		return false
	is_done = true
	if _action.is_valid():
		_action.call(simulation)
	return true
