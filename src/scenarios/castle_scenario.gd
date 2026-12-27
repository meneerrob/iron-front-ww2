class_name CastleScenario
extends MissionScenario
## Campagne, missie 8: het kasteel in de sneeuw. De speler begint bij het vliegveld uit
## missie 7, met zijn basis binnen de hekken en eigen Thunderbolts op de grond. Uit het
## stadje Montreval, en na de bevrijding daarvan uit het kasteel, komen steeds nieuwe
## aanvallen. Een Radar Post ziet ze aankomen. Houwitsers zijn er niet: het kasteel ligt
## buiten hun bereik. Waar de luchtafweer zwijgt, vallen de Thunderbolts een keer extra aan.

const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const FLAK: BuildingType = preload("res://data/buildings/german_flak.tres")
const DUMP: BuildingType = preload("res://data/buildings/german_fuel_dump.tres")
const SIEGE_GUN: BuildingType = preload("res://data/buildings/german_siege_gun.tres")
const POWER: BuildingType = preload("res://data/buildings/power_plant.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const DEPOT: BuildingType = preload("res://data/buildings/supply_depot.tres")
const POST: BuildingType = preload("res://data/buildings/mg_post.tres")
const THUNDERBOLT: BuildingType = preload("res://data/buildings/p47.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const AMERICAN_MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const TRUCK: UnitType = preload("res://data/units/supply_truck.tres")
const MORTAR: UnitType = preload("res://data/units/german_mortar.tres")
const GERMAN_MEDIC: UnitType = preload("res://data/units/german_medic.tres")
const GERMAN_HALFTRACK: UnitType = preload("res://data/units/sdkfz_251.tres")

const CREDITS: int = 4000
const TRUCKS: int = 2
## Het vliegveld met de basis, binnen de hekken.
const AIRFIELD: Rect2i = Rect2i(8, 37, 72, 48)
## Hier stijgen de Thunderbolts op; er mag niet gebouwd worden.
const RUNWAY: Rect2i = Rect2i(10, 55, 60, 7)
## Wie door de zuidpoort komt, gaat hierheen: midden op de baan, vlak bij de toestellen.
const AIRFIELD_GOAL: Vector2i = Vector2i(38, 58)
## Daarvoor rijden ze via deze plekken met een boog om de hekken heen.
const AIRFIELD_DETOUR: Array[Vector2i] = [Vector2i(108, 92), Vector2i(52, 97)]
const DETOUR_REACH: float = 12.0
const AIRFIELD_TAG: String = "airfield"
const TOWN: Rect2i = Rect2i(110, 48, 22, 24)
const TOWN_SURROUNDINGS: Rect2i = Rect2i(103, 44, 32, 30)
## Midden op de brug tussen Montreval en het kasteel.
const TOWN_BRIDGE: Vector2i = Vector2i(137, 60)
const TOWN_SQUARE: Vector2i = Vector2i(121, 60)
## Het park van het kasteel, binnen de muur.
const PARK: Rect2i = Rect2i(172, 36, 44, 48)
const COURTYARD: Vector2i = Vector2i(199, 62)
const CLEARING: Vector2i = Vector2i(159, 16)
const CLEARING_AREA: Rect2i = Rect2i(149, 7, 21, 18)
## Vanaf hier komt het peloton dat na de bevrijding van Montreval helpt.
const PLATOON_ENTRY: Vector2i = Vector2i(10, 58)
const NORTH_FLANK: Vector2i = Vector2i(100, 24)

## Aanvallen. Per moeilijkheid waar er drie getallen staan.
const FIRST_ATTACK: float = 100.0
const SECOND_ATTACK: float = 280.0
const ATTACK_INTERVAL: Array[float] = [125.0, 105.0, 85.0]
const ATTACKS: int = 60
const MAX_SOLDIERS: Array[int] = [10, 13, 16]
const MAX_PANZERS: Array[int] = [2, 3, 4]
## Van elke drie aanvallen komt de laatste door de zuidpoort.
const AIRFIELD_EVERY: int = 3
## Zo lang van tevoren klinkt met een radar het alarm.
const RADAR_ALARM: float = 20.0
const EASY_LEAVES_OUT: int = 5

## Het zware kanon achter het kasteel schiet steeds op troepen bij Montreval.
const SIEGE_START: float = 210.0
const SIEGE_INTERVAL: Array[float] = [60.0, 48.0, 38.0]
const SIEGE_SHELLS: Array[int] = [3, 4, 5]
const SIEGE_RADIUS: float = 3.5
const SIEGE_SECONDS: float = 3.5
const SIEGE_SHOTS: int = 100
## Bij het plein van Montreval, de westpoort en de noordpoort van het kasteel, de brug, en de
## andere twee poorten.
const SNIPER_POSTS: Array[Vector2i] = [
	Vector2i(118, 62), Vector2i(180, 60), Vector2i(196, 42), Vector2i(131, 58),
	Vector2i(194, 78), Vector2i(210, 60),
]
## Zo dicht bij elkaar telt een groep als één doel.
const CLUSTER: float = 4.0

## De tankcolonne: komt aan in het noorden, rust vijf minuten en rijdt naar het kasteel.
const COLUMN_TIME: float = 480.0
const COLUMN_LEAVES: float = 840.0
const COLUMN_TAG: String = "column"
const COLUMN_TANKS: Array[int] = [2, 3, 4]
## Van zo ver komen verdedigers in het park op indringers af.
const DEFENCE_REACH: Array[float] = [22.0, 26.0, 30.0]
## Reserves die uit het kasteel komen zodra het park wordt aangevallen, en zoveel seconden
## daarna nog eens.
const RESERVE_SOLDIERS: Array[int] = [13, 15, 18]
const RESERVE_PANZERS: Array[int] = [3, 4, 5]
const SECOND_RESERVE: float = 75.0


func get_key() -> String:
	return "castle"


func get_map_path() -> String:
	return "res://data/maps/castle.json"


func get_title() -> String:
	return "HET KASTEEL IN DE SNEEUW"


func get_date_line() -> String:
	return "21 december 1944, Montreval"


## Zonsondergang boven de sneeuw: warm, laag licht met een dunne gouden waas.
func get_mood() -> Mood:
	var mood: Mood = Mood.create(Color(1.0, 0.85, 0.78), 0.07, Color(0.96, 0.68, 0.48), 0.1)
	mood.vignette = 0.3
	return mood


func get_season() -> Season.Kind:
	return Season.Kind.WINTER


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'De Duitsers zijn door onze linies gebroken. Verover hun hoofdkwartier, "
		+ "het KASTEEL in het oosten. Onze houwitsers halen dat niet.\n"
		+ "Je basis ligt op het vliegveld. De drie THUNDERBOLTS vliegen samen, dus bewaak ze "
		+ "goed. Waar je de LUCHTAFWEER uitschakelt, vallen ze een keer extra aan.\n"
		+ "Hun aanvallen komen uit MONTREVAL. Een brug kun je bombarderen, maar dan ben je hem "
		+ "zelf ook kwijt.'"
	)


func get_briefing_name() -> String:
	return "castle"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"In de grote zaal van het kasteel brandt de haard nog. Riley veegt de sneeuw van zijn "
			+ "helm en trekt een kaart onder de as vandaan. Ergens achter de heuvels is met rood een "
			+ "fabriek omcirkeld. Ernaast ligt een tekening van een tank, zwaarder dan alles wat ze "
			+ "ooit zagen. Walker houdt het papier bij het vuur. 'Ze bouwen er iets nieuws, "
			+ "sergeant. En dit is waar.'\n\nWordt vervolgd."
		)
	return "De sneeuw valt over het stille vliegveld. In het kasteel gaan de lichten aan."


