class_name AirfieldScenario
extends MissionScenario
## Campagne, missie 7: verover in de herfst het vliegveld bij Varencourt, in de
## Ardennen. De speler komt per trein aan en wordt steeds gebombardeerd. De radarpost veroveren en toestellen op de grond
## kapotschieten maakt dat minder. Daarna moet het vliegveld een tegenaanval doorstaan,
## tot de eerste eigen vliegtuigen er landen.

const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const FLAK: BuildingType = preload("res://data/buildings/german_flak.tres")
## Geparkeerde vliegtuigen, met de naam van hun groep op de kaart.
const PLANES: Dictionary[String, BuildingType] = {
	"bf109": preload("res://data/buildings/bf109.tres"),
	"ju87": preload("res://data/buildings/ju87.tres"),
	"ju88": preload("res://data/buildings/ju88.tres"),
}
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const MORTAR: UnitType = preload("res://data/units/german_mortar.tres")
const GERMAN_MEDIC: UnitType = preload("res://data/units/german_medic.tres")
const GERMAN_HALFTRACK: UnitType = preload("res://data/units/sdkfz_251.tres")

## Scherpschutters: Varencourt, midden van het vliegveld, radarpost, westpoort, dorpsrand, zuidpoort.
const SNIPER_POSTS: Array[Vector2i] = [
	Vector2i(83, 65), Vector2i(155, 60), Vector2i(108, 17), Vector2i(123, 62), Vector2i(77, 74),
	Vector2i(163, 87),
]
const CREDITS: int = 5000
const HOME_AREA: Rect2i = Rect2i(0, 74, 48, 38)
const VILLAGE: Rect2i = Rect2i(75, 60, 19, 17)
const VILLAGE_SURROUNDINGS: Rect2i = Rect2i(68, 54, 32, 28)
const VILLAGE_SQUARE: Vector2i = Vector2i(84, 68)
const RADAR_AREA: Rect2i = Rect2i(103, 10, 17, 14)
const RADAR_SURROUNDINGS: Rect2i = Rect2i(99, 8, 23, 18)
const AIRFIELD: Rect2i = Rect2i(132, 37, 64, 44)
const RUNWAY: Rect2i = Rect2i(134, 55, 60, 7)
const CENTER: Vector2i = Vector2i(162, 60)

const AMERICAN_TRAIN: Array[String] = ["flatcar", "boxcar", "boxcar", "locomotive_us"]
const TRAIN_STOP: Vector2i = Vector2i(30, 104)

## Luchtaanvallen. Per moeilijkheid waar er drie getallen staan.
const FIRST_AIR_RAID: float = 170.0
const AIR_RAIDS: int = 30
const AIR_RAID_INTERVAL: Array[float] = [130.0, 105.0, 85.0]
const MAX_PLANES: Array[int] = [2, 3, 4]
const WARNING: float = 5.0
const RADAR_WARNING: float = 12.0
## Van elke vier aanvallen gaan deze niet door zolang de speler de radarpost heeft.
const SKIPPED_WITH_RADAR: Array[int] = [1, 2]
## De toestellen komen uit het oosten, van het vliegveld.
const HEADING: Vector2 = Vector2(-1.0, 0.0)

## Aanvallen uit het dorp, zolang het bezet is.
const FIRST_RAID: float = 240.0
const RAID_INTERVAL: Array[float] = [180.0, 145.0, 120.0]
const RAIDS: int = 8
## Op Makkelijk blijft hier maar één op de vijf soldaten weg.
const EASY_LEAVES_OUT: int = 5

const HOLD_SECONDS: Array[float] = [100.0, 120.0, 140.0]
## Tegenaanvallen, op zoveel seconden dat het vliegveld in handen is.
const COUNTER_ATTACKS: Array[float] = [3.0, 32.0, 62.0, 88.0]
const COUNTER_ENTRIES: Array[Array] = [
	["southeast"], ["north", "southeast"], ["south"], ["north", "southeast", "south"]
]
## Eigen vliegtuigen: waar ze stilstaan, in volgorde van landen.
const PARKING: Array[int] = [184, 175, 166]
const TOUCHDOWN: Vector2 = Vector2(139, 58)

