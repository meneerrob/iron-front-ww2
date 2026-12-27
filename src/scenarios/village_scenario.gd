class_name VillageScenario
extends MissionScenario
## Campagne, missie 3: bouw een basis en verover het zwaar verdedigde
## Sainte-Marguerite. De Duitsers bouwen niet, maar sturen wel troepen. Twee extra
## doelen helpen de speler: het kruispunt in het noorden en het verzet in het oosten.

const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const GERMAN_HALFTRACK: UnitType = preload("res://data/units/sdkfz_251.tres")
const MORTAR: UnitType = preload("res://data/units/german_mortar.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")

const CREDITS: int = 5000
const VILLAGE: Rect2i = Rect2i(41, 50, 45, 47)
const WEST_EDGE: Rect2i = Rect2i(41, 66, 10, 16)
const SOUTH_EDGE: Rect2i = Rect2i(56, 86, 14, 11)
const SQUARE: Rect2i = Rect2i(58, 68, 11, 11)
## Vlak voor het monument, want dat staat in het midden.
const SQUARE_CENTER: Vector2i = Vector2i(63, 74)
const HOME_AREA: Rect2i = Rect2i(0, 88, 27, 32)
## Hier komen de verse troepen voor het dorp langs.
const CROSSROADS: Rect2i = Rect2i(53, 7, 18, 15)
## De hoeve waar het verzet wacht.
const RESISTANCE_FARM: Rect2i = Rect2i(118, 33, 22, 18)
const RESISTANCE_CREDITS: int = 2000
## De huizen rond die hoeve, op volgorde van afstand; elk met zoveel vijanden, per moeilijkheid.
const GUARD_HOUSES: int = 4
const HOUSE_GUARDS: Array[int] = [2, 3, 4]
const RESISTANCE_HOUSE: String = "stone_farm_1"
const EASY_LEAVES_OUT: int = 4
const HOLD_SECONDS: float = 60.0
## Aanvallen op de basis van de speler, per moeilijkheid. Ze gaan door tot het dorp leeg is.
const FIRST_RAID: Array[float] = [240.0, 210.0, 200.0]
const RAID_INTERVAL: Array[float] = [140.0, 120.0, 120.0]
const RAIDS: int = 40
const RAID_SOLDIERS: Array[int] = [2, 4, 5]
const MAX_RAID_SOLDIERS: Array[int] = [6, 9, 9]
## Elke derde aanval is een offensief: anderhalf keer zoveel soldaten, van twee kanten tegelijk.
const OFFENSIVE_EVERY: int = 3
const OFFENSIVE_SCALE: float = 1.5
## Vanaf deze aanval rijdt er een Panzer mee, en drie aanvallen later nog een.
const FIRST_PANZER_RAID: Array[int] = [6, 4, 4]
const MAX_RAID_PANZERS: Array[int] = [1, 1, 1]
## Zolang de Duitsers het dorp hebben, vullen ze hun verdediging aan.
## Per moeilijkheid.
const REFILL_INTERVAL: Array[float] = [120.0, 110.0, 105.0]
const REFILLS: int = 12
const BUNKER_GROUPS: Array[String] = ["west_bunkers", "south_bunkers", "bunkers"]
const POST_GROUPS: Array[String] = ["west_posts", "south_posts", "posts", "supply_posts", "crossroads_posts"]
const GUN_GROUPS: Array[String] = ["west_guns", "south_guns", "guns"]


func get_key() -> String:
	return "village"


func get_map_path() -> String:
	return "res://data/maps/sainte_marguerite.json"


func get_title() -> String:
	return "SAINTE-MARGUERITE"


func get_date_line() -> String:
	return "12 juni 1944, voor Sainte-Marguerite"


## Warm licht aan het eind van de middag.
func get_mood() -> Mood:
	return Mood.create(Color(1.0, 0.92, 0.78), 0.05, Color(0.9, 0.76, 0.55), 0.16)


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'Elke weg in deze streek loopt over het plein van Sainte-Marguerite. "
		+ "Wie het dorp heeft, bepaalt wie er rijdt. De Duitsers hebben de westkant dichtgezet "
		+ "met bunkers en geschut; aan de zuidkant staat minder. Bouw eerst een stevige basis. "
		+ "Shermans heb ik nog niet: het moet met Stuarts, bazooka's en mortieren. Houd ook je basis "
		+ "bezet, want ze blijven komen tot het dorp van ons is. "
		+ "Hun verse troepen komen over het KRUISPUNT in het noorden: bezet dat, dan houdt het op. "
		+ "En in een hoeve aan de overkant van de rivier zit het VERZET. De Duitsers zitten in de "
		+ "huizen eromheen. Kom je erdoor, dan wijst het verzet hun mortieren aan.'"
	)