## Zonder Command Post, want houwitsers komen hier niet.
func get_later_products() -> Array[String]:
	return ["command_post", "anti_air_gun"]


func has_artillery_support() -> bool:
	return false


func get_start_credits() -> int:
	return CREDITS


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [Building.new(YARD, layout.get_yard("player"))]
	_add_own(buildings, "power", POWER)
	_add_own(buildings, "barracks", BARRACKS)
	_add_own(buildings, "depots", DEPOT)
	_add_own(buildings, "posts", POST)
	_add_own(buildings, "p47s", THUNDERBOLT)
	_add_buildings(buildings, "bunkers", BUNKER)
	_add_buildings(buildings, "posts", GERMAN_POST)
	_add_buildings(buildings, "guns", GERMAN_GUN)
	_add_buildings(buildings, "flaks", FLAK)
	_add_buildings(buildings, "dumps", DUMP)
	_add_buildings(buildings, "siege", SIEGE_GUN)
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
	_add_units(units, "enemy", "medics", GERMAN_MEDIC)
	_add_units(units, "player", "riflemen", RIFLEMAN)
	_add_units(units, "player", "bazookas", BAZOOKA)
	_add_units(units, "player", "medics", MEDIC)
	_add_units(units, "player", "mortars", AMERICAN_MORTAR)
	_add_units(units, "player", "shermans", SHERMAN)
	_add_units(units, "player", "greyhounds", GREYHOUND)
	_add_units(units, "player", "halftracks", HALFTRACK)
	return units


