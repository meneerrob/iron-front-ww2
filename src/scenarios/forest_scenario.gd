class_name ForestScenario
extends MissionScenario
## Campagne, missie 5: zoek in het bos de houwitsers die op het dorp schoten.
## Zolang ze er staan, schieten ze ook op de speler.

const FLAK: BuildingType = preload("res://data/buildings/german_flak.tres")
const HOWITZER: BuildingType = preload("res://data/buildings/german_howitzer.tres")
const DUMP: BuildingType = preload("res://data/buildings/german_ammunition_depot.tres")
const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const ROCKET: UnitType = preload("res://data/units/german_rocket.tres")
const MORTAR: UnitType = preload("res://data/units/german_mortar.tres")

const CREDITS: int = 4500
const HOWITZERS: int = 4
const SAWMILL: Rect2i = Rect2i(44, 54, 15, 14)
const GUN_AREA: Rect2i = Rect2i(76, 8, 32, 24)
const HOME_AREA: Rect2i = Rect2i(0, 66, 40, 34)
const AMBUSHES: Array[String] = [
	"north_1", "north_2", "north_3", "main_1", "main_2", "main_3", "south_1", "south_2", "south_3",
]
## Hoe vaak de houwitsers schieten, per moeilijkheid.
const SALVO_SECONDS: Array[float] = [100.0, 75.0, 58.0]
const FIRST_SALVO: float = 150.0
const SALVOS: int = 40
const SHELLS_PER_GUN: int = 3
const SALVO_RADIUS: float = 4.2
const SALVO_LENGTH: float = 5.0
const FIRST_RAID: float = 210.0
const RAID_INTERVAL: float = 135.0
const RAIDS: int = 8
const REFILL_INTERVAL: float = 140.0
const REFILLS: int = 10

var _raids: Array[EnemyWave] = []
var _ambush_cells: Dictionary[Vector2i, bool] = {}


func get_key() -> String:
	return "forest"


func get_map_path() -> String:
	return "res://data/maps/forest.json"


func get_title() -> String:
	return "DE KANONNEN IN HET BOS"


func get_date_line() -> String:
	return "17 juni 1944, Bois de Sainte-Anne"


## Vroege ochtend, met lage mist tussen de stammen en een dunne waas erboven.
func get_mood() -> Mood:
	var mood: Mood = Mood.create(Color(0.93, 0.95, 0.93), 0.14, Color(0.8, 0.86, 0.82), 0.1)
	mood.ground_mist = 0.4
	return mood


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'De kanonnen die Sainte-Marguerite kapotschoten, staan in dit bos. Vier "
		+ "zware houwitsers. Zolang ze er zijn, schieten ze op alles wat wij neerzetten. Tanks "
		+ "kunnen alleen over de paden, en daar wachten ze ons op. Infanterie kan wel tussen de "
		+ "bomen door en zit daar veilig. Stuur een Greyhound vooruit: die ziet een hinderlaag "
		+ "voordat hij toeslaat. De houtzagerij halverwege is de sleutel. Vind die kanonnen en "
		+ "maak er schroot van.'"
	)


func get_briefing_map() -> Texture2D:
	return preload("res://assets/sprites/briefing_forest.png")


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"Het is stil in het bos. Tussen de lege hulzen vindt Riley een vrachtbrief. Alle granaten "
			+ "kwamen per spoor, van station Saint-Vaast. Walker vouwt het papier dubbel. 'Dan weten "
			+ "we waar we heen moeten.'"
		)
	return "Granaten vallen tussen de bomen, tot er niemand meer is die terugschiet."


func get_later_products() -> Array[String]:
	return []


