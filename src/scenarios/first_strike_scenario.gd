class_name FirstStrikeScenario
extends CountryScenario
## Eerste missie: bouw een basis op, verover de zuidelijke brug en vernietig de
## Duitse basis.

const ENEMY_PROFILE: AiProfile = preload("res://data/ai/first_strike.tres")
## Het geschut bij de zuidelijke brug staat vooraan in het kaartbestand.
const BRIDGE_GUN_COUNT: int = 2


func get_key() -> String:
	return "first_strike"


func get_title() -> String:
	return "OPERATION FIRST STRIKE"


## Najaar: laag licht en dunne nevel.
func get_mood() -> Mood:
	return Mood.create(Color(1.0, 0.94, 0.84), 0.12, Color(0.8, 0.78, 0.72), 0.2)


func get_season() -> Season.Kind:
	return Season.Kind.AUTUMN


func get_briefing_name() -> String:
	return "first_strike"


func get_briefing() -> String:
	return (
		"West-Europa, najaar 1944. De Duitsers hebben zich achter de rivier ingegraven en houden "
		+ "alle drie de bruggen bezet. Jij leidt de eerste aanval.\n\n"
		+ "Zet in het zuidwesten een basis op. Reken na vier à vijf minuten op een tegenaanval, "
		+ "later ook met tanks en mortieren. Er liggen voorraden bij het dorp, bij de molen en in het "
		+ "noordwesten. Ze vullen zich langzaam aan, dus houd ze in handen."
	)


func get_map_path() -> String:
	return "res://data/maps/first_strike.json"


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Bouw een Supply Depot en Barracks", _has_base),
		Objective.new("Schakel het geschut bij de zuidelijke brug uit", _is_bridge_taken),
		Objective.new("Vernietig de vijandelijke basis", _is_enemy_defeated),
	]


func get_enemy_profile() -> AiProfile:
	return ENEMY_PROFILE


func get_bridge_guns() -> Array[Vector2i]:
	return layout.get_cells("enemy", "guns").slice(0, BRIDGE_GUN_COUNT)


func _is_bridge_taken(simulation: Simulation) -> bool:
	var guns: Array[Vector2i] = get_bridge_guns()
	return not simulation.teams[Entity.Team.ENEMY].buildings.any(
		func(building: Building) -> bool: return guns.has(building.cell)
	)


static func _has_base(simulation: Simulation) -> bool:
	var state: TeamState = simulation.teams[Entity.Team.PLAYER]
	var has_depot: bool = state.buildings.any(
		func(building: Building) -> bool: return building.type.accepts_supplies
	)
	return has_depot and state.get_producer(ProductType.Category.INFANTRY) != null


static func _is_enemy_defeated(simulation: Simulation) -> bool:
	return not simulation.teams[Entity.Team.ENEMY].has_base()
