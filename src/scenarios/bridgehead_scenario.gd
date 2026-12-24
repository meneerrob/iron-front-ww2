class_name BridgeheadScenario
extends MissionScenario
## Campagne, missie 2: een eerste basis achter het strand en een vijandelijke
## basis over de beek. Leert bouwen, met een beperkt bouwmenu.

const ENEMY_PROFILE: AiProfile = preload("res://data/ai/bridgehead.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const POWER: BuildingType = preload("res://data/buildings/power_plant.tres")
const DEPOT: BuildingType = preload("res://data/buildings/supply_depot.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const MG_POST: BuildingType = preload("res://data/buildings/mg_post.tres")
const SOLDIER_COUNT: int = 12
const HOME: Rect2i = Rect2i(22, 46, 32, 28)
## De overkant van de beek, waar de vijandelijke basis ligt.
const FAR_SIDE: Rect2i = Rect2i(84, 0, 28, 36)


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
		+ "basis er niet meer staat als ze komen.'"
	)


func get_briefing_map() -> Texture2D:
	return preload("res://assets/sprites/briefing_bridgehead.png")


func get_epilogue(has_won: bool) -> String:
	if has_won:
		return (
			"Het bruggenhoofd houdt stand. In de puinhopen vindt Riley een kaart met één naam "
			+ "omcirkeld: Sainte-Marguerite. 'Dat dorp ligt op elk kruispunt dat we nodig hebben,' "
			+ "zegt Walker. 'En dat weten zij ook.'"
		)
	return "De Duitsers dringen Fox Company terug naar het strand. De beek kleurt grijs van de rook."


func get_available_products() -> Array[String]:
	return [
		"power_plant", "supply_depot", "barracks", "war_factory", "ammunition_depot", "mg_post",
		"rifle_infantry", "bazooka_infantry", "mortar_infantry", "m8_greyhound", "supply_truck",
	]


func get_enemy_profile() -> AiProfile:
	return ENEMY_PROFILE


func create_units() -> Array[Unit]:
	var units: Array[Unit] = super()
	_add_units(units, "player", "greyhounds", GREYHOUND)
	return units


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Bouw een Power Plant en een Supply Depot", _has_income),
		Objective.new("Bouw Barracks en breng je leger op %d units" % SOLDIER_COUNT, _has_army),
		Objective.new("Vernietig de vijandelijke basis over de beek", _is_enemy_defeated),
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
	]


func create_tutorial() -> Array[TutorialStep]:
	return [
		TutorialStep.after_building(
			"Klik rechts in het menu op Power Plant. Staat er PLAATSEN, klik dan nog een keer en "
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
			"Bouw een War Factory voor Greyhounds en extra vrachtwagens. Is een gebouw beschadigd, "
			+ "klik er dan op en kies Repareren.", FACTORY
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


static func _is_home_attacked(simulation: Simulation) -> bool:
	return count_in(simulation, ENEMY, HOME) > 0


static func _is_at_enemy_base(simulation: Simulation) -> bool:
	return count_in(simulation, PLAYER, FAR_SIDE) >= 3
