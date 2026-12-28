class_name StationScenario
extends MissionScenario
## Campagne, missie 6: verover station Saint-Vaast. Onderweg ligt het bezette
## Valcourt, waar de speler ook omheen mag. Zolang de vijand het seinhuis heeft,
## brengen treinen steeds nieuwe troepen. Daarna moet het station standhouden tot
## de eerste eigen trein binnenrijdt. Wie de munitiewagons op het rangeerterrein
## opblaast, krijgt een kleinere laatste tegenaanval.

const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const MORTAR: UnitType = preload("res://data/units/german_mortar.tres")
const GERMAN_MEDIC: UnitType = preload("res://data/units/german_medic.tres")
const GERMAN_HALFTRACK: UnitType = preload("res://data/units/sdkfz_251.tres")

## Scherpschutters: kerk van Valcourt, station, seinhuis, oostkant van het dorp, goederenloods.
const SNIPER_POSTS: Array[Vector2i] = [
	Vector2i(60, 48), Vector2i(141, 39), Vector2i(102, 41), Vector2i(69, 57), Vector2i(123, 46),
	Vector2i(147, 32),
]
const CREDITS: int = 5000
const HOME_AREA: Rect2i = Rect2i(0, 54, 34, 32)
const VILLAGE: Rect2i = Rect2i(50, 50, 18, 17)
const VILLAGE_SURROUNDINGS: Rect2i = Rect2i(44, 46, 28, 26)
const VILLAGE_SQUARE: Vector2i = Vector2i(59, 58)
const SIGNAL_AREA: Rect2i = Rect2i(90, 34, 21, 18)
## Hier moet iemand van de speler staan.
const STATION: Rect2i = Rect2i(131, 30, 24, 14)
## En hier mag geen vijand meer zijn.
const STATION_SURROUNDINGS: Rect2i = Rect2i(125, 28, 30, 21)
const SQUARE: Vector2i = Vector2i(142, 34)

const GERMAN_TRAIN: Array[String] = ["locomotive_de", "boxcar", "boxcar", "flatcar"]
const AMERICAN_TRAIN: Array[String] = ["flatcar", "boxcar", "boxcar", "locomotive_us"]
## Hier staan de munitiewagons, op het oostelijke eind van het rangeerspoor.
const WAGONS: Array[Vector2i] = [Vector2i(156, 42), Vector2i(159, 42), Vector2i(162, 42)]
const TRAIN_STOP: Vector2i = Vector2i(134, 40)
const FIRST_TRAIN: float = 150.0
const TRAINS: int = 12
## Per moeilijkheid.
const TRAIN_INTERVAL: Array[float] = [170.0, 145.0, 120.0]
const HOLD_SECONDS: Array[float] = [70.0, 90.0, 110.0]
## Aanvallen uit het dorp, zolang het bezet is.
const FIRST_RAID: float = 210.0
const RAID_INTERVAL: Array[float] = [170.0, 140.0, 115.0]
const RAIDS: int = 8
## Tegenaanvallen, op zoveel seconden dat het station in handen is.
const COUNTER_ATTACKS: Array[float] = [2.0, 30.0, 60.0]
const COUNTER_ENTRIES: Array[Array] = [["north"], ["east", "southeast"], ["north", "east"]]

var _counter_attacks: Array[EnemyWave] = []


func get_key() -> String:
	return "station"


func get_map_path() -> String:
	return "res://data/maps/station.json"


func get_title() -> String:
	return "HET STATION"


func get_date_line() -> String:
	return "19 juni 1944, Saint-Vaast"


## Laat in de middag, met lage zon en wat nevel van rook en stoom.
func get_mood() -> Mood:
	return Mood.create(Color(1.0, 0.93, 0.83), 0.12, Color(0.86, 0.8, 0.7), 0.16)


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'We zijn het bos uit. Verderop ligt station Saint-Vaast, met elke paar "
		+ "minuten een trein vol verse troepen. Eerst kom je bij Valcourt. Dat dorp is bezet. Je "
		+ "mag eromheen, maar dan houd je ze in je rug. Daarachter staat het seinhuis. Neem dat "
		+ "in, dan rijden er geen treinen meer. Daarna wil ik het station, heel. Achter het "
		+ "station staan MUNITIEWAGONS: zonder die granaten is hun laatste aanval kleiner. De "
		+ "houwitsers uit het bos schieten nu voor ons. Bouw een Command Post en wijs doelen "
		+ "aan. En blijf van het spoor af als je een fluit hoort.'"
	)