func start(simulation: Simulation) -> void:
	simulation.air.runway = RUNWAY
	simulation.zones.append(ZoneHold.create(PLAYER, PARK, PARK, 1.0))
	simulation.zones.append(ZoneHold.create(PLAYER, TOWN, TOWN_SURROUNDINGS, 1.0))
	var depot: Vector2i = layout.get_cells("player", "depots")[0]
	var trucks: Array[Unit] = []
	for cell: Vector2i in simulation.find_free_cells(depot + Vector2i(1, 4), TRUCKS):
		var truck: Unit = Unit.new(TRUCK, cell, Vector2.RIGHT, PLAYER)
		if simulation.add_unit(truck):
			trucks.append(truck)
	simulation.execute(HarvestCommand.new(trucks, _find_supply(simulation, depot)))
	_update_air_support(simulation)


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Verover het kasteel", _is_castle_taken),
		Objective.new("Extra: bevrijd Montreval", _is_town_free),
		Objective.new(
			"Extra: schakel de luchtafweer bij Montreval uit", _is_flak_gone.bind(TOWN_SURROUNDINGS)
		),
		Objective.new("Extra: vernietig het kanon achter het kasteel", _is_siege_gun_gone),
		Objective.new("Extra: vernietig de brandstofopslag in het zuiden", _is_fuel_gone),
		Objective.new("Extra: vernietig de tankcolonne in het noorden", _is_column_gone),
	]