var _counter_attacks: Array[EnemyWave] = []


func get_key() -> String:
	return "airfield"


func get_map_path() -> String:
	return "res://data/maps/airfield.json"


func get_title() -> String:
	return "HET VLIEGVELD"


func get_date_line() -> String:
	return "14 oktober 1944, Varencourt in de Ardennen"


## Schemering in de herfst: laag licht, net warm genoeg voor de kleur van het blad.
func get_mood() -> Mood:
	var mood: Mood = Mood.create(Color(0.86, 0.74, 0.72), 0.1, Color(0.58, 0.49, 0.5), 0.08)
	mood.vignette = 0.32
	return mood


func get_season() -> Season.Kind:
	return Season.Kind.AUTUMN


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'Vier maanden na het strand staan we in de Ardennen. Vanaf dit vliegveld "
		+ "bij Varencourt bombarderen ze ons, en straks ook jou. Eerst hoor je een sirene, "
		+ "dan zie je waar de bommen vallen. Haal daar iedereen weg en bouw luchtafweer.\n"
		+ "De RADARPOST in het noorden wijst hun de weg. Verover hem, dan komen er minder aanvallen "
		+ "en zie jij ze eerder. Ook elk VLIEGTUIG dat je op de grond kapotschiet, is er een minder "
		+ "in de lucht.\n"
		+ "Het hek heeft twee poorten, in het westen en zuiden. Tanks rijden er dwars doorheen. "
		+ "Hou de baan daarna vast, want onze eigen jongens willen er vanavond landen.'"
	)


func get_briefing_name() -> String:
	return "airfield"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"Drie Thunderbolts staan achter elkaar op het beton, de motoren tikken nog na. Een "
			+ "piloot klimt eruit en vraagt aan Riley waar hier de koffie is. In de radarpost zit "
			+ "een technicus met een zaklamp tussen zijn tanden. 'Dit is goed spul, kapitein. Geef me "
			+ "een paar dagen, dan bouw ik er zelf een.' Walker kijkt naar de lucht. 'Vanaf nu, "
			+ "luitenant, is die van ons.' Riley zet zijn kraag op tegen de wind. 'Met kerst "
			+ "thuis, kapitein?'\n\nWordt vervolgd."
		)
	return "De sirene loeit nog een keer. Boven de rook draaien de bommenwerpers alweer om."


func get_later_products() -> Array[String]:
	return ["radar_post", "p47", "m12_gmc"]


## Met een Command Post schieten de houwitsers uit missie 5 mee; ze kwamen met de trein.
func has_artillery_support() -> bool:
	return true


func get_start_credits() -> int:
	return CREDITS


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [Building.new(YARD, layout.get_yard("player"))]
	_add_buildings(buildings, "bunkers", BUNKER)
	_add_buildings(buildings, "posts", GERMAN_POST)
	_add_buildings(buildings, "flaks", FLAK)
	for group: String in PLANES:
		_add_buildings(buildings, group, PLANES[group])
	if difficulty != Difficulty.Level.EASY:
		_add_buildings(buildings, "guns", GERMAN_GUN)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	_add_units(units, "enemy", "soldiers", GERMAN)
	if difficulty == Difficulty.Level.EASY:
		_thin_out(units, EASY_LEAVES_OUT)
	elif difficulty == Difficulty.Level.HARD:
		_add_units(units, "enemy", "hard", ROCKET)
	_post_snipers(units, SNIPER_POSTS)
	_add_units(units, "enemy", "panzers", PANZER)
	_add_units(units, "enemy", "scouts", SCOUT)
	_add_units(units, "enemy", "mortars", MORTAR)
	_add_units(units, "player", "riflemen", RIFLEMAN)
	_add_units(units, "player", "bazookas", BAZOOKA)
	_add_units(units, "player", "greyhounds", GREYHOUND)
	return units


