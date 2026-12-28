class_name BridgeheadScenario
extends MissionScenario
## Campagne, missie 2: een eerste basis achter het strand en een vijandelijke
## basis over de beek. Leert bouwen, met een beperkt bouwmenu. Twee extra doelen
## helpen de speler: de post bij de zuidelijke brug en de brandstofopslag. Na de post brengt
## een halftrack acht man die de huizen bij die brug bezetten; dat sluit de brug af.

const ENEMY_PROFILE: AiProfile = preload("res://data/ai/bridgehead.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const POWER: BuildingType = preload("res://data/buildings/power_plant.tres")
const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const DEPOT: BuildingType = preload("res://data/buildings/supply_depot.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const MG_POST: BuildingType = preload("res://data/buildings/mg_post.tres")
const FUEL_DUMP: BuildingType = preload("res://data/buildings/german_fuel_dump.tres")
const SOLDIER_COUNT: int = 12
## Te maken zijn ze hier nog niet, maar tegen het geschut van de vijand gaan er twee mee.
const MORTAR_CELLS: Array[Vector2i] = [Vector2i(41, 62), Vector2i(41, 63)]
const HOME: Rect2i = Rect2i(22, 46, 32, 34)
## De overkant van de beek, waar de vijandelijke basis ligt.
const FAR_SIDE: Rect2i = Rect2i(118, 0, 32, 32)
## De post aan de overkant van de zuidelijke brug.
const SOUTH_POST: Rect2i = Rect2i(76, 49, 12, 13)
const FUEL_AREA: Rect2i = Rect2i(104, 69, 22, 16)
## Aan deze kant van de noordelijke en de zuidelijke brug; aanvallen gaan er om de beurt langs.
const NORTH_ROUTE: Vector2i = Vector2i(70, 31)
const SOUTH_ROUTE: Vector2i = Vector2i(67, 57)
## De huizen aan weerskanten van de weg voorbij de zuidelijke brug.
const SOUTH_HOUSES: Rect2i = Rect2i(82, 49, 20, 17)
## Hier komt de versterking het strand af, en hier stapt ze uit.
const RELIEF_ENTRY: Vector2i = Vector2i(16, 31)
const RELIEF_GOAL: Vector2i = Vector2i(82, 55)
## Wie nog op weg is naar een huis bij de brug, zolang de speler hem niet elders uitlaadt.
const RELIEF_TAG: String = "south_relief"
const RELIEF_RIFLES: int = 5
const RELIEF_BAZOOKAS: int = 3
## Alleen in deze missie: op Makkelijk groeien de aanvallen tot acht man.
const EASY_ATTACK_SIZE: int = 8
const EASY_ARMY: int = 11
const EASY_ARMY_PER_MINUTE: float = 0.8
const EASY_FIRST_ATTACK_SECONDS: float = 450.0
## Evenveel soldaten als de vijand op Moeilijk eerder mortieren had.
const HARD_EXTRA_INFANTRY: int = 4

## Of de zuidelijke brug eerder in dit spel is afgesloten.
var _was_guarded: bool = false


func get_key() -> String:
	return "bridgehead"


func get_map_path() -> String:
	return "res://data/maps/bridgehead.json"


func get_title() -> String:
	return "HET BRUGGENHOOFD"


func get_date_line() -> String:
	return "8 juni 1944, bij Saint-Clair"


## Heldere dag met overdrijvende wolken.
func get_mood() -> Mood:
	return Mood.create(Color(1.0, 0.99, 0.95), 0.0, Color.WHITE, 0.26)


func get_briefing() -> String:
	return (
		"Kapitein Walker: 'Het strand is van ons, maar zonder voorraden zijn we over drie dagen "
		+ "weer weg. Zet ten zuiden van Saint-Clair een basis op en breng geld binnen. Aan de "
		+ "overkant van de beek bouwen de Duitsers ook. Zij wachten op tanks. Zorg dat die "
		+ "basis er niet meer staat als ze komen. Ze vallen aan over twee bruggen: neem de POST BIJ "
		+ "DE ZUIDELIJKE BRUG, dan stuur ik mannen voor de huizen daar. Zolang er iemand van ons in zit, "
		+ "kunnen de Duitsers er niet over. En hun pantserwagens rijden op de "
		+ "BRANDSTOFOPSLAG in het zuidoosten.'"
	)


func get_briefing_name() -> String:
	return "bridgehead"


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"Het bruggenhoofd houdt stand. In de puinhopen vindt Riley een kaart met één naam "
			+ "omcirkeld: Sainte-Marguerite. 'Dat dorp ligt op elk kruispunt dat we nodig hebben,' "
			+ "zegt Walker. 'En dat weten zij ook.'"
		)
	return "De Duitsers dringen Fox Company terug naar het strand. De beek kleurt grijs van de rook."


## Het Ammunition Depot, en daarmee de mortier, komt pas in missie 3.
func get_available_products() -> Array[String]:
	return [
		"power_plant", "supply_depot", "barracks", "war_factory", "mg_post",
		"rifle_infantry", "bazooka_infantry", "m8_greyhound", "m3_halftrack", "supply_truck",
	]


func get_enemy_profile() -> AiProfile:
	return ENEMY_PROFILE


func create_enemy_profile() -> AiProfile:
	var profile: AiProfile = super()
	if difficulty == Difficulty.Level.EASY:
		profile.max_attack_size = EASY_ATTACK_SIZE
		profile.max_army = EASY_ARMY
		profile.first_attack_seconds = EASY_FIRST_ATTACK_SECONDS
		profile.army_per_minute = EASY_ARMY_PER_MINUTE
	elif difficulty == Difficulty.Level.HARD:
		# Zonder mortieren is het leger anders te klein voor een tweede aanval.
		profile.base_infantry += HARD_EXTRA_INFANTRY
	return profile


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = super()
	_add_buildings(buildings, "fuel_dumps", FUEL_DUMP)
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = super()
	_add_units(units, "enemy", "fuel_soldiers", GERMAN)
	_add_units(units, "enemy", "patrol", GERMAN)
	_add_units(units, "player", "greyhounds", GREYHOUND)
	for cell: Vector2i in MORTAR_CELLS:
		units.append(Unit.new(MORTAR, cell, Vector2.RIGHT))
	return units


func start(simulation: Simulation) -> void:
	simulation.zones.append(ZoneHold.create(PLAYER, SOUTH_POST, SOUTH_POST, 1.0))


## Aanvallen gaan om de beurt over beide bruggen, zolang de zuidelijke niet bewaakt wordt.
## Zonder brandstof komen er geen pantserwagens meer.
func direct_army(simulation: Simulation, army: ArmyCommander) -> void:
	army.routes = [NORTH_ROUTE]
	if not _is_south_guarded(simulation):
		army.routes.append(SOUTH_ROUTE)
	army.banned.clear()
	if _is_fuel_gone(simulation):
		army.banned.append(SCOUT)


## Zet de versterking in de huizen zodra ze is uitgestapt.
func command_enemy(simulation: Simulation) -> void:
	_was_guarded = _was_guarded or _is_south_guarded(simulation)
	var men: Array[Unit] = []
	for unit: Unit in simulation.get_team_units(PLAYER):
		if unit.passengers.any(_is_relief):
			if unit.is_unloading:
				return # Eerst iedereen eruit, dan samen verdelen.
		elif _is_relief(unit):
			men.append(unit)
	for unit: Unit in men:
		unit.tag = ""
	men = men.filter(
		func(unit: Unit) -> bool: return SOUTH_HOUSES.grow(8).has_point(unit.get_cell())
	)
	if not men.is_empty():
		_man_houses(simulation, men)


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Bouw een Field Generator en een Supply Depot", _has_income),
		Objective.new("Bouw Barracks en breng je leger op %d units" % SOLDIER_COUNT, _has_army),
		Objective.new("Vernietig de vijandelijke basis over de beek", _is_enemy_defeated),
		Objective.new("Extra: verover de post bij de zuidelijke brug", _is_zone_held.bind(0)),
		Objective.new("Extra: vernietig de brandstofopslag", _is_fuel_gone),
	]


