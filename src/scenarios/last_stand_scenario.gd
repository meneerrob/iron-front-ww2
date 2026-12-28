class_name LastStandScenario
extends MissionScenario
## Campagne, missie 4: verdedig Sainte-Marguerite tegen aanvalsgolven. Wie het
## plein te lang aan de vijand laat, verliest. Twee extra doelen maken het lichter: de
## oostelijke brug opblazen en de waarnemers van de artillerie uitschakelen.

const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const TRUCK: UnitType = preload("res://data/units/supply_truck.tres")
const US_MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const GERMAN_MORTAR: UnitType = preload("res://data/units/german_mortar.tres")
const PRESENT: Dictionary[String, BuildingType] = {
	"power": preload("res://data/buildings/power_plant.tres"),
	"depots": preload("res://data/buildings/supply_depot.tres"),
	"barracks": preload("res://data/buildings/barracks.tres"),
	"ammunition": preload("res://data/buildings/ammunition_depot.tres"),
	"posts": preload("res://data/buildings/mg_post.tres"),
	"guns": preload("res://data/buildings/gun_turret.tres"),
}

const CREDITS: int = 3000
const SQUARE: Rect2i = Rect2i(52, 46, 11, 11)
## Vlak voor het monument, want dat staat in het midden.
const SQUARE_CENTER: Vector2i = Vector2i(57, 52)
## De cellen van de oostelijke brug boven het water, en het gebied eromheen.
const BRIDGE: Rect2i = Rect2i(84, 50, 4, 2)
const BRIDGE_AREA: Rect2i = Rect2i(79, 45, 14, 12)
const BRIDGE_SECONDS: float = 120.0
## Tijd om van de brug af te komen.
const FUSE_SECONDS: float = 7.0
const OBSERVER_AREA: Rect2i = Rect2i(64, 5, 17, 14)
## Zo lang heeft de speler om het plein terug te nemen.
const LOSE_SECONDS: float = 45.0
const PREPARATION: float = 75.0
const WAVE_INTERVAL: float = 80.0
## Voor deze golf komen er Shermans te hulp.
const RELIEF_WAVE: int = 7
## Vijanden zo dicht bij het plein zoeken zelf het volgende doel.
const NEAR_SQUARE: float = 12.0
## Artillerie schiet vlak voor deze golven, op de plek met de meeste troepen.
const BARRAGE_WAVES: Array[int] = [2, 4, 6, 7, 9, 10, 11]
const BARRAGE_LEAD: float = 14.0
const BARRAGE_SECONDS: float = 9.0
const BARRAGE_RADIUS: float = 5.0
const BARRAGE_SHELLS: int = 12
const CLUSTER_RADIUS: float = 4.0
## Per golf: soldaten, pantserwagens, mortieren, Panzers.
const STRENGTH: Array[Vector4i] = [
	Vector4i(8, 0, 0, 0), Vector4i(8, 2, 0, 0), Vector4i(10, 2, 1, 1), Vector4i(12, 2, 1, 2),
	Vector4i(12, 3, 2, 2), Vector4i(14, 3, 2, 3), Vector4i(14, 3, 2, 4), Vector4i(14, 4, 3, 4),
	Vector4i(16, 4, 2, 4), Vector4i(16, 4, 2, 5), Vector4i(16, 4, 3, 5), Vector4i(20, 5, 2, 6),
]
const ENTRIES: Array[Array] = [
	["north"], ["east", "north"], ["east", "southeast"], ["north", "northwest"],
	["south", "southeast"], ["north", "east"], ["northwest", "south"],
	["north", "east", "southeast"], ["northwest", "east", "south"], ["north", "southeast", "south"],
	["north", "east", "southeast"], ["north", "northwest", "east", "southeast", "south"],
]

var _waves: Array[EnemyWave] = []


func get_key() -> String:
	return "last_stand"


func get_map_path() -> String:
	return "res://data/maps/last_stand.json"