func start(simulation: Simulation) -> void:
	simulation.zones.append(
		ZoneHold.create(PLAYER, AIRFIELD, AIRFIELD, HOLD_SECONDS[difficulty])
	)
	simulation.zones.append(ZoneHold.create(PLAYER, RADAR_AREA, RADAR_SURROUNDINGS, 1.0))
	simulation.zones.append(ZoneHold.create(PLAYER, VILLAGE, VILLAGE_SURROUNDINGS, 1.0))
	var cargo: Array[UnitType] = []
	cargo.assign(
		_repeat(RIFLEMAN, 6) + _repeat(BAZOOKA, 1) + _repeat(MEDIC, 1) + _repeat(SHERMAN, 2)
		+ _repeat(HALFTRACK, 1)
	)
	simulation.trains.send(
		PLAYER, PackedStringArray(AMERICAN_TRAIN), TRAIN_STOP, cargo, get_home(), true
	)


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Schakel alle verdedigers op het vliegveld uit", _is_airfield_taken),
		Objective.new("Houd het vliegveld %d seconden vast" % HOLD_SECONDS[difficulty], _is_airfield_held),
		Objective.new("Wacht tot onze vliegtuigen geland zijn", _has_landed),
		Objective.new("Extra: verover de radarpost", _has_radar),
		Objective.new("Extra: schiet alle vliegtuigen op de grond kapot", _is_fleet_gone),
	]


func create_events() -> Array[MissionEvent]:
	var events: Array[MissionEvent] = [
		say(
			CAPTAIN,
			"Dit is Halte Les Ormes. Je trein rijdt zo binnen, met de rest van het peloton. Bouw "
			+ "hier je basis. Na de Barracks kun je luchtafweer bouwen: 40mm AA Gun.",
			always, 1.5
		),
		say(
			SERGEANT,
			"Sirene! Weg bij die rode cirkels, daar vallen de bommen! Met de spatiebalk zie je waar.",
			_is_raided, 0.3
		),
		say(
			SERGEANT, "Raak! Die komt niet meer terug. Goed schot van de luchtafweer.",
			_has_downed_plane, 0.8
		),
		say(
			CAPTAIN,
			"Je kunt op drie manieren bij het vliegveld komen: over de weg door Varencourt, door het "
			+ "bos langs de radarpost in het noorden, of over de velden in het zuiden.",
			_is_time.bind(75.0), 0.0
		),
		say(
			SERGEANT, "Ze komen uit Varencourt! Zolang dat dorp van hen is, houdt dit niet op.",
			_is_village_raiding, 4.0
		),
		say(
			CAPTAIN,
			"Varencourt is vrij! Er ligt een grote voorraad, en er sluit een peloton bij je aan. Ze "
			+ "komen uit het zuiden.",
			_is_village_free, 0.5, _send_platoon
		),
		say(
			CAPTAIN,
			"De radarpost is van ons! Ze vliegen nu half blind, dus er komen minder aanvallen. En jij "
			+ "ziet rechtsboven wanneer de volgende komt.",
			_has_radar, 0.5
		),
		say(
			SERGEANT, "Mooi, dat toestel vliegt nooit meer. Zo blijven er steeds minder over.",
			_has_wrecked_plane, 0.5
		),
		say(
			CAPTAIN, "Er staat niets meer dat kan vliegen. Van bommen heb je geen last meer.",
			_is_fleet_gone, 2.0
		),
		say(
			CAPTAIN,
			"De houwitsers zijn met ons meegereisd en de lijn werkt. Druk op H en wijs een plek aan, dan schieten de houwitsers.",
			_has_command_post, 1.0
		),
		say(
			SERGEANT, "Het vliegveld is van ons! Ze komen vast terug. Zet iedereen bij de poorten!",
			_is_airfield_taken, 0.5
		),
		say(
			CAPTAIN,
			"Het vliegveld houdt! Ik heb hier drie Thunderbolts die bijna zonder brandstof zitten. "
			+ "Maak de landingsbaan vrij, ze komen uit het westen.",
			_is_airfield_held, 0.5, _send_planes
		),
	]
	for i: int in range(AIR_RAIDS):
		events.append(
			MissionEvent.new(_is_time.bind(_get_air_raid_time(i)), 0.0, null, _send_air_raid.bind(i))
		)
	for i: int in range(RAIDS):
		var at: float = FIRST_RAID + i * RAID_INTERVAL[difficulty]
		events.append(MissionEvent.new(_is_time.bind(at), 0.0, null, _send_raid.bind(i)))
	for wave: EnemyWave in _get_counter_attacks():
		events.append(
			MissionEvent.new(
				_has_held.bind(wave.seconds), 0.0, null, wave.spawn.bind(layout, CENTER)
			)
		)
	return events


