class_name GameSaver
extends Node
## Bewaart het lopende spel, op verzoek en om de paar minuten vanzelf.

const INTERVAL_SECONDS: float = 180.0
## Een net begonnen spel overschrijft het vorige automatisch opgeslagen spel niet.
const MINIMUM_SECONDS: float = 60.0

var play_seconds: float = 0.0
## Tijdens de prestatietest of na afloop valt er niets op te slaan.
var is_blocked: bool = false
## Gaat mee in het opgeslagen spel, zodat het verslag na afloop compleet is.
var report: BattleReport

var _scenario: Scenario
var _simulation: Simulation
var _enemy: AiPlayer
var _mission: MissionRunner
var _guide: TutorialGuide
var _selection: Selection
var _camera: RtsCamera
var _last_saved: float = 0.0


func setup(
	scenario: Scenario,
	simulation: Simulation,
	enemy: AiPlayer,
	mission: MissionRunner,
	guide: TutorialGuide,
	selection: Selection,
	camera: RtsCamera
) -> void:
	_scenario = scenario
	_simulation = simulation
	_enemy = enemy
	_mission = mission
	_guide = guide
	_selection = selection
	_camera = camera


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_automatically()


## Na elke simulatietik aanroepen.
func advance(delta: float) -> void:
	play_seconds += delta
	if play_seconds - _last_saved >= INTERVAL_SECONDS:
		save_automatically()


func can_save() -> bool:
	return _scenario != null and not _scenario.get_key().is_empty() and not is_blocked


func save_automatically() -> void:
	if can_save() and play_seconds >= MINIMUM_SECONDS and play_seconds > _last_saved:
		save(SaveGames.AUTOMATIC)
	_last_saved = play_seconds


func save(slot: String) -> bool:
	return can_save() and SaveGames.write(slot, create_header(), create_state())


func create_state() -> Dictionary:
	var writer: SimulationWriter = SimulationWriter.new(_simulation)
	var groups: Dictionary = {}
	for number: int in _selection.groups:
		groups[number] = _write_group(_selection.groups[number], writer)
	return {
		"seconds": play_seconds,
		"camera": _camera.position,
		"zoom": _camera.zoom.x,
		"objectives": _mission.objectives.map(func(goal: Objective) -> bool: return goal.is_done),
		"mission": _mission.get_state(),
		"report": report.get_state(),
		"tutorial": _guide.index,
		"groups": groups,
		"enemy": writer.write_ai(_enemy) if _enemy != null else {},
		"simulation": writer.write(),
	}


## Voor alles buiten de simulatie, die al door de reader is opgebouwd.
func restore(state: Dictionary, reader: SimulationReader) -> void:
	play_seconds = state["seconds"]
	_last_saved = play_seconds
	_camera.restore(state["camera"], state["zoom"])
	_mission.restore(state["mission"])
	_guide.index = state["tutorial"]
	report.restore(state.get("report", {}))
	for i: int in range(_mission.objectives.size()):
		_mission.objectives[i].is_done = state["objectives"][i]
	for number: int in state["groups"]:
		_selection.groups[number] = _read_group(state["groups"][number], reader)
	if _enemy != null:
		reader.restore_ai(_enemy, state["enemy"], _simulation)


## Een nummer per unit. Wie in een voertuig zit, staat er als voertuig en plaats, want
## passagiers hebben geen eigen nummer.
func _write_group(units: Array, writer: SimulationWriter) -> Array:
	var members: Array = []
	for unit: Unit in units:
		if not unit.combat.is_aboard:
			members.append(writer.get_id(unit))
			continue
		for vehicle: Unit in _simulation.units:
			var seat: int = vehicle.passengers.find(unit)
			if seat >= 0:
				members.append([writer.get_id(vehicle), seat])
	return members


static func _read_group(members: Array, reader: SimulationReader) -> Array:
	var units: Array = []
	for member: Variant in members:
		if member is Array:
			units.append((reader.get_entity(member[0]) as Unit).passengers[member[1]])
		else:
			units.append(reader.get_entity(member))
	return units


## Beschrijving van dit gevecht, voor een opgeslagen spel en voor het verslag.
func create_header() -> Dictionary:
	return {
		"scenario": _scenario.get_key(),
		"map": _scenario.get_map_hash(),
		"difficulty": int(_scenario.difficulty),
		"seconds": play_seconds,
		"date": Time.get_datetime_string_from_system(false, true),
		"version": ProjectSettings.get_setting("application/config/version", ""),
	}