func get_title() -> String:
	return "TOT DE LAATSTE MAN"


func get_date_line() -> String:
	return "15 juni 1944, Sainte-Marguerite"


## Avondrood met rook boven het dorp.
func get_mood() -> Mood:
	return Mood.create(Color(0.93, 0.75, 0.68), 0.2, Color(0.5, 0.34, 0.3), 0.12)


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'Ze komen, luitenant, en deze keer van alle kanten: het noorden, over de "
		+ "rivier in het oosten en uit het zuiden. Je hebt ruim een minuut. Let op: ze hebben "
		+ "artillerie. Die schiet op de plek waar je de meeste troepen bij elkaar zet. Zie je rode "
		+ "cirkels op de grond, haal je mensen daar dan weg. Verdeel je troepen, houd je "
		+ "munitiedepot heel en geef het plein niet op. Heb je mensen "
		+ "over? Houd dan de oostelijke BRUG bezet, dan blaast de genie hem op. En in het "
		+ "noordoosten zitten hun WAARNEMERS. Zonder hen schiet de artillerie half zo vaak.'"
	)


func get_briefing_name() -> String:
	return "last_stand"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"In de ochtendmist rollen de colonnes over het plein, eindeloos, richting het zuiden. "
			+ "Riley schenkt twee bekers koffie in. 'Op Fox Company,' zegt Walker. 'En op wie er "
			+ "niet meer bij is.' In het oosten rommelt het nog. Die kanonnen staan er nog steeds."
		)
	return (
		"Het plein is gevallen. De weg naar het strand ligt open, en Walker roept om hulp die er "
		+ "niet is."
	)


## De verdedigers kunnen hier voor het eerst een hulppost bouwen.
func get_later_products() -> Array[String]:
	return [
		"sniper", "command_post", "anti_air_gun", "radar_post", "p47", "m12_gmc",
		"engineering_centre", "engineer",
	]


func get_start_credits() -> int:
	return CREDITS


func get_start_cell() -> Vector2:
	return Vector2(55.0, 52.0)


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [Building.new(YARD, layout.get_yard("player"))]
	for group: String in PRESENT:
		for cell: Vector2i in layout.get_cells("player", group):
			buildings.append(Building.new(PRESENT[group], cell))
	_add_buildings(buildings, "observer_posts", GERMAN_POST)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = super()
	_add_units(units, "player", "mortars", US_MORTAR)
	_add_units(units, "player", "greyhounds", GREYHOUND)
	_add_units(units, "player", "trucks", TRUCK)
	_add_units(units, "enemy", "observers", GERMAN)
	return units


func start(simulation: Simulation) -> void:
	simulation.zones.append(ZoneHold.create(ENEMY, SQUARE, SQUARE, LOSE_SECONDS))
	simulation.zones.append(ZoneHold.create(PLAYER, BRIDGE_AREA, BRIDGE_AREA, BRIDGE_SECONDS))
	simulation.zones.append(ZoneHold.create(PLAYER, OBSERVER_AREA, OBSERVER_AREA, 1.0))


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Graaf je in voordat de eerste aanval komt", _is_time.bind(PREPARATION)),
		Objective.new(
			"Houd stand tot de versterking er is", _is_time.bind(_get_wave_time(RELIEF_WAVE))
		),
		Objective.new("Sla alle %d aanvallen af en houd het plein" % STRENGTH.size(), _is_over),
		Objective.new(
			"Extra: houd de oostelijke brug %d minuten bezet" % roundi(BRIDGE_SECONDS / 60.0),
			_is_zone_held.bind(1)
		),
		Objective.new("Extra: schakel de waarnemers in het noordoosten uit", _is_zone_held.bind(2)),
	]