func get_status(simulation: Simulation) -> MissionStatus:
	var zone: ZoneHold = simulation.zones[0]
	if not simulation.air.landings.is_empty():
		return MissionStatus.new("THUNDERBOLTS", "Ze landen")
	for strike: AirStrike in simulation.air.strikes:
		if strike.team == ENEMY and strike.is_threat():
			var left: int = maxi(0, ceili(strike.get_seconds_left()))
			return MissionStatus.new("LUCHTALARM", "Bommen over %d" % left, true)
	if zone.is_running():
		return MissionStatus.new("VLIEGVELD", "Nog %d seconden" % zone.get_seconds_left())
	return _get_forecast(simulation) if _has_radar(simulation) else null


## Met de radarpost ziet de speler wanneer de volgende aanval komt.
func _get_forecast(simulation: Simulation) -> MissionStatus:
	if _is_fleet_gone(simulation):
		return MissionStatus.new("RADAR", "Lucht is schoon")
	for i: int in range(AIR_RAIDS):
		var left: float = _get_air_raid_time(i) - simulation.get_seconds()
		if left > 0.0 and i % 4 not in SKIPPED_WITH_RADAR:
			return MissionStatus.new("LUCHTAANVAL", "Over %s" % _format(left))
	return MissionStatus.new("RADAR", "Lucht is schoon")


func get_outcome(simulation: Simulation) -> Outcome:
	return Outcome.WON if _has_landed(simulation) else Outcome.OPEN


## Wie bij de basis van de speler of na een tegenaanval stilvalt, zoekt een nieuw doel.
func command_enemy(simulation: Simulation) -> void:
	var is_lost: bool = _is_airfield_taken(simulation)
	_drop_passengers(simulation, HOME_AREA)
	_drop_passengers(simulation, AIRFIELD)
	for unit: Unit in simulation.get_team_units(ENEMY):
		if not _is_waiting(unit):
			continue
		var cell: Vector2i = unit.get_cell()
		if HOME_AREA.has_point(cell) or (is_lost and AIRFIELD.has_point(cell)):
			_attack_nearest(simulation, unit)


func get_home() -> Vector2i:
	return layout.get_yard("player") + Vector2i(6, 3)


func _get_counter_attacks() -> Array[EnemyWave]:
	if _counter_attacks.is_empty():
		for i: int in range(COUNTER_ATTACKS.size()):
			var entries: Array[String] = []
			entries.assign(COUNTER_ENTRIES[i])
			var types: Array[UnitType] = []
			types.assign(
				_with_engineer(
					_repeat(GERMAN, [6, 7, 9][difficulty] + 2 * i) + _scouts(1)
					+ _repeat(GERMAN_HALFTRACK, i % 2 * mini(1, int(difficulty)))
					+ _repeat(PANZER, [1, 1, 2][difficulty] + i / 2)
					+ _repeat(ROCKET, int(difficulty)) + _repeat(GERMAN_MEDIC, mini(1, int(difficulty)))
				)
			)
			_counter_attacks.append(EnemyWave.new(COUNTER_ATTACKS[i], entries, types))
	return _counter_attacks


func _get_air_raid_time(index: int) -> float:
	return FIRST_AIR_RAID + index * AIR_RAID_INTERVAL[difficulty]