func get_briefing_name() -> String:
	return "sainte_marguerite"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"De kerkklok van Sainte-Marguerite luidt voor het eerst in maanden. Riley telt de "
			+ "gevangenen, Walker telt de munitie. 'Ze komen terug,' zegt hij. 'Met alles wat ze "
			+ "nog hebben.'"
		)
	return "Fox Company trekt zich terug. Op de kerktoren van Sainte-Marguerite blijft de wacht staan."


## De Sherman komt pas in missie 4.
func get_later_products() -> Array[String]:
	return super() + (["m4_sherman"] as Array[String])


func get_start_credits() -> int:
	return CREDITS


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [Building.new(YARD, layout.get_yard("player"))]
	for group: String in BUNKER_GROUPS:
		_add_buildings(buildings, group, BUNKER)
	for group: String in POST_GROUPS:
		_add_buildings(buildings, group, GERMAN_POST)
	for group: String in GUN_GROUPS:
		if difficulty != Difficulty.Level.EASY or group != "guns":
			_add_buildings(buildings, group, GERMAN_GUN)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	for group: String in ["soldiers", "supply_soldiers", "crossroads_soldiers", "farm_soldiers"]:
		_add_units(units, "enemy", group, GERMAN)
	if difficulty == Difficulty.Level.EASY:
		_thin_out(units, EASY_LEAVES_OUT)
	elif difficulty == Difficulty.Level.HARD:
		_add_units(units, "enemy", "hard", GERMAN)
	_add_units(units, "enemy", "panzers", PANZER)
	_add_units(units, "enemy", "scouts", SCOUT)
	_add_units(units, "enemy", "crossroads_scouts", SCOUT)
	_add_units(units, "enemy", "mortars", MORTAR)
	_add_units(units, "player", "riflemen", RIFLEMAN)
	_add_units(units, "player", "bazookas", BAZOOKA)
	_add_units(units, "player", "greyhounds", GREYHOUND)
	_add_units(units, "player", "stuarts", STUART)
	return units


func start(simulation: Simulation) -> void:
	simulation.zones.append(ZoneHold.create(PLAYER, SQUARE, VILLAGE, HOLD_SECONDS))
	for area: Rect2i in [CROSSROADS, RESISTANCE_FARM]:
		simulation.zones.append(ZoneHold.create(PLAYER, area, area, 1.0))
	_guard_resistance(simulation)


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Bouw Barracks en een War Factory", _has_base),
		Objective.new("Breek door de west- of zuidkant van het dorp", _is_edge_broken),
		Objective.new("Schakel de hele verdediging uit", _is_clear.bind(VILLAGE)),
		Objective.new("Houd het plein %d seconden vast" % roundi(HOLD_SECONDS), _is_square_held),
		Objective.new("Extra: bezet het kruispunt in het noorden", _is_zone_held.bind(1)),
		Objective.new("Extra: bereik het verzet in het oosten", _is_zone_held.bind(2)),
	]


