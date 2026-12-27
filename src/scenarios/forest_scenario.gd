class_name ForestScenario
extends MissionScenario
## Campagne, missie 5: verover de basis met de houwitsers die op het dorp schoten.
## Tot die tijd schieten ze ook op de speler. De houwitsers zelf blijven heel: in
## missie 6 zijn ze van de speler. Twee extra doelen laten ze minder vaak schieten: de
## uitkijktoren in het noorden en het munitiekonvooi in het zuiden.

const AID_POST: BuildingType = preload("res://data/buildings/german_first_aid_post.tres")
const HOWITZER: BuildingType = preload("res://data/buildings/german_howitzer.tres")
const DUMP: BuildingType = preload("res://data/buildings/german_ammunition_depot.tres")
const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const GERMAN_MEDIC: UnitType = preload("res://data/units/german_medic.tres")
const GERMAN_HALFTRACK: UnitType = preload("res://data/units/sdkfz_251.tres")
const MORTAR: UnitType = preload("res://data/units/german_mortar.tres")

## Scherpschutters: houtzagerij, houwitsers, uitkijktoren, kruispunt, open plek in het zuiden.
const SNIPER_POSTS: Array[Vector2i] = [
	Vector2i(66, 70), Vector2i(116, 18), Vector2i(72, 31), Vector2i(94, 52), Vector2i(74, 102),
	Vector2i(118, 23),
]
const TRUCK: UnitType = preload("res://data/units/german_truck.tres")

const CREDITS: int = 4500
const HOWITZERS: int = 4
const SAWMILL: Rect2i = Rect2i(58, 66, 15, 14)
const GUN_AREA: Rect2i = Rect2i(104, 8, 32, 24)
const GUN_CENTER: Vector2i = Vector2i(119, 21)
const TOWER_AREA: Rect2i = Rect2i(63, 21, 17, 13)
## De open plek waar het konvooi rust voordat het naar de houwitsers rijdt.
const CLEARING: Rect2i = Rect2i(69, 97, 18, 14)
const CLEARING_CENTER: Vector2i = Vector2i(78, 104)
const CONVOY_TIME: float = 360.0
const CONVOY_LEAVES: float = 660.0
const CONVOY_TRUCKS: int = 3
## Van hieruit komen de Duitsers hun basis verdedigen, met de post op het kruispunt.
const DEFENCE_AREA: Rect2i = Rect2i(92, 2, 48, 58)
## Zo ver van de aanvaller doet iemand nog mee, per moeilijkheid.
const DEFENCE_REACH: Array[float] = [12.0, 14.0, 16.0]
const HOME_AREA: Rect2i = Rect2i(0, 86, 40, 34)
const AMBUSHES: Array[String] = [
	"north_1", "north_2", "north_3", "main_1", "main_2", "main_3", "south_1", "south_2", "south_3",
]
## Hoe vaak de houwitsers schieten, per moeilijkheid.
const SALVO_SECONDS: Array[float] = [100.0, 68.0, 54.0]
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
		+ "bomen door. Stuur een Greyhound vooruit: die ziet een hinderlaag op tijd. De "
		+ "houtzagerij halverwege is de sleutel. In het noorden wijst een UITKIJKTOREN hun "
		+ "doelen aan, en over het pad in het zuiden komt een KONVOOI met granaten. Pak ze, en "
		+ "ze schieten minder. Verover hun basis, maar laat de kanonnen heel.'"
	)


func get_briefing_name() -> String:
	return "forest"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"Het is stil in het bos. Vier houwitsers, zonder een kras. Riley klopt op een loop. 'Die "
			+ "schieten vanaf nu de andere kant op.' Tussen de hulzen ligt een vrachtbrief: alle "
			+ "granaten kwamen per spoor, van station Saint-Vaast. Walker vouwt het papier dubbel. "
			+ "'Dan weten we waar we heen moeten.'"
		)
	return "Granaten vallen tussen de bomen, tot er niemand meer is die terugschiet."


func get_later_products() -> Array[String]:
	return ["command_post", "anti_air_gun", "radar_post", "p47", "m12_gmc"]


func get_start_credits() -> int:
	return CREDITS


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [Building.new(YARD, layout.get_yard("player"))]
	_add_buildings(buildings, "howitzers", HOWITZER)
	_add_buildings(buildings, "aid_posts", AID_POST)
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
		_thin_out(units, 5)
	elif difficulty == Difficulty.Level.HARD:
		_add_units(units, "enemy", "hard", GERMAN)
	_post_snipers(units, SNIPER_POSTS)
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


## Elke hinderlaag is groter dan de kaart zegt. Op Gemiddeld en Moeilijk zit er ook
## minstens één Panzerschreck bij.
func _add_ambush_support(units: Array[Unit]) -> void:
	var is_hard: bool = difficulty == Difficulty.Level.HARD
	for group: String in AMBUSHES:
		var extra: Array[Vector2i] = layout.get_cells("enemy", "ambush_extra_" + group)
		var rockets: Array[Vector2i] = layout.get_cells("enemy", "ambush_rockets_" + group)
		for cell: Vector2i in extra.slice(0, 4 if is_hard else 2):
			units.append(Unit.new(GERMAN, cell, Vector2.LEFT, ENEMY))
		for cell: Vector2i in rockets.slice(0, int(difficulty)):
			units.append(Unit.new(ROCKET, cell, Vector2.LEFT, ENEMY))