## Om en om op de troepen en op de basis van de speler.
func _send_air_raid(simulation: Simulation, index: int) -> void:
	var has_radar: bool = _has_radar(simulation)
	if _is_airfield_taken(simulation) or (has_radar and index % 4 in SKIPPED_WITH_RADAR):
		return
	var count: int = get_raid_size(simulation, index)
	var at: Vector2 = LastStandScenario.find_cluster(simulation)
	if index % 2 == 1 or simulation.get_team_units(PLAYER).is_empty():
		at = _find_base_target(simulation, index / 2)
	simulation.air.send_raid(ENEMY, at, count, HEADING, RADAR_WARNING if has_radar else WARNING)


## Hoe minder toestellen er nog heel zijn, hoe kleiner de groep.
func get_raid_size(simulation: Simulation, index: int) -> int:
	var total: int = 0
	for group: String in PLANES:
		total += layout.get_cells("enemy", group).size()
	var most: int = mini(1 + (index + 1) / 2, MAX_PLANES[difficulty])
	return ceili(float(most * _count_planes(simulation)) / total)


## Steeds een ander gebouw; de Construction Yard alleen als er niets anders is.
func _find_base_target(simulation: Simulation, index: int) -> Vector2:
	var base: Array[Building] = simulation.teams[PLAYER].buildings.filter(
		func(building: Building) -> bool: return building.type.is_base()
	)
	var others: Array[Building] = base.filter(
		func(building: Building) -> bool: return building.type != YARD
	)
	var targets: Array[Building] = base if others.is_empty() else others
	if targets.is_empty():
		return get_home()
	return targets[(index * 3 + 1) % targets.size()].position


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
	simulation.spawn_group(PLAYER, types, layout.get_entry("village"), VILLAGE_SQUARE)


static func _send_planes(simulation: Simulation) -> void:
	var landings: Array[PlaneLanding] = []
	for i: int in range(PARKING.size()):
		landings.append(PlaneLanding.create(TOUCHDOWN, Vector2(PARKING[i], TOUCHDOWN.y), 4.0 + i * 3.0))
	simulation.air.land(RUNWAY, landings)


static func _count_planes(simulation: Simulation) -> int:
	var count: int = 0
	for building: Building in simulation.teams[ENEMY].buildings:
		count += int(building.type.is_bystander)
	return count


static func _is_fleet_gone(simulation: Simulation) -> bool:
	return _count_planes(simulation) == 0


func _has_wrecked_plane(simulation: Simulation) -> bool:
	var total: int = 0
	for group: String in PLANES:
		total += layout.get_cells("enemy", group).size()
	return _count_planes(simulation) < total


static func _is_raided(simulation: Simulation) -> bool:
	return simulation.air.strikes.any(
		func(strike: AirStrike) -> bool: return strike.team == ENEMY
	)


static func _has_downed_plane(simulation: Simulation) -> bool:
	return simulation.air.strikes.any(
		func(strike: AirStrike) -> bool: return strike.team == ENEMY and strike.is_downed()
	)


static func _has_command_post(simulation: Simulation) -> bool:
	return simulation.artillery.is_available(PLAYER)


static func _has_radar(simulation: Simulation) -> bool:
	return simulation.zones.size() > 1 and simulation.zones[1].is_held()


static func _is_village_free(simulation: Simulation) -> bool:
	return simulation.zones.size() > 2 and simulation.zones[2].is_held()


static func _is_village_raiding(simulation: Simulation) -> bool:
	return _is_time(simulation, FIRST_RAID) and not _is_village_free(simulation)


static func _is_airfield_taken(simulation: Simulation) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].elapsed > 0.0


static func _is_airfield_held(simulation: Simulation) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].is_held()


static func _has_held(simulation: Simulation, seconds: float) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].elapsed >= seconds


static func _has_landed(simulation: Simulation) -> bool:
	var landings: Array[PlaneLanding] = simulation.air.landings
	return not landings.is_empty() and landings.all(
		func(landing: PlaneLanding) -> bool: return landing.is_halted()
	)