func create_events() -> Array[MissionEvent]:
	var events: Array[MissionEvent] = [
		say(
			CAPTAIN, "Hier komt de basis. Bouw een Ammunition Depot, dan sturen we mortieren.",
			always, 1.5
		),
		say(
			SERGEANT,
			"Die westkant is een muur, luitenant. Mortieren eerst, of omlopen langs het zuiden.",
			_has_base, 3.0
		),
		say(
			CAPTAIN, "De Duitsers sturen troepen naar je basis. Houd wat mensen thuis.",
			always, FIRST_RAID[difficulty] - 20.0
		),
		say(SERGEANT, "We zitten erin! Huis voor huis nu, en let op de Panzers.", _is_edge_broken, 1.0),
		say(
			CAPTAIN, "Het dorp is schoon. Zet alles op het plein, want dit laten ze niet zo.",
			_is_clear.bind(VILLAGE), 1.0
		),
		say(
			SERGEANT, "Tegenaanval uit het noorden! Houd dat plein!",
			_is_clear.bind(VILLAGE), 8.0, _launch_counter_attack
		),
		say(
			SERGEANT,
			"Twee groepen tegelijk! Een uit het westen en een uit het noorden. Alles naar de basis!",
			_is_first_offensive, 1.0
		),
		say(
			SERGEANT,
			"Ze zitten in de huizen rond de hoeve. Mortieren en Stuarts eerst, dan pas naar voren.",
			_is_near_resistance, 0.5
		),
		say(
			CAPTAIN, "Het kruispunt is van ons. Het dorp krijgt geen verse troepen meer.",
			_is_zone_held.bind(1), 0.5
		),
		say(
			SERGEANT,
			"Het verzet! Ze wijzen aan waar de mortieren in het dorp staan, onze artillerie schiet "
			+ "er nu op. En we krijgen een voorraad mee.",
			_is_zone_held.bind(2), 0.5, _get_help_from_resistance
		),
	]
	for i: int in range(RAIDS):
		events.append(MissionEvent.new(_is_time.bind(_get_raid_time(i)), 0.0, null, _send_raid.bind(i)))
	for i: int in range(REFILLS):
		events.append(
			MissionEvent.new(_is_time.bind((i + 2) * REFILL_INTERVAL[difficulty]), 0.0, null, _refill.bind(i))
		)
	return events


func get_status(simulation: Simulation) -> MissionStatus:
	if simulation.zones.is_empty() or not simulation.zones[0].is_running():
		return null
	var left: int = simulation.zones[0].get_seconds_left()
	return MissionStatus.new("HOUD HET PLEIN", "Nog %d seconden" % left)


func get_outcome(simulation: Simulation) -> Outcome:
	return Outcome.WON if _is_square_held(simulation) else Outcome.OPEN


## Overvallers bij de basis van de speler zoeken na elk gevecht een nieuw doel.
func command_enemy(simulation: Simulation) -> void:
	_drop_passengers(simulation, HOME_AREA)
	for unit: Unit in simulation.get_team_units(ENEMY):
		if _is_waiting(unit) and HOME_AREA.has_point(unit.get_cell()):
			_attack_nearest(simulation, unit)


func get_home() -> Vector2i:
	return layout.get_yard("player") + Vector2i(4, 1)


## Welke units er met deze aanval meekomen. Later komen er pantserwagens en tanks bij.
func get_raid_types(index: int) -> Array[UnitType]:
	var is_easy: bool = difficulty == Difficulty.Level.EASY
	var growth: int = index / 2 if is_easy else index
	var soldiers: int = mini(RAID_SOLDIERS[difficulty] + growth, MAX_RAID_SOLDIERS[difficulty])
	var panzers: int = 0
	if index >= FIRST_PANZER_RAID[difficulty]:
		panzers = mini(1 + (index - FIRST_PANZER_RAID[difficulty]) / 3, MAX_RAID_PANZERS[difficulty])
	var transports: int = 0
	if _is_offensive(index):
		soldiers = roundi(soldiers * OFFENSIVE_SCALE)
		transports = 0 if is_easy else 1
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_repeat(GERMAN_HALFTRACK, transports) + _repeat(PANZER, panzers)
			+ _scouts(mini(2, (index + 1) / 2)) + _squad(soldiers)
		)
	)
	return types


## De units van een aanval blijven onderweg bij elkaar.
func _send_raid(simulation: Simulation, index: int) -> void:
	if _is_clear(simulation, VILLAGE):
		return
	var entries: Array[String] = ["west" if index % 2 == 0 else "northwest"]
	if _is_offensive(index):
		entries = ["west", "northwest"]
	var types: Array[UnitType] = get_raid_types(index)
	for i: int in range(entries.size()):
		var part: Array[UnitType] = []
		for j: int in range(i, types.size(), entries.size()):
			part.append(types[j])
		var group: Array[Unit] = simulation.spawn_group(
			ENEMY, part, layout.get_entry(entries[i]), get_home()
		)
		if not group.is_empty():
			var command: AttackMoveCommand = AttackMoveCommand.new(group, get_home())
			command.keeps_together = true
			simulation.execute(command)