func start(simulation: Simulation) -> void:
	simulation.zones.append(ZoneHold.create(PLAYER, TOWER_AREA, TOWER_AREA, 1.0))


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
		Objective.new("Verover de basis bij de %d houwitsers" % HOWITZERS, _is_base_taken),
		Objective.new("Extra: verover de uitkijktoren", _is_zone_held.bind(0)),
		Objective.new("Extra: onderschep het konvooi", _is_convoy_stopped),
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
			"Mooi, de houtzagerij is van ons. Nu die basis. Alles moet eruit, behalve de kanonnen. "
			+ "Als je aanvalt, komt iedereen daar in beweging, dus neem genoeg tanks mee.",
			_is_clear.bind(SAWMILL), 1.0
		),
		say(
			SERGEANT, "Lap een paar man op? Bouw een First Aid Post, dan krijg je er hospikken bij.",
			_has_wounded, 20.0
		),
		say(SERGEANT, "Ze hebben ons door! Alles wat ze hebben, komt deze kant op.", _is_alarmed, 0.5),
		say(
			SERGEANT,
			"De uitkijktoren is van ons! Mooi uitzicht. Nu zien zij niet meer waar we staan, dus ze "
			+ "schieten nog maar half zo vaak.",
			_is_zone_held.bind(0), 0.5
		),
		say(
			CAPTAIN,
			"Vrachtwagens met granaten, op weg naar de houwitsers. Ze rusten op de open plek in het "
			+ "zuiden. Over vijf minuten rijden ze door. Pak ze daar.",
			_is_time.bind(CONVOY_TIME), 0.0, _send_convoy
		),
		say(
			SERGEANT, "Het konvooi rijdt weer, over het zuidelijke pad naar de kanonnen!",
			_is_convoy_leaving, 0.0, _move_convoy
		),
		say(
			CAPTAIN, "Dat waren hun granaten. Zonder dat konvooi moeten ze zuinig aan doen.",
			_is_convoy_stopped, 1.0
		),
	]
	for i: int in range(SALVOS):
		var at: float = FIRST_SALVO + i * SALVO_SECONDS[difficulty]
		events.append(MissionEvent.new(_is_time.bind(at), 0.0, null, _fire_salvo.bind(i)))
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
	var soldiers: int = _count_defenders(simulation)
	var buildings: int = _count_buildings(simulation)
	return MissionStatus.new("DUITSE BASIS", "%d gebouwen, %d units" % [buildings, soldiers])


func get_outcome(simulation: Simulation) -> Outcome:
	return Outcome.WON if _is_base_taken(simulation) else Outcome.OPEN


func command_enemy(simulation: Simulation) -> void:
	_drop_passengers(simulation, HOME_AREA)
	for unit: Unit in simulation.get_team_units(ENEMY):
		if unit.combat.is_hidden or not _is_waiting(unit):
			continue
		if HOME_AREA.has_point(unit.get_cell()):
			_attack_nearest(simulation, unit)
	_defend_base(simulation)


## Wie de basis binnenkomt of beschiet, krijgt alle tanks en infanterie uit de
## omgeving op zich af.
func _defend_base(simulation: Simulation) -> void:
	var intruders: Array[Unit] = _find_intruders(simulation)
	if intruders.is_empty():
		return
	for unit: Unit in simulation.get_team_units(ENEMY):
		if unit.combat.is_hidden or unit.type.weapon == null or not _is_waiting(unit):
			continue
		if not DEFENCE_AREA.has_point(unit.get_cell()):
			continue
		var nearest: Unit = intruders[0]
		for intruder: Unit in intruders:
			if unit.position.distance_to(intruder.position) < unit.position.distance_to(nearest.position):
				nearest = intruder
		if unit.position.distance_to(nearest.position) <= DEFENCE_REACH[difficulty]:
			var group: Array[Unit] = [unit]
			simulation.execute(AttackMoveCommand.new(group, nearest.get_cell()))


func get_raids() -> Array[EnemyWave]:
	if _raids.is_empty():
		for i: int in range(RAIDS):
			_raids.append(_create_raid(i))
	return _raids


func get_home() -> Vector2i:
	return layout.get_yard("player") + Vector2i(4, 1)


func _create_raid(index: int) -> EnemyWave:
	var soldiers: int = 4 + index
	if difficulty == Difficulty.Level.EASY:
		soldiers = 3 + index * 3 / 4
	elif difficulty == Difficulty.Level.HARD:
		soldiers += 2
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_squad(soldiers) + _scouts(mini(2, (index + 1) / 2))
			+ _repeat(GERMAN_HALFTRACK, 0 if difficulty == Difficulty.Level.EASY else index / 3 % 2)
			+ _repeat(PANZER, maxi(0, index - 2) / 2)
		)
	)
	return EnemyWave.new(FIRST_RAID + index * RAID_INTERVAL, ["west"] as Array[String], types)