func create_events() -> Array[MissionEvent]:
	var events: Array[MissionEvent] = [
		say(
			CAPTAIN,
			"Ruim een minuut. De eerste groep komt uit het noorden, daarna overal vandaan. Er zijn "
			+ "eindelijk Shermans: bouw een War Factory, dan krijg je ze.",
			always, 1.5
		),
		say(
			SERGEANT, "Motoren in het noorden. Iedereen op zijn plek!",
			_is_time.bind(PREPARATION - 12.0)
		),
		say(
			SERGEANT, "Artillerie! Weg uit de rode cirkels!",
			_is_time.bind(_get_barrage_time(BARRAGE_WAVES[0]) - 1.0)
		),
		say(
			CAPTAIN, "Ze schieten op grote groepen. Spreid je troepen over de toegangswegen.",
			_is_time.bind(_get_barrage_time(BARRAGE_WAVES[0]) + 12.0)
		),
		say(
			CAPTAIN, "Shermans komen over de westelijke weg. Meer heb ik niet, luitenant.",
			_is_time.bind(_get_wave_time(RELIEF_WAVE)), 0.0, _send_relief
		),
		say(
			SERGEANT, "Dit is alles wat ze nog hebben. Nog één keer, jongens!",
			_is_time.bind(_get_wave_time(STRENGTH.size() - 1) - 10.0)
		),
		say(SERGEANT, "Ze staan op het plein! Gooi ze eraf!", _is_square_taken),
		say(SERGEANT, "De lont brandt! Iedereen weg van de brug!", _is_zone_held.bind(1), 0.0, _clear_bridge),
		say(
			CAPTAIN, "Die brug is weg. Wie uit het oosten komt, moet nu omlopen langs het zuiden.",
			_is_zone_held.bind(1), FUSE_SECONDS, _blow_bridge
		),
		say(
			SERGEANT, "Geen verrekijkers meer in het noordoosten. Hun artillerie schiet nu half blind.",
			_is_zone_held.bind(2), 0.5
		),
	]
	for index: int in BARRAGE_WAVES:
		events.append(
			MissionEvent.new(_is_time.bind(_get_barrage_time(index)), 0.0, null, _start_barrage.bind(index))
		)
	for wave: EnemyWave in get_waves():
		events.append(
			MissionEvent.new(
				_is_time.bind(wave.seconds), 0.0, null, wave.spawn.bind(layout, SQUARE_CENTER)
			)
		)
	return events


func get_waves() -> Array[EnemyWave]:
	if _waves.is_empty():
		for i: int in range(STRENGTH.size()):
			var entries: Array[String] = []
			entries.assign(ENTRIES[i])
			_waves.append(EnemyWave.new(_get_wave_time(i), entries, _get_types(STRENGTH[i])))
	return _waves


func get_status(simulation: Simulation) -> MissionStatus:
	if not simulation.zones.is_empty() and simulation.zones[0].is_running():
		return MissionStatus.new(
			"PLEIN BEZET!", "Nog %d seconden" % simulation.zones[0].get_seconds_left(), true
		)
	var next: int = _get_next_wave(simulation)
	if next == STRENGTH.size():
		return MissionStatus.new("LAATSTE AANVAL", "Nog %d vijanden" % _count_attackers(simulation))
	var left: String = _format(_get_wave_time(next) - simulation.get_seconds())
	var text: String = "Over %s" % left
	if simulation.zones.size() > 1 and simulation.zones[1].is_running():
		text += ", brug nog %d s" % simulation.zones[1].get_seconds_left()
	return MissionStatus.new("AANVAL %d / %d" % [next + 1, STRENGTH.size()], text)


func get_outcome(simulation: Simulation) -> Outcome:
	if not simulation.zones.is_empty() and simulation.zones[0].is_held():
		return Outcome.LOST
	return Outcome.WON if _is_over(simulation) else Outcome.OPEN