static func _is_offensive(index: int) -> bool:
	return index % OFFENSIVE_EVERY == OFFENSIVE_EVERY - 1


func _get_raid_time(index: int) -> float:
	return FIRST_RAID[difficulty] + index * RAID_INTERVAL[difficulty]


func _is_first_offensive(simulation: Simulation) -> bool:
	return (
		_is_time(simulation, _get_raid_time(OFFENSIVE_EVERY - 1)) and not _is_clear(simulation, VILLAGE)
	)


## De huizen rond de hoeve van het verzet, de dichtstbijzijnde eerst. De hoeve zelf blijft leeg.
static func get_guard_houses(simulation: Simulation) -> Array[Obstacle]:
	var center: Vector2 = RESISTANCE_FARM.get_center()
	var houses: Array[Obstacle] = simulation.map.obstacles.filter(
		func(house: Obstacle) -> bool:
			return (
				house.type.garrison_size > 0 and RESISTANCE_FARM.has_point(house.cell)
				and not house.type.resource_path.contains(RESISTANCE_HOUSE)
			)
	)
	houses.sort_custom(
		func(a: Obstacle, b: Obstacle) -> bool:
			return a.distance_from(center) < b.distance_from(center)
	)
	return houses.slice(0, GUARD_HOUSES)


## Alleen bij het begin van de missie; daarna staan ze in het opgeslagen spel.
func _guard_resistance(simulation: Simulation) -> void:
	for house: Obstacle in get_guard_houses(simulation):
		var types: Array = _repeat(GERMAN, maxi(0, HOUSE_GUARDS[difficulty] - house.occupants.size()))
		if difficulty != Difficulty.Level.EASY and not types.is_empty():
			types[0] = ROCKET
		for type: UnitType in types:
			if not GarrisonSystem.is_open_to(house, ENEMY) or not GarrisonSystem.has_room(house):
				break
			var cells: Array[Vector2i] = simulation.find_free_cells(house.cell, 1)
			var guard: Unit = Unit.new(type, cells[0], Vector2.LEFT, ENEMY)
			if simulation.add_unit(guard):
				simulation.garrisons.enter(guard, house)


static func _is_near_resistance(simulation: Simulation) -> bool:
	return (
		not _is_zone_held(simulation, 2)
		and count_in(simulation, PLAYER, RESISTANCE_FARM.grow(8)) > 0
	)


func _refill(simulation: Simulation, index: int) -> void:
	if _is_clear(simulation, VILLAGE) or _is_zone_held(simulation, 1):
		return
	var types: Array[UnitType] = []
	types.assign(_with_engineer(_squad(2 + int(difficulty)) + _repeat(PANZER, index % 2)))
	simulation.spawn_group(ENEMY, types, layout.get_entry("north"), SQUARE_CENTER)


## Ze wijzen de mortieren in het dorp aan en delen een verborgen voorraad.
func _get_help_from_resistance(simulation: Simulation) -> void:
	simulation.teams[PLAYER].credits += RESISTANCE_CREDITS
	for unit: Unit in simulation.get_team_units(ENEMY):
		if unit.type == MORTAR and VILLAGE.has_point(unit.get_cell()):
			simulation.bombard(PLAYER, unit.position, 1.4, 4, 3.0)


func _launch_counter_attack(simulation: Simulation) -> void:
	var strength: int = 2 + int(difficulty)
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_squad(4 + 3 * strength + 2 * int(difficulty)) + _scouts(strength) + _repeat(PANZER, strength)
		)
	)
	simulation.spawn_group(ENEMY, types, layout.get_entry("north"), SQUARE_CENTER)


static func _has_base(simulation: Simulation) -> bool:
	var state: TeamState = simulation.teams[PLAYER]
	return state.owns(BARRACKS) and state.owns(FACTORY)


static func _is_edge_broken(simulation: Simulation) -> bool:
	return _is_clear(simulation, WEST_EDGE) or _is_clear(simulation, SOUTH_EDGE)


static func _is_square_held(simulation: Simulation) -> bool:
	return not simulation.zones.is_empty() and simulation.zones[0].is_held()