func create_events() -> Array[MissionEvent]:
	return [
		say(
			CAPTAIN, "Dit is een goede plek. Begin met stroom, daarna een depot bij de voorraad.",
			always, 1.5
		),
		say(
			SERGEANT, "De eerste vrachtwagen rijdt. Eindelijk weer koffie. En geld, natuurlijk.",
			_has_income, 2.0
		),
		say(
			CAPTAIN,
			"Onze verkenners zien beweging bij de bruggen. Zet een mitrailleurpost aan de weg "
			+ "voordat ze komen.",
			always, 210.0
		),
		say(SERGEANT, "Duitsers bij de basis! Iedereen naar de wal!", _is_home_attacked),
		say(
			CAPTAIN,
			"In Saint-Clair en aan de beek liggen nog voorraden. Wie die in handen heeft, heeft de "
			+ "langste adem.",
			_has_army, 25.0
		),
		say(
			SERGEANT, "Daar ligt hun basis. Mortieren eerst op het geschut, dan de rest erin.",
			_is_at_enemy_base, 1.0
		),
		say(
			CAPTAIN,
			"Ik stuur je nog vier mortieren, luitenant. Ze komen naar je basis. Wees er zuinig op.",
			_is_at_enemy_base, 9.0, _send_mortars
		),
		say(
			CAPTAIN,
			"De zuidelijke brug is van ons. Ik stuur een halftrack met acht man om de huizen daar te "
			+ "bezetten.",
			_is_zone_held.bind(0), 0.5
		),
		say(
			SERGEANT, "Daar ligt hun brandstof, luitenant. Eén goede treffer is genoeg, denk ik.",
			_is_near_fuel, 0.5
		),
		say(
			SERGEANT, "Dat zagen ze tot in Caen! Hun pantserwagens staan voortaan droog.",
			_is_fuel_gone, 0.0, _stop_scouts
		),
		MissionEvent.new(_is_zone_held.bind(0), 1.0, null, _send_relief),
		say(
			SERGEANT,
			"Onze mannen zitten in de huizen bij de zuidelijke brug. Zolang daar iemand van ons zit, "
			+ "komen de Duitsers alleen over de noordelijke. Haal ze er dus niet allemaal uit.",
			_is_south_guarded, 0.5
		),
		say(
			CAPTAIN,
			"De huizen bij de zuidelijke brug zijn leeg, dus daar kunnen ze er weer over. Zet er "
			+ "opnieuw soldaten in.",
			_is_south_abandoned, 3.0
		),
		say(
			SERGEANT,
			"Zelf een huis bezetten? Kies soldaten en klik er met de rechtermuisknop op. Met U komen "
			+ "ze weer naar buiten.",
			_is_south_guarded, 14.0
		),
	]