## Aanvallers die stilstaan, gaan naar het plein. Wie daar niet meer bij kan,
## valt aan wat er in de buurt staat.
func command_enemy(simulation: Simulation) -> void:
	var marching: Array[Unit] = []
	for unit: Unit in simulation.get_team_units(ENEMY):
		if not _is_waiting(unit) or SQUARE.has_point(unit.get_cell()):
			continue
		if OBSERVER_AREA.has_point(unit.get_cell()):
			continue
		if unit.position.distance_to(SQUARE_CENTER) > NEAR_SQUARE:
			marching.append(unit)
		else:
			_attack_nearest(simulation, unit)
	if not marching.is_empty():
		simulation.execute(AttackMoveCommand.new(marching, SQUARE_CENTER))


## Makkelijk ruim twee derde van de tabel, moeilijk bijna anderhalf keer zoveel.
func _get_types(strength: Vector4i) -> Array[UnitType]:
	var factor: float = [0.7, 1.1, 1.4][difficulty]
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_squad(roundi(strength.x * factor)) + _scouts(roundi(strength.y * factor))
			+ _repeat(GERMAN_MORTAR, roundi(strength.z * factor))
			+ _repeat(PANZER, roundi(strength.w * factor))
		)
	)
	return types


## Artillerie op de plek waar de speler zijn troepen het dichtst bij elkaar heeft.
func _start_barrage(simulation: Simulation, wave: int) -> void:
	# Zonder waarnemers valt om en om een beschieting weg.
	if _is_zone_held(simulation, 2) and BARRAGE_WAVES.find(wave) % 2 == 1:
		return
	var shells: int = roundi(BARRAGE_SHELLS * [0.6, 1.15, 1.6][difficulty])
	var place: Vector2 = find_cluster(simulation)
	simulation.bombard(ENEMY, place, BARRAGE_RADIUS, shells, BARRAGE_SECONDS)


static func find_cluster(simulation: Simulation) -> Vector2:
	var best: Vector2 = SQUARE_CENTER
	var most: int = 0
	var units: Array[Unit] = simulation.get_team_units(PLAYER)
	for unit: Unit in units:
		var near: int = 0
		for other: Unit in units:
			near += int(unit.position.distance_to(other.position) <= CLUSTER_RADIUS)
		if near > most:
			most = near
			best = unit.position
	return best


func _send_relief(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(_repeat(SHERMAN, 3) + _repeat(RIFLEMAN, 4) + _repeat(BAZOOKA, 2))
	simulation.spawn_group(PLAYER, types, layout.get_entry("west"), SQUARE_CENTER)


static func _get_wave_time(index: int) -> float:
	return PREPARATION + index * WAVE_INTERVAL


static func _get_barrage_time(index: int) -> float:
	return _get_wave_time(index) - BARRAGE_LEAD


static func _get_next_wave(simulation: Simulation) -> int:
	var passed: float = simulation.get_seconds() - PREPARATION
	return clampi(floori(passed / WAVE_INTERVAL) + 1, 0, STRENGTH.size()) if passed >= 0.0 else 0


## Even wachten na de laatste golf, zodat die ook echt op de kaart staat.
static func _is_over(simulation: Simulation) -> bool:
	var last: float = _get_wave_time(STRENGTH.size() - 1) + 1.0
	return simulation.get_seconds() >= last and _count_attackers(simulation) == 0


## De waarnemers blijven op hun plek en tellen niet mee.
static func _count_attackers(simulation: Simulation) -> int:
	return count_all(simulation, ENEMY) - count_in(simulation, ENEMY, OBSERVER_AREA)


## Stuurt eigen troepen van de brug af, naar de kant van het dorp.
func _clear_bridge(simulation: Simulation) -> void:
	var units: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return BRIDGE.grow(1).has_point(unit.get_cell())
	)
	if not units.is_empty():
		simulation.execute(MoveCommand.new(units, BRIDGE.position + Vector2i(-6, 0)))


func _blow_bridge(simulation: Simulation) -> void:
	simulation.blow_bridge(BRIDGE)


static func _is_square_taken(simulation: Simulation) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].is_running()


## Hier verdedigt de speler het dorp; de waarnemers blijven buiten.
func count_held_houses() -> int:
	return 0