func get_briefing_name() -> String:
	return "station"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"Sissend staat de locomotief langs het perron. Er worden kisten uitgeladen, en brieven "
			+ "van thuis. Riley leest de zijne twee keer. Walker staat bij de grote kaart in de "
			+ "wachtkamer en volgt de rails met zijn vinger, naar het oosten. 'Vanaf hier, "
			+ "luitenant, gaan we met de trein.' Het wordt een lange reis. Als ze weer uitstappen, "
			+ "is de zomer voorbij.\n\nWordt vervolgd."
		)
	return "In de verte klinkt een fluit. Weer een trein vol troepen, en niemand die hem tegenhoudt."


func get_later_products() -> Array[String]:
	return ["anti_air_gun", "radar_post", "p47", "m12_gmc"]


## Met een Command Post schieten de houwitsers uit missie 5 mee.
func has_artillery_support() -> bool:
	return true


func get_start_credits() -> int:
	return CREDITS


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [Building.new(YARD, layout.get_yard("player"))]
	_add_buildings(buildings, "bunkers", BUNKER)
	_add_buildings(buildings, "posts", GERMAN_POST)
	if difficulty != Difficulty.Level.EASY:
		_add_buildings(buildings, "guns", GERMAN_GUN)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	_add_units(units, "enemy", "soldiers", GERMAN)
	if difficulty == Difficulty.Level.EASY:
		_thin_out(units, 5)
	elif difficulty == Difficulty.Level.HARD:
		_add_units(units, "enemy", "hard", ROCKET)
	_post_snipers(units, SNIPER_POSTS)
	_add_units(units, "enemy", "panzers", PANZER)
	_add_units(units, "enemy", "scouts", SCOUT)
	_add_units(units, "enemy", "mortars", MORTAR)
	_add_units(units, "player", "riflemen", RIFLEMAN)
	_add_units(units, "player", "bazookas", BAZOOKA)
	_add_units(units, "player", "medics", MEDIC)
	_add_units(units, "player", "shermans", SHERMAN)
	_add_units(units, "player", "halftracks", HALFTRACK)
	_add_units(units, "player", "greyhounds", GREYHOUND)
	return units


func start(simulation: Simulation) -> void:
	simulation.zones.append(
		ZoneHold.create(PLAYER, STATION, STATION_SURROUNDINGS, HOLD_SECONDS[difficulty])
	)
	simulation.zones.append(ZoneHold.create(PLAYER, VILLAGE, VILLAGE_SURROUNDINGS, 1.0))


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Verover het seinhuis, dan komen er geen treinen meer", _is_line_closed),
		Objective.new("Verover het station en houd het vast", _is_station_held),
		Objective.new("Wacht op onze eigen trein", _has_relief_arrived),
		Objective.new("Extra: bevrijd Valcourt", _is_village_free),
		Objective.new("Extra: blaas de munitiewagons op", _are_wagons_gone),
	]


func create_events() -> Array[MissionEvent]:
	var events: Array[MissionEvent] = [
		say(
			CAPTAIN,
			"Bouw hier je basis, aan de bosrand. De grote weg loopt door Valcourt. In het noorden en zuiden kun je "
			+ "er langs. Na een Ammunition Depot kun je een Command Post bouwen, voor de houwitsers.",
			always, 1.5
		),
		say(
			SERGEANT, "Ze komen uit Valcourt! Zolang dat dorp van hen is, houdt dit niet op.",
			_is_village_raiding, 4.0
		),
		say(
			CAPTAIN,
			"Valcourt is vrij! Er ligt een grote voorraad, en een peloton van ons dat vastzat, "
			+ "sluit zich bij je aan. Ze komen uit het zuiden.",
			_is_village_free, 0.5, _send_platoon
		),
		say(
			CAPTAIN,
			"De lijn met de batterij werkt. Druk op H en wijs een plek aan, dan schieten de houwitsers.",
			_has_command_post, 1.0
		),
		say(
			SERGEANT, "Hoor je dat? Een trein! Als je op het spoor staat: wegwezen!",
			_is_time.bind(FIRST_TRAIN), 1.0
		),
		say(
			SERGEANT,
			"Ze stappen uit. Zolang zij het seinhuis hebben, blijft dit doorgaan, luitenant.",
			_has_train_halted, 1.0
		),
		say(
			CAPTAIN, "Het seinhuis is van ons en alle seinen staan op rood. Nu het station.",
			_has_signal_box, 0.5, _close_line
		),
		say(
			SERGEANT, "We hebben het station! Ze komen vast terug. Iedereen in dekking!",
			_is_station_taken, 0.5
		),
		say(
			CAPTAIN, "Het station houdt, maar zonder seinhuis krijg ik onze trein er niet door.",
			_is_only_signal_missing, 1.0
		),
		say(
			CAPTAIN, "Goed gedaan. Hou het perron vrij, er komt iemand aan. Uit het westen!",
			_is_ready_for_relief, 0.5, _send_relief
		),
		say(
			SERGEANT,
			"Achter het station staan drie wagons vol granaten. Klik er met rechts op, of laat de "
			+ "houwitsers het doen.",
			_has_signal_box, 14.0
		),
		say(
			SERGEANT, "Wat een klap! Daar gaan hun granaten. Dat scheelt straks een halve aanval.",
			_are_wagons_gone, 0.5
		),
	]
	for i: int in range(TRAINS):
		events.append(
			MissionEvent.new(_is_time.bind(_get_train_time(i)), 0.0, null, _send_train.bind(i))
		)
	for i: int in range(RAIDS):
		var at: float = FIRST_RAID + i * RAID_INTERVAL[difficulty]
		events.append(MissionEvent.new(_is_time.bind(at), 0.0, null, _send_raid.bind(i)))
	for i: int in range(COUNTER_ATTACKS.size()):
		events.append(
			MissionEvent.new(
				_has_held.bind(COUNTER_ATTACKS[i]), 0.0, null, _send_counter_attack.bind(i)
			)
		)
	return events