## De toren in handen van de speler schrapt om en om een salvo, het konvooi elk derde.
func _is_salvo_skipped(simulation: Simulation, index: int) -> bool:
	return (
		(_is_zone_held(simulation, 0) and index % 2 == 1)
		or (_is_convoy_stopped(simulation) and index % 3 == 2)
	)


## Elke houwitser die er nog staat, schiet mee.
func _fire_salvo(simulation: Simulation, index: int) -> void:
	if _is_salvo_skipped(simulation, index):
		return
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


func _send_convoy(simulation: Simulation) -> void:
	var guards: Array[UnitType] = []
	guards.assign(_squad(4 + 2 * int(difficulty)) + _scouts(1 + int(difficulty) / 2))
	simulation.spawn_group(ENEMY, guards, layout.get_entry("south"), CLEARING_CENTER)
	for cell: Vector2i in simulation.find_free_cells(layout.get_entry("south"), CONVOY_TRUCKS):
		simulation.add_unit(Unit.new(TRUCK, cell, Vector2.UP, ENEMY))
	simulation.execute(MoveCommand.new(_find_trucks(simulation), CLEARING_CENTER))


## De bewakers van de open plek rijden en lopen mee.
func _move_convoy(simulation: Simulation) -> void:
	simulation.execute(MoveCommand.new(_find_trucks(simulation), GUN_CENTER))
	var guards: Array[Unit] = simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool:
			return CLEARING.has_point(unit.get_cell()) and unit.type != TRUCK
	)
	if not guards.is_empty():
		simulation.execute(AttackMoveCommand.new(guards, GUN_CENTER))


func _refill(simulation: Simulation, index: int) -> void:
	if _count_buildings(simulation) == 0:
		return
	var types: Array[UnitType] = []
	types.assign(
		_with_engineer(
			_squad(3 + 2 * int(difficulty)) + _repeat(PANZER, index % 2)
			+ _repeat(GERMAN_MEDIC, mini(1, int(difficulty)))
		)
	)
	simulation.spawn_group(ENEMY, types, layout.get_entry("east"), GUN_CENTER)


static func _find_trucks(simulation: Simulation) -> Array[Unit]:
	return simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return unit.type == TRUCK
	)


## Ook bij de houwitsers zijn de vrachtwagens nog kapot te schieten.
static func _is_convoy_stopped(simulation: Simulation) -> bool:
	return _is_time(simulation, CONVOY_TIME + 1.0) and _find_trucks(simulation).is_empty()


static func _is_convoy_leaving(simulation: Simulation) -> bool:
	return _is_time(simulation, CONVOY_LEAVES) and not _find_trucks(simulation).is_empty()


static func _has_base(simulation: Simulation) -> bool:
	var state: TeamState = simulation.teams[PLAYER]
	return state.owns(BARRACKS) and state.owns(FACTORY)


## Alles in de basis is weg, op de houwitsers na, en er staat iemand van de speler.
static func _is_base_taken(simulation: Simulation) -> bool:
	return (
		_count_buildings(simulation) == 0 and _count_defenders(simulation) == 0
		and count_in(simulation, PLAYER, GUN_AREA) > 0
	)


## Gebouwen in de basis die nog moeten vallen.
static func _count_buildings(simulation: Simulation) -> int:
	var count: int = 0
	for building: Building in simulation.teams[ENEMY].buildings:
		count += int(not building.is_protected() and GUN_AREA.has_point(building.cell))
	return count


static func _count_defenders(simulation: Simulation) -> int:
	var count: int = 0
	for unit: Unit in simulation.get_team_units(ENEMY):
		count += int(GUN_AREA.has_point(unit.get_cell()))
	return count


## Units van de speler die in de basis staan of er iets beschieten.
static func _find_intruders(simulation: Simulation) -> Array[Unit]:
	return simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool:
			if GUN_AREA.has_point(unit.get_cell()):
				return true
			var target: Entity = unit.combat.target
			if target == null or target.team != ENEMY or unit.type.weapon == null:
				return false
			return (
				GUN_AREA.has_point(Vector2i(target.position))
				and target.distance_from(unit.position) <= unit.type.weapon.attack_range + 1.0
			)
	)


static func _is_alarmed(simulation: Simulation) -> bool:
	return not _find_intruders(simulation).is_empty()


static func _has_wounded(simulation: Simulation) -> bool:
	return simulation.get_team_units(PLAYER).filter(HealSystem.is_wounded).size() >= 3


## Er ligt iemand in een hinderlaagvak die niet meer verborgen is.
static func _has_met_ambush(simulation: Simulation) -> bool:
	return simulation.combat.ambush.revealed_count > 0


## Geen dorp, alleen een paar schuren in het bos.
func count_held_houses() -> int:
	return 0