func create_tutorial() -> Array[TutorialStep]:
	return [
		TutorialStep.after_building(
			"Klik rechts in het menu op Field Generator. Staat er PLAATSEN, klik dan nog een keer en "
			+ "kies een plek dicht bij je Construction Yard.", POWER
		),
		TutorialStep.after_building(
			"Bouw nu een Supply Depot, zo dicht mogelijk bij de kisten. De vrachtwagen haalt "
			+ "daarna vanzelf geld op.", DEPOT
		),
		TutorialStep.after_building("Bouw Barracks. Daarmee train je infanterie.", BARRACKS),
		TutorialStep.new(
			"Train drie soldaten: klik een paar keer op Rifle Infantry. Rechtsklikken annuleert.",
			_has_trained
		),
		TutorialStep.after_command(
			"Klik op je Barracks en daarna met de rechtermuisknop op de kaart. Nieuwe soldaten "
			+ "lopen dan vanzelf naar die vlag.", RallyCommand
		),
		TutorialStep.after_building(
			"Zet een Machine Gun Post bij de weg. Hij mag een flink eind van je basis staan.", MG_POST
		),
		TutorialStep.after_building(
			"Bouw een War Factory voor Greyhounds, halftracks en extra vrachtwagens. Is een gebouw "
			+ "beschadigd, klik er dan op en kies Repareren.", FACTORY
		),
		TutorialStep.after_command(
			"Maak een halftrack in de War Factory. Kies soldaten en klik met de rechtermuisknop op de "
			+ "halftrack: er passen er acht in. Met U stappen ze uit.", BoardCommand
		),
	]


## Bij het begin staan er al acht.
static func _has_trained(guide: TutorialGuide) -> bool:
	return guide.simulation.get_team_units(PLAYER).filter(_is_soldier).size() >= 11


static func _is_soldier(unit: Unit) -> bool:
	return not unit.type.is_vehicle()


static func _has_income(simulation: Simulation) -> bool:
	var state: TeamState = simulation.teams[PLAYER]
	return state.owns(POWER) and state.owns(DEPOT)


static func _has_army(simulation: Simulation) -> bool:
	var armed: int = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return unit.type.weapon != null
	).size()
	return simulation.teams[PLAYER].owns(BARRACKS) and armed >= SOLDIER_COUNT


static func _is_enemy_defeated(simulation: Simulation) -> bool:
	return not simulation.teams[ENEMY].has_base()