func get_status(simulation: Simulation) -> MissionStatus:
	var zone: ZoneHold = simulation.zones[0]
	var trains: Array[Train] = simulation.trains.trains
	if not trains.is_empty() and trains[0].team == PLAYER:
		return MissionStatus.new("ONZE TREIN", "Rijdt binnen")
	if not trains.is_empty() and trains[0].step < Train.Step.HALTED:
		return MissionStatus.new("TREIN OP KOMST", "Weg van het spoor!", true)
	if zone.is_running() or zone.is_held():
		return _get_station_status(zone)
	if simulation.trains.is_line_closed:
		return MissionStatus.new("SPOOR", "Seinen op rood")
	return _get_timetable(simulation)


func _get_station_status(zone: ZoneHold) -> MissionStatus:
	if zone.is_running():
		return MissionStatus.new("STATION", "Nog %d seconden" % zone.get_seconds_left())
	return MissionStatus.new("STATION", "In onze handen")


func _get_timetable(simulation: Simulation) -> MissionStatus:
	for i: int in range(TRAINS):
		var left: float = _get_train_time(i) - simulation.get_seconds()
		if left > 0.0:
			return MissionStatus.new("VOLGENDE TREIN", "Over %s" % _format(left))
	return null


func get_outcome(simulation: Simulation) -> Outcome:
	return Outcome.WON if _has_relief_arrived(simulation) else Outcome.OPEN


## Wie bij de basis van de speler of na een tegenaanval stilvalt, zoekt een nieuw doel.
func command_enemy(simulation: Simulation) -> void:
	var is_lost: bool = _is_station_taken(simulation)
	_drop_passengers(simulation, HOME_AREA)
	_drop_passengers(simulation, STATION_SURROUNDINGS)
	for unit: Unit in simulation.get_team_units(ENEMY):
		if not _is_waiting(unit):
			continue
		var cell: Vector2i = unit.get_cell()
		if HOME_AREA.has_point(cell) or (is_lost and STATION_SURROUNDINGS.has_point(cell)):
			_attack_nearest(simulation, unit)


func _get_counter_attacks() -> Array[EnemyWave]:
	if _counter_attacks.is_empty():
		for i: int in range(COUNTER_ATTACKS.size()):
			var entries: Array[String] = []
			entries.assign(COUNTER_ENTRIES[i])
			var types: Array[UnitType] = []
			types.assign(
				_with_engineer(
					_repeat(GERMAN, [6, 7, 9][difficulty] + 2 * i) + _repeat(SCOUT if i % 2 == 0 or difficulty == Difficulty.Level.EASY else GERMAN_HALFTRACK, 1)
					+ _repeat(PANZER, [0, 1, 2][difficulty] + i / 2)
					+ _repeat(ROCKET, int(difficulty)) + _repeat(GERMAN_MEDIC, mini(1, int(difficulty)))
				)
			)
			_counter_attacks.append(EnemyWave.new(COUNTER_ATTACKS[i], entries, types))
	return _counter_attacks