func get_start_credits() -> int:
	return CREDITS


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [Building.new(YARD, layout.get_yard("player"))]
	_add_buildings(buildings, "howitzers", HOWITZER)
	_add_buildings(buildings, "flaks", FLAK)
	_add_buildings(buildings, "dumps", DUMP)
	_add_buildings(buildings, "bunkers", BUNKER)
	_add_buildings(buildings, "posts", GERMAN_POST)
	if difficulty != Difficulty.Level.EASY:
		_add_buildings(buildings, "guns", GERMAN_GUN)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	_add_units(units, "enemy", "soldiers", GERMAN)
	for group: String in AMBUSHES:
		_add_units(units, "enemy", "ambush_" + group, GERMAN)
	if difficulty == Difficulty.Level.EASY:
		_thin_out(units)
	elif difficulty == Difficulty.Level.HARD:
		_add_units(units, "enemy", "hard", GERMAN)
	_add_ambush_support(units)
	for unit: Unit in units:
		unit.combat.is_hidden = _get_ambush_cells().has(unit.get_cell())
	_add_units(units, "enemy", "panzers", PANZER)
	_add_units(units, "enemy", "scouts", SCOUT)
	_add_units(units, "enemy", "mortars", MORTAR)
	_add_units(units, "player", "riflemen", RIFLEMAN)
	_add_units(units, "player", "bazookas", BAZOOKA)
	_add_units(units, "player", "medics", MEDIC)
	_add_units(units, "player", "halftracks", HALFTRACK)
	_add_units(units, "player", "greyhounds", GREYHOUND)
	return units


## Op Gemiddeld en Moeilijk is elke hinderlaag groter, met minstens één bazooka.
func _add_ambush_support(units: Array[Unit]) -> void:
	if difficulty == Difficulty.Level.EASY:
		return
	var is_hard: bool = difficulty == Difficulty.Level.HARD
	for group: String in AMBUSHES:
		var extra: Array[Vector2i] = layout.get_cells("enemy", "ambush_extra_" + group)
		var rockets: Array[Vector2i] = layout.get_cells("enemy", "ambush_rockets_" + group)
		for cell: Vector2i in extra.slice(0, 4 if is_hard else 2):
			units.append(Unit.new(GERMAN, cell, Vector2.LEFT, ENEMY))
		for cell: Vector2i in rockets.slice(0, 2 if is_hard else 1):
			units.append(Unit.new(ROCKET, cell, Vector2.LEFT, ENEMY))


func _get_ambush_cells() -> Dictionary[Vector2i, bool]:
	if _ambush_cells.is_empty():
		for group: String in AMBUSHES:
			for prefix: String in ["ambush_", "ambush_extra_", "ambush_rockets_"]:
				for cell: Vector2i in layout.get_cells("enemy", prefix + group):
					_ambush_cells[cell] = true
	return _ambush_cells


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Bouw Barracks en een War Factory", _has_base),
		Objective.new("Verover de houtzagerij in het midden van het bos", _is_clear.bind(SAWMILL)),
		Objective.new("Vernietig de %d houwitsers" % HOWITZERS, _are_guns_gone),
	]


func create_events() -> Array[MissionEvent]:
	var events: Array[MissionEvent] = [
		say(
			CAPTAIN, "Bouw hier je basis. De halftrack brengt acht man veilig over het bospad.",
			always, 1.5
		),
		say(
			SERGEANT,
			"We hebben een hospik bij ons. Houd hem achter de jongens, dan lapt hij ze op.",
			always, 14.0
		),
		say(
			SERGEANT, "Hinderlaag! Ga de bomen in, daar raken ze ons minder. En verkenners voorop!",
			_has_met_ambush, 0.5
		),
		say(
			SERGEANT, "Daar zijn ze weer, die kanonnen. Rode cirkels, wegwezen!",
			always, FIRST_SALVO - 6.0
		),
		say(
			CAPTAIN,
			"Mooi, de houtzagerij is van ons. Je krijgt luchtsteun: druk op F en wijs een plek aan. "
			+ "Maar bij de kanonnen staat luchtafweer. Die moet eerst weg, over de grond.",
			_is_clear.bind(SAWMILL), 1.0, _grant_air_support
		),
		warn_for_flak(),
		say(SERGEANT, "Eén kanon minder! Hoor je dat? Precies, niks.", _is_gun_lost, 0.5),
		say(
			SERGEANT, "Hier is het. Vier kanonnen, bunkers, en ze weten dat we er zijn.",
			_is_at_the_guns, 0.5
		),
	]
	for i: int in range(SALVOS):
		var at: float = FIRST_SALVO + i * SALVO_SECONDS[difficulty]
		events.append(MissionEvent.new(_is_time.bind(at), 0.0, null, _fire_salvo))
	for raid: EnemyWave in get_raids():
		events.append(
			MissionEvent.new(
				_is_time.bind(raid.seconds), 0.0, null, raid.spawn.bind(layout, get_home())
			)
		)
	for i: int in range(REFILLS):
		events.append(
			MissionEvent.new(_is_time.bind((i + 2) * REFILL_INTERVAL), 0.0, null, _refill.bind(i))
		)
	return events


