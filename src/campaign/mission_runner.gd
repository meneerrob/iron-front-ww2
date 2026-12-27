class_name MissionRunner
extends RefCounted
## Volgt het verloop van een missie: doelen, gebeurtenissen en de afloop.

signal objective_reached(objective: Objective)
signal message_sent(message: RadioMessage)
signal finished(has_won: bool)

## Niet elke tik, want sommige voorwaarden lopen alle units langs.
const INTERVAL: int = 5
const COMMAND_INTERVAL: int = 40

var objectives: Array[Objective] = []
var is_finished: bool = false
## Alles wat er over de radio gezegd is, het oudste eerst.
var messages: Array[RadioMessage] = []

var _scenario: Scenario
var _simulation: Simulation
var _events: Array[MissionEvent] = []
var _ticks: int = 0


func _init(scenario: Scenario, simulation: Simulation) -> void:
	_scenario = scenario
	_simulation = simulation
	objectives = scenario.create_objectives()
	_events = scenario.create_events()


## Na elke simulatietik aanroepen.
func tick() -> void:
	_ticks += 1
	if is_finished or _ticks % INTERVAL != 0:
		return
	update_objectives()
	for event: MissionEvent in _events:
		if event.update(_simulation, INTERVAL * Simulation.TICK_SECONDS) and event.message != null:
			event.message.seconds = _simulation.get_seconds()
			messages.append(event.message)
			message_sent.emit(event.message)
	if _ticks % COMMAND_INTERVAL == 0:
		_scenario.command_enemy(_simulation)
	var outcome: Scenario.Outcome = _scenario.get_outcome(_simulation)
	if outcome != Scenario.Outcome.OPEN:
		is_finished = true
		finished.emit(outcome == Scenario.Outcome.WON)


func update_objectives() -> void:
	for objective: Objective in objectives:
		if objective.update(_simulation):
			objective_reached.emit(objective)


func get_status() -> MissionStatus:
	return _scenario.get_status(_simulation)


func get_state() -> Dictionary:
	return {
		"ticks": _ticks,
		"messages": messages.map(_write_message),
		"events": _events.map(
			func(event: MissionEvent) -> Array: return [event.is_done, event.waited]
		),
	}


func restore(state: Dictionary) -> void:
	_ticks = state["ticks"]
	messages.clear()
	for entry: Array in state.get("messages", []):
		var message: RadioMessage = RadioMessage.new(entry[0], entry[1])
		message.seconds = entry[2]
		messages.append(message)
	# Een ouder opgeslagen spel kent de nieuwste gebeurtenissen nog niet.
	for i: int in range(mini(_events.size(), state["events"].size())):
		_events[i].is_done = state["events"][i][0]
		_events[i].waited = state["events"][i][1]


static func _write_message(message: RadioMessage) -> Array:
	return [int(message.speaker), message.text, message.seconds]