## Zonder munitiewagons komt van de laatste aanval maar de helft.
func _send_counter_attack(simulation: Simulation, index: int) -> void:
	var wave: EnemyWave = _get_counter_attacks()[index]
	if index == COUNTER_ATTACKS.size() - 1 and _are_wagons_gone(simulation):
		var half: Array[UnitType] = []
		for i: int in range(0, wave.types.size(), 2):
			half.append(wave.types[i])
		wave = EnemyWave.new(wave.seconds, wave.entries, half)
	wave.spawn(simulation, layout, SQUARE)


func get_home() -> Vector2i:
	return layout.get_yard("player") + Vector2i(4, 1)


## Om en om versterking voor het station en een aanval op de basis van de speler.
func _get_cargo(index: int) -> Array[UnitType]:
	var types: Array[UnitType] = []
	var soldiers: int = [4, 5, 7][difficulty] + index / 2
	types.assign(
		_with_engineer(
			_repeat(GERMAN, soldiers) + _scouts(mini(2, index / 2))
			+ _repeat(PANZER, mini(2, index / 3)) + _repeat(ROCKET, int(difficulty))
		)
	)
	return types


## Uit het dorp, dus alleen zolang dat bezet is.
func _send_raid(simulation: Simulation, index: int) -> void:
	if _is_village_free(simulation):
		return
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_squad([3, 3, 5][difficulty] + index / 2) + _repeat(SCOUT, mini(1, index))
			+ _repeat(PANZER, mini(1, index / 3) * mini(1, int(difficulty)))
		)
	)
	simulation.spawn_group(ENEMY, types, VILLAGE_SQUARE, get_home())


func _send_platoon(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(_repeat(RIFLEMAN, 6) + _repeat(BAZOOKA, 2) + _repeat(SHERMAN, 1))
	simulation.spawn_group(PLAYER, types, layout.get_entry("south"), VILLAGE_SQUARE)


func _send_train(simulation: Simulation, index: int) -> void:
	if simulation.trains.is_line_closed:
		return
	var rally: Vector2i = get_home() if index % 2 == 0 else SQUARE
	simulation.trains.send(
		ENEMY, PackedStringArray(GERMAN_TRAIN), TRAIN_STOP, _get_cargo(index), rally
	)


func _send_relief(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(_repeat(RIFLEMAN, 8) + _repeat(MEDIC, 1))
	simulation.trains.send(
		PLAYER, PackedStringArray(AMERICAN_TRAIN), TRAIN_STOP, types, SQUARE, true
	)


func _get_train_time(index: int) -> float:
	return FIRST_TRAIN + index * TRAIN_INTERVAL[difficulty]


static func _has_command_post(simulation: Simulation) -> bool:
	return simulation.artillery.is_available(PLAYER)


static func _are_wagons_gone(simulation: Simulation) -> bool:
	return WAGONS.all(
		func(cell: Vector2i) -> bool: return not simulation.map.get_occupant(cell) is Obstacle
	)


static func _is_village_free(simulation: Simulation) -> bool:
	return simulation.zones.size() > 1 and simulation.zones[1].is_held()


static func _is_village_raiding(simulation: Simulation) -> bool:
	return _is_time(simulation, FIRST_RAID) and not _is_village_free(simulation)


static func _close_line(simulation: Simulation) -> void:
	simulation.trains.is_line_closed = true


static func _is_line_closed(simulation: Simulation) -> bool:
	return simulation.trains.is_line_closed


static func _has_signal_box(simulation: Simulation) -> bool:
	return _is_clear(simulation, SIGNAL_AREA) and count_in(simulation, PLAYER, SIGNAL_AREA) > 0


static func _has_train_halted(simulation: Simulation) -> bool:
	return simulation.trains.trains.any(
		func(train: Train) -> bool: return train.step == Train.Step.HALTED
	)


static func _is_station_taken(simulation: Simulation) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].elapsed > 0.0


static func _is_station_held(simulation: Simulation) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].is_held()


static func _has_held(simulation: Simulation, seconds: float) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].elapsed >= seconds


static func _is_only_signal_missing(simulation: Simulation) -> bool:
	return _is_station_held(simulation) and not simulation.trains.is_line_closed


## Een Duitse trein die er nog staat, moet eerst weg.
static func _is_ready_for_relief(simulation: Simulation) -> bool:
	return (
		_is_station_held(simulation) and simulation.trains.is_line_closed
		and simulation.trains.trains.is_empty()
	)


static func _has_relief_arrived(simulation: Simulation) -> bool:
	return simulation.trains.trains.any(
		func(train: Train) -> bool:
			return (
				train.team == PLAYER and train.step == Train.Step.HALTED and train.cargo.is_empty()
			)
	)