func create_events() -> Array[MissionEvent]:
	var events: Array[MissionEvent] = [
		say(
			CAPTAIN,
			"Zo zie je Varencourt terug, luitenant. Van de herfst is niets meer over. De "
			+ "Thunderbolts staan klaar en vliegen samen. Druk op F voor bommen of op G voor hun "
			+ "boordwapens, en wijs een plek aan.",
			always, 1.5
		),
		say(
			SERGEANT, "Beweging bij Montreval, en in het bos. Dat worden er veel! Zet je schrap!",
			_is_time.bind(FIRST_ATTACK - 22.0), 0.0
		),
		say(
			CAPTAIN,
			"Dat was de eerste klap. Er komen er meer, zolang Montreval van hen is. Bouw een "
			+ "Ammunition Depot en dan een Radar Post, dan zie je ze aankomen.",
			_is_time.bind(FIRST_ATTACK + 75.0), 0.0
		),
		say(
			SERGEANT,
			"De radar draait! Rechtsboven zie je wanneer ze komen en waarvandaan. Met de spatiebalk "
			+ "kijk je daar.",
			_has_radar, 0.5
		),
		warn_for_flak(),
		say(
			CAPTAIN,
			"We zijn een Thunderbolt kwijt. Je kunt een nieuwe bestellen bij de gebouwen. Zet hem op "
			+ "het vliegveld neer.",
			_has_lost_plane, 7.0
		),
		say(
			SERGEANT,
			"Die groep rijdt om de hekken heen! Ze komen door de poort in het zuiden. Stuur er "
			+ "troepen heen, anders schieten ze onze Thunderbolts kapot.",
			_is_airfield_threatened, 12.0
		),
		say(
			SERGEANT,
			"Ze zitten op ons vliegveld! Zo kan er niemand opstijgen. Jaag ze weg!",
			_is_airfield_lost, 0.0
		),
		say(
			CAPTAIN,
			"Montreval is vrij! Een peloton met twee Shermans is naar je op weg. Reken er wel op dat "
			+ "ze nu vanuit het kasteel komen.",
			_is_town_free, 0.5, _send_platoon
		),
		say(
			CAPTAIN,
			"De luchtafweer bij Montreval zwijgt! De Thunderbolts vallen meteen aan. Deze krijg je "
			+ "van ons.",
			_can_reward.bind(TOWN_SURROUNDINGS), 0.5, _reward.bind(TOWN_SURROUNDINGS)
		),
		say(
			CAPTAIN,
			"Boven het kasteel is de lucht vrij! De Thunderbolts zijn al onderweg.",
			_can_reward.bind(PARK), 0.5, _reward.bind(PARK)
		),
		say(
			SERGEANT,
			"Granaten! Dat is een zwaar kanon, achter het kasteel. Te voet kom je daar nooit. Dit is "
			+ "werk voor de Thunderbolts!",
			_is_shelled, 1.0
		),
		say(
			CAPTAIN, "Dat kanon doet het nooit meer. Montreval kan opgelucht ademhalen.",
			_is_siege_gun_gone, 1.0
		),
		say(
			SERGEANT,
			"De brug ligt in de rivier! Hun troepen moeten nu omrijden. Wij ook, trouwens.",
			_has_lost_bridge, 1.0
		),
		say(
			SERGEANT, "Wat een vuur! Dat was al hun brandstof. Zo krijgen ze weinig tanks meer op pad.",
			_is_fuel_gone, 1.0
		),
		say(
			CAPTAIN,
			"Een colonne tanks, van het noordoosten op weg naar het kasteel. Ze stoppen op de open "
			+ "plek in het noordelijke bos. Over vijf minuten rijden ze door. Pak ze daar.",
			_is_time.bind(COLUMN_TIME), 0.0, _send_column
		),
		say(
			SERGEANT, "De tankcolonne rijdt weer. Straks staan ze bij het kasteel!",
			_is_column_leaving, 0.0, _move_column
		),
		say(
			CAPTAIN, "Die tanks zien ze bij het kasteel nooit meer terug. Goed werk.",
			_is_column_gone, 1.0
		),
		say(
			SERGEANT,
			"Daar is het kasteel. Kijk eens wat een geschut! Haal eerst de luchtafweer weg, dan kunnen "
			+ "de Thunderbolts erbij.",
			_has_reached_castle, 0.5
		),
	]
	# Een tweede groep volgt later, als de speler er dan nog staat.
	events.append(MissionEvent.new(_is_castle_under_attack, 4.0, null, _send_reserves))
	events.append(MissionEvent.new(_is_castle_under_attack, SECOND_RESERVE, null, _send_reserves))
	events.append(
		say(SERGEANT, "De deuren gaan open! Daar komt hun reserve!", _is_castle_under_attack, 4.0)
	)
	for i: int in range(SIEGE_SHOTS):
		var moment: float = SIEGE_START + i * SIEGE_INTERVAL[difficulty]
		events.append(MissionEvent.new(_is_time.bind(moment), 0.0, null, _fire_siege_gun))
	for i: int in range(ATTACKS):
		var at: float = get_attack_time(i)
		events.append(MissionEvent.new(_is_time.bind(at - RADAR_ALARM), 0.0, null, _warn.bind(i)))
		events.append(MissionEvent.new(_is_time.bind(at), 0.0, null, _send_attack.bind(i)))
	return events


## Met een radar: wanneer en waarvandaan de volgende aanval komt.
func get_status(simulation: Simulation) -> MissionStatus:
	if _is_airfield_lost(simulation):
		return MissionStatus.new("VLIEGVELD BEZET", "Geen luchtsteun", true)
	if not _has_radar(simulation) or _is_castle_under_attack(simulation):
		return null
	for i: int in range(ATTACKS):
		var left: float = get_attack_time(i) - simulation.get_seconds()
		if left > 0.0:
			var origin: String = "kasteel" if _is_castle_origin(simulation) else "Montreval"
			var text: String = "Uit %s over %s" % [origin, _format(left)]
			var title: String = "RADAR: ZUIDPOORT" if is_airfield_attack(i) else "RADAR: OOSTPOORT"
			return MissionStatus.new(title, text, left <= RADAR_ALARM)
	return null


func get_outcome(simulation: Simulation) -> Outcome:
	return Outcome.WON if _is_castle_taken(simulation) else Outcome.OPEN