## De brug is dicht zolang er iemand van de speler in een huis ernaast zit. Zijn alle huizen
## kapot, dan is een soldaat bij de post genoeg.
static func _is_south_guarded(simulation: Simulation) -> bool:
	if not _is_zone_held(simulation, 0):
		return false
	var houses: Array[Obstacle] = _get_south_houses(simulation)
	if houses.is_empty():
		return simulation.get_team_units(PLAYER).any(
			func(unit: Unit) -> bool: return _is_soldier(unit) and SOUTH_POST.has_point(unit.get_cell())
		)
	return houses.any(func(house: Obstacle) -> bool: return house.team == PLAYER)


func _is_south_abandoned(simulation: Simulation) -> bool:
	return _was_guarded and not _is_south_guarded(simulation)


## Huizen bij de zuidelijke brug die nog overeind staan, de dichtstbijzijnde eerst.
static func _get_south_houses(simulation: Simulation) -> Array[Obstacle]:
	var houses: Array[Obstacle] = simulation.map.obstacles.filter(
		func(house: Obstacle) -> bool:
			return (
				house.type.garrison_size > 0 and not house.combat.is_dead()
				and SOUTH_HOUSES.has_point(house.cell)
			)
	)
	houses.sort_custom(
		func(a: Obstacle, b: Obstacle) -> bool:
			return a.distance_from(RELIEF_GOAL) < b.distance_from(RELIEF_GOAL)
	)
	return houses


## Een halftrack van de speler, met geweren en bazooka's aan boord, rijdt van het strand naar
## de brug en laat daar iedereen uitstappen.
## Nieuwe mortieren voor de aanval op de basis, want maken kan de speler ze hier niet.
func _send_mortars(simulation: Simulation) -> void:
	var types: Array[UnitType] = [MORTAR, MORTAR, MORTAR, MORTAR]
	simulation.spawn_group(PLAYER, types, RELIEF_ENTRY, MORTAR_CELLS[0])


static func _send_relief(simulation: Simulation) -> void:
	var cells: Array[Vector2i] = simulation.find_free_cells(RELIEF_ENTRY, 1)
	if cells.is_empty():
		return
	var halftrack: Unit = Unit.new(HALFTRACK, cells[0], Vector2.RIGHT, PLAYER)
	if not simulation.add_unit(halftrack):
		return
	for type: UnitType in _repeat(RIFLEMAN, RELIEF_RIFLES) + _repeat(BAZOOKA, RELIEF_BAZOOKAS):
		var place: Array[Vector2i] = simulation.find_free_cells(RELIEF_ENTRY, 1)
		if place.is_empty():
			break
		var soldier: Unit = Unit.new(type, place[0], Vector2.RIGHT, PLAYER)
		if simulation.add_unit(soldier):
			simulation.transport.take_aboard(soldier, halftrack)
			soldier.tag = RELIEF_TAG
	simulation.execute(MoveCommand.new([halftrack], RELIEF_GOAL))
	var unload: UnloadCommand = UnloadCommand.new([halftrack])
	unload.is_queued = true
	simulation.execute(unload)


static func _is_relief(unit: Unit) -> bool:
	return unit.tag == RELIEF_TAG


## Verdeelt soldaten over de twee dichtstbijzijnde lege huizen, elk met geweren en bazooka's.
## Is er geen huis meer, dan gaan ze bij de post staan.
static func _man_houses(simulation: Simulation, men: Array[Unit]) -> void:
	var houses: Array[Obstacle] = _get_south_houses(simulation).filter(
		func(house: Obstacle) -> bool:
			return GarrisonSystem.is_open_to(house, PLAYER) and house.occupants.is_empty()
	).slice(0, 2)
	if houses.is_empty():
		simulation.execute(AttackMoveCommand.new(men, SOUTH_POST.get_center()))
		return
	for i: int in range(houses.size()):
		var squad: Array[Unit] = []
		for j: int in range(i, men.size(), houses.size()):
			squad.append(men[j])
		if not squad.is_empty():
			simulation.execute(EnterCommand.new(squad, houses[i]))


static func _is_near_fuel(simulation: Simulation) -> bool:
	return not _is_fuel_gone(simulation) and count_in(simulation, PLAYER, FUEL_AREA) > 0


static func _is_fuel_gone(simulation: Simulation) -> bool:
	return not simulation.teams[ENEMY].owns(FUEL_DUMP)


## Ook wat al in de fabriek staat, komt er niet meer uit.
static func _stop_scouts(simulation: Simulation) -> void:
	simulation.execute(ProductionCommand.new(ENEMY, SCOUT, true))


static func _is_home_attacked(simulation: Simulation) -> bool:
	return count_in(simulation, ENEMY, HOME) > 0


static func _is_at_enemy_base(simulation: Simulation) -> bool:
	return count_in(simulation, PLAYER, FAR_SIDE) >= 3