func get_status(simulation: Simulation) -> MissionStatus:
	var left: int = simulation.teams[ENEMY].count(HOWITZER)
	return MissionStatus.new("HOUWITSERS", "Nog %d van %d" % [left, HOWITZERS])


func get_outcome(simulation: Simulation) -> Outcome:
	return Outcome.WON if _are_guns_gone(simulation) else Outcome.OPEN


func command_enemy(simulation: Simulation) -> void:
	for unit: Unit in simulation.get_team_units(ENEMY):
		if _is_waiting(unit) and HOME_AREA.has_point(unit.get_cell()):
			_attack_nearest(simulation, unit)


func get_raids() -> Array[EnemyWave]:
	if _raids.is_empty():
		for i: int in range(RAIDS):
			_raids.append(_create_raid(i))
	return _raids


func get_home() -> Vector2i:
	return layout.get_yard("player") + Vector2i(4, 1)


func _create_raid(index: int) -> EnemyWave:
	var soldiers: int = 3 + index
	if difficulty == Difficulty.Level.EASY:
		soldiers = 2 + index / 2
	elif difficulty == Difficulty.Level.HARD:
		soldiers += 3
	var types: Array[UnitType] = []
	types.assign(
		_repeat(GERMAN, soldiers) + _repeat(SCOUT, mini(2, (index + 1) / 2))
		+ _repeat(PANZER, maxi(0, index - 2) / 2)
	)
	return EnemyWave.new(FIRST_RAID + index * RAID_INTERVAL, ["west"] as Array[String], types)


## Elke houwitser die er nog staat, schiet mee.
func _fire_salvo(simulation: Simulation) -> void:
	var guns: Array[Building] = simulation.teams[ENEMY].buildings.filter(
		func(building: Building) -> bool: return building.type == HOWITZER
	)
	if guns.is_empty() or simulation.get_team_units(PLAYER).is_empty():
		return
	var place: Vector2 = LastStandScenario.find_cluster(simulation)
	for gun: Building in guns:
		gun.combat.turret_angle = gun.position.angle_to_point(place)
		simulation.gun_fired.emit(gun)
	simulation.bombard(ENEMY, place, SALVO_RADIUS, SHELLS_PER_GUN * guns.size(), SALVO_LENGTH)


func _refill(simulation: Simulation, index: int) -> void:
	if _are_guns_gone(simulation):
		return
	var types: Array[UnitType] = []
	types.assign(_repeat(GERMAN, 3 + 2 * int(difficulty)) + _repeat(PANZER, index % 2))
	simulation.spawn_group(ENEMY, types, layout.get_entry("east"), Vector2i(91, 21))


static func _grant_air_support(simulation: Simulation) -> void:
	simulation.teams[PLAYER].has_air_support = true


static func _has_base(simulation: Simulation) -> bool:
	var state: TeamState = simulation.teams[PLAYER]
	return state.owns(BARRACKS) and state.owns(FACTORY)


static func _are_guns_gone(simulation: Simulation) -> bool:
	return not simulation.teams[ENEMY].owns(HOWITZER)


static func _is_gun_lost(simulation: Simulation) -> bool:
	return simulation.teams[ENEMY].count(HOWITZER) < HOWITZERS


static func _is_at_the_guns(simulation: Simulation) -> bool:
	return count_in(simulation, PLAYER, GUN_AREA) >= 3


## Er ligt iemand in een hinderlaagvak die niet meer verborgen is.
static func _has_met_ambush(simulation: Simulation) -> bool:
	return simulation.combat.ambush.revealed_count > 0