func command_enemy(simulation: Simulation) -> void:
	_update_air_support(simulation)
	_drop_passengers(simulation, AIRFIELD)
	for unit: Unit in simulation.get_team_units(ENEMY):
		if not _is_waiting(unit):
			continue
		if AIRFIELD.has_point(unit.get_cell()):
			_attack_nearest(simulation, unit)
		elif unit.tag == AIRFIELD_TAG:
			_lead_to_airfield(simulation, unit)
	_defend_castle(simulation)


func get_home() -> Vector2i:
	return layout.get_yard("player") + Vector2i(6, 7)


func get_attack_time(index: int) -> float:
	if index == 0:
		return FIRST_ATTACK
	return SECOND_ATTACK + (index - 1) * ATTACK_INTERVAL[difficulty]


static func is_airfield_attack(index: int) -> bool:
	return index % AIRFIELD_EVERY == AIRFIELD_EVERY - 1


## Wat er in deze aanval meekomt. De eerste is groot; daarna groeien ze langzaam. Zonder
## brandstof rijden er nauwelijks tanks mee.
func get_attack(index: int, has_fuel: bool) -> Array[UnitType]:
	var types: Array[UnitType] = []
	if index == 0:
		types.assign(_with_engineer(_squad([8, 10, 13][difficulty]) + _scouts(2) + _repeat(PANZER, [1, 1, 2][difficulty])))
		return types
	var panzers: int = mini((index + 1) / 2, MAX_PANZERS[difficulty])
	if not has_fuel:
		panzers = panzers / 2 if index % 2 == 0 else 0
	var soldiers: int = mini([5, 6, 8][difficulty] + index / 2, MAX_SOLDIERS[difficulty])
	if is_airfield_attack(index):
		# Een kleinere groep: de speler moet er zijn leger voor opdelen.
		soldiers = ceili(soldiers * 0.6)
		panzers = ceili(panzers * 0.5)
	types.assign(
		_with_engineer(
			_squad(soldiers)
			+ _repeat(SCOUT, index % 2) + _repeat(PANZER, panzers)
			+ _repeat(GERMAN_HALFTRACK, int(index % 5 == 4 and difficulty != Difficulty.Level.EASY))
		)
	)
	return types


func _send_attack(simulation: Simulation, index: int) -> void:
	if _is_castle_under_attack(simulation):
		return
	var types: Array[UnitType] = get_attack(index, not _is_fuel_gone(simulation))
	if is_airfield_attack(index):
		for unit: Unit in simulation.spawn_group(
			ENEMY, types, _get_origin(simulation), AIRFIELD_DETOUR[0]
		):
			unit.tag = AIRFIELD_TAG
			for passenger: Unit in unit.passengers:
				passenger.tag = AIRFIELD_TAG
		return
	var goal: Vector2i = get_home()
	if index > 0 or _is_town_free(simulation):
		simulation.spawn_group(ENEMY, types, _get_origin(simulation), goal)
		return
	# De eerste klap komt van twee kanten.
	var half: int = types.size() / 3
	simulation.spawn_group(ENEMY, types.slice(half), _get_origin(simulation), goal)
	simulation.spawn_group(ENEMY, types.slice(0, half), NORTH_FLANK, goal)


## Wie onderweg naar het vliegveld stilstaat, gaat verder naar de volgende plek. Welke dat
## is, volgt uit waar hij staat: ze rijden van oost naar west.
func _lead_to_airfield(simulation: Simulation, unit: Unit) -> void:
	var goal: Vector2i = AIRFIELD_GOAL
	for place: Vector2i in AIRFIELD_DETOUR:
		if unit.position.x > place.x and unit.position.distance_to(place) > DETOUR_REACH:
			goal = place
			break
	var group: Array[Unit] = [unit]
	simulation.execute(AttackMoveCommand.new(group, goal))


func _send_reserves(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_squad(RESERVE_SOLDIERS[difficulty]) + _repeat(PANZER, RESERVE_PANZERS[difficulty])
			+ _repeat(GERMAN_MEDIC, 1)
		)
	)
	simulation.spawn_group(ENEMY, types, layout.get_entry("castle"), COURTYARD)


func _get_origin(simulation: Simulation) -> Vector2i:
	return layout.get_entry("castle" if _is_castle_origin(simulation) else "town")


## Zonder Montreval, of zonder brug erheen, komen de aanvallen helemaal uit het kasteel.
func _is_castle_origin(simulation: Simulation) -> bool:
	return _is_town_free(simulation) or _is_town_bridge_gone(simulation)


## Schiet op de grootste groep bij Montreval. Is daar niemand, dan blijft het stil.
func _fire_siege_gun(simulation: Simulation) -> void:
	var troops: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return TOWN_SURROUNDINGS.has_point(unit.get_cell())
	)
	if troops.is_empty() or _is_siege_gun_gone(simulation):
		return
	var place: Vector2 = _find_crowd(troops)
	for gun: Building in simulation.teams[ENEMY].buildings:
		if gun.type == SIEGE_GUN:
			gun.combat.turret_angle = gun.position.angle_to_point(place)
			simulation.gun_fired.emit(gun)
	simulation.bombard(ENEMY, place, SIEGE_RADIUS, SIEGE_SHELLS[difficulty], SIEGE_SECONDS)


## De gratis aanval: bommen op waar de meeste vijanden bij elkaar staan.
func _reward(simulation: Simulation, area: Rect2i) -> void:
	var enemies: Array[Unit] = _get_enemies_in(simulation, area)
	if not enemies.is_empty():
		simulation.air.send_squadron(PLAYER, _find_crowd(enemies).round())


## Er moet ook nog iets te raken zijn, en een toestel klaarstaan.
static func _can_reward(simulation: Simulation, area: Rect2i) -> bool:
	return (
		_is_flak_gone(simulation, area)
		and simulation.air.is_available(PLAYER)
		and not simulation.teams[PLAYER].get_waiting_aircraft().is_empty()
		and not _get_enemies_in(simulation, area).is_empty()
	)


static func _get_enemies_in(simulation: Simulation, area: Rect2i) -> Array[Unit]:
	return simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return area.has_point(unit.get_cell())
	)


## De unit met de meeste anderen om zich heen.
static func _find_crowd(units: Array[Unit]) -> Vector2:
	var best: Vector2 = units[0].position
	var most: int = 0
	for unit: Unit in units:
		var near: int = units.filter(
			func(other: Unit) -> bool:
				return other.position.distance_to(unit.position) <= CLUSTER
		).size()
		if near > most:
			most = near
			best = unit.position
	return best


func _warn(simulation: Simulation, _index: int) -> void:
	if _has_radar(simulation) and not _is_castle_under_attack(simulation):
		simulation.attack_detected.emit(Vector2(_get_origin(simulation)))


func _send_platoon(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(
		_repeat(RIFLEMAN, 6) + _repeat(BAZOOKA, 2) + _repeat(MEDIC, 1) + _repeat(SHERMAN, 2)
	)
	simulation.spawn_group(PLAYER, types, PLATOON_ENTRY, TOWN_SQUARE)


func _send_column(simulation: Simulation) -> void:
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_repeat(PANZER, COLUMN_TANKS[difficulty]) + _repeat(LUCHS, 1) + _squad(3 + int(difficulty))
		)
	)
	for unit: Unit in simulation.spawn_group(
		ENEMY, types, layout.get_entry("northeast"), CLEARING
	):
		unit.tag = COLUMN_TAG if unit.type.is_vehicle() else ""


## De soldaten op de open plek gaan mee.
func _move_column(simulation: Simulation) -> void:
	var group: Array[Unit] = simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool:
			return unit.tag == COLUMN_TAG or CLEARING_AREA.has_point(unit.get_cell())
	)
	simulation.execute(AttackMoveCommand.new(group, COURTYARD))


## Luchtsteun is er zolang er een toestel heel is en niemand het vliegveld bezet houdt.
func _update_air_support(simulation: Simulation) -> void:
	var state: TeamState = simulation.teams[PLAYER]
	state.has_air_support = state.count_aircraft() > 0 and not _is_airfield_lost(simulation)


## Wie het park binnenkomt, krijgt de verdedigers uit de buurt op zich af.
func _defend_castle(simulation: Simulation) -> void:
	var intruders: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return PARK.grow(3).has_point(unit.get_cell())
	)
	if intruders.is_empty():
		return
	for unit: Unit in simulation.get_team_units(ENEMY):
		if unit.type.weapon == null or not _is_waiting(unit) or not PARK.has_point(unit.get_cell()):
			continue
		var nearest: Unit = intruders[0]
		for intruder: Unit in intruders:
			if unit.position.distance_to(intruder.position) < unit.position.distance_to(nearest.position):
				nearest = intruder
		if unit.position.distance_to(nearest.position) <= DEFENCE_REACH[difficulty]:
			var group: Array[Unit] = [unit]
			simulation.execute(AttackMoveCommand.new(group, nearest.get_cell()))


func _add_own(buildings: Array[Building], group: String, type: BuildingType) -> void:
	for cell: Vector2i in layout.get_cells("player", group):
		buildings.append(Building.new(type, cell))


static func _find_supply(simulation: Simulation, from: Vector2i) -> SupplyPoint:
	var best: SupplyPoint = simulation.supply_points[0]
	for point: SupplyPoint in simulation.supply_points:
		if point.cell.distance_squared_to(from) < best.cell.distance_squared_to(from):
			best = point
	return best


static func _is_castle_taken(simulation: Simulation) -> bool:
	return _is_zone_held(simulation, 0)


static func _is_town_free(simulation: Simulation) -> bool:
	return _is_zone_held(simulation, 1)


static func _is_fuel_gone(simulation: Simulation) -> bool:
	return not simulation.teams[ENEMY].owns(DUMP)


static func _is_flak_gone(simulation: Simulation, area: Rect2i) -> bool:
	return not simulation.teams[ENEMY].buildings.any(
		func(building: Building) -> bool:
			return building.type == FLAK and area.has_point(building.cell)
	)


static func _is_siege_gun_gone(simulation: Simulation) -> bool:
	return not simulation.teams[ENEMY].owns(SIEGE_GUN)


static func _is_shelled(simulation: Simulation) -> bool:
	return not simulation.barrages.is_empty()


static func _has_lost_bridge(simulation: Simulation) -> bool:
	return not simulation.blown_bridges.is_empty()


static func _is_town_bridge_gone(simulation: Simulation) -> bool:
	return simulation.map.get_terrain_id(TOWN_BRIDGE) != TerrainCatalog.Id.BRIDGE


static func _has_radar(simulation: Simulation) -> bool:
	return simulation.teams[PLAYER].has_radar()


## Er is een groep onderweg naar de zuidpoort.
static func _is_airfield_threatened(simulation: Simulation) -> bool:
	return simulation.get_team_units(ENEMY).any(
		func(unit: Unit) -> bool: return unit.tag == AIRFIELD_TAG
	)


## Er staan vijanden op het vliegveld en niemand van de speler verdedigt het.
func _is_airfield_lost(simulation: Simulation) -> bool:
	var has_enemy: bool = false
	for unit: Unit in simulation.units:
		if AIRFIELD.has_point(unit.get_cell()) and unit.type.weapon != null:
			if unit.team == PLAYER:
				return false
			has_enemy = true
	return has_enemy


static func _has_lost_plane(simulation: Simulation) -> bool:
	return simulation.air.strikes.any(
		func(strike: AirStrike) -> bool: return strike.team == PLAYER and strike.is_downed()
	)


## Zolang er in het park gevochten wordt, blijft iedereen daar.
static func _is_castle_under_attack(simulation: Simulation) -> bool:
	return simulation.get_team_units(PLAYER).any(
		func(unit: Unit) -> bool: return PARK.has_point(unit.get_cell())
	)


static func _has_reached_castle(simulation: Simulation) -> bool:
	return simulation.get_team_units(PLAYER).any(
		func(unit: Unit) -> bool: return PARK.grow(8).has_point(unit.get_cell())
	)


static func _has_column(simulation: Simulation) -> bool:
	return simulation.get_team_units(ENEMY).any(
		func(unit: Unit) -> bool: return unit.tag == COLUMN_TAG
	)


static func _is_column_leaving(simulation: Simulation) -> bool:
	return _is_time(simulation, COLUMN_LEAVES) and _has_column(simulation)


static func _is_column_gone(simulation: Simulation) -> bool:
	return _is_time(simulation, COLUMN_TIME + 1.0) and not _has_column(simulation)
