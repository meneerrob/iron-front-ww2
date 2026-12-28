class_name MissionScenario
extends CountryScenario
## Basis voor de missies van de campagne.

const CAPTAIN: RadioMessage.Speaker = RadioMessage.Speaker.CAPTAIN
const SERGEANT: RadioMessage.Speaker = RadioMessage.Speaker.SERGEANT
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const SOLDIERS_PER_ROCKET: int = 5
const PIONEER: UnitType = preload("res://data/units/german_engineer.tres")
const GERMAN_SNIPER: UnitType = preload("res://data/units/german_sniper.tres")
## Zoveel scherpschutters heeft de vijand vanaf missie 5, per moeilijkheid.
const SNIPERS: Array[int] = [2, 4, 6]


func get_later_products() -> Array[String]:
	return [
		"medic", "sniper", "first_aid_post", "command_post", "anti_air_gun", "radar_post",
		"p47", "m12_gmc", "engineering_centre", "engineer",
	]


## Houwitsers komen pas ter beschikking nadat ze in missie 5 veroverd zijn.
func has_artillery_support() -> bool:
	return false


## Waarschuwing zodra luchtafweer voor het eerst een vliegtuig neerhaalt.
static func warn_for_flak() -> MissionEvent:
	return say(
		SERGEANT,
		"Ze hebben hem neergehaald! Schakel eerst die luchtafweer uit, voor je er weer een stuurt.",
		func(simulation: Simulation) -> bool:
			return simulation.air.strikes.any(
				func(strike: AirStrike) -> bool: return strike.is_downed()
			),
		0.0
	)


static func say(
	speaker: RadioMessage.Speaker,
	text: String,
	condition: Callable,
	delay: float = 0.0,
	action: Callable = Callable()
) -> MissionEvent:
	return MissionEvent.new(condition, delay, RadioMessage.new(speaker, text), action)


static func always(_simulation: Simulation) -> bool:
	return true


## Units en gebouwen van een partij die in dit gebied staan.
static func count_in(simulation: Simulation, team: Entity.Team, area: Rect2i) -> int:
	var count: int = 0
	for unit: Unit in simulation.units:
		if unit.team == team and area.has_point(unit.get_cell()):
			count += 1
	for building: Building in simulation.teams[team].buildings:
		if area.has_point(building.cell):
			count += 1
	return count


static func count_all(simulation: Simulation, team: Entity.Team) -> int:
	return simulation.get_team_units(team).size() + simulation.teams[team].buildings.size()


func _add_buildings(buildings: Array[Building], group: String, type: BuildingType) -> void:
	for cell: Vector2i in layout.get_cells("enemy", group):
		buildings.append(Building.new(type, cell, ENEMY))


## Duitse infanterie. Op Gemiddeld en Moeilijk heeft één op de vijf een Panzerschreck.
func _squad(count: int) -> Array:
	var rockets: int = 0 if difficulty == Difficulty.Level.EASY else count / SOLDIERS_PER_ROCKET
	return _repeat(GERMAN, count - rockets) + _repeat(ROCKET, rockets)


## Verkenning: vanaf de tweede is het op Gemiddeld en Moeilijk een lichte tank.
func _scouts(count: int) -> Array:
	var tanks: int = 0 if difficulty == Difficulty.Level.EASY else maxi(0, count - 1)
	return _repeat(SCOUT, count - tanks) + _repeat(LUCHS, tanks)


## Rijdt er een Panzer mee, dan is op Gemiddeld en Moeilijk één soldaat een pionier. Er komt
## dus niemand bij.
func _with_engineer(types: Array) -> Array:
	var place: int = types.rfind(GERMAN)
	if difficulty != Difficulty.Level.EASY and types.has(PANZER) and place >= 0:
		types[place] = PIONEER
	return types


## Zet scherpschutters neer op de plek van gewone soldaten, steeds bij de volgende post uit de
## lijst. Er komt dus niemand bij; de voorste posten gelden ook op Makkelijk.
func _post_snipers(units: Array[Unit], posts: Array[Vector2i]) -> void:
	for post: Vector2i in posts.slice(0, SNIPERS[difficulty]):
		var best: int = -1
		for i: int in range(units.size()):
			if units[i].type != GERMAN:
				continue
			if best < 0 or units[i].position.distance_to(post) < units[best].position.distance_to(post):
				best = i
		if best >= 0:
			units[best] = Unit.new(GERMAN_SNIPER, units[best].position, Vector2.LEFT, ENEMY)


## Vijandelijke halftracks in dit gebied laten hun soldaten uitstappen zodra ze
## een doel zien of stilstaan.
func _drop_passengers(simulation: Simulation, area: Rect2i) -> void:
	for unit: Unit in simulation.get_team_units(ENEMY):
		if unit.passengers.is_empty() or unit.is_unloading or not area.has_point(unit.get_cell()):
			continue
		if unit.combat.target != null or unit.movement.is_idle():
			simulation.execute(UnloadCommand.new([unit]))


static func _repeat(type: UnitType, count: int) -> Array:
	var types: Array = []
	types.resize(count)
	types.fill(type)
	return types


static func _is_clear(simulation: Simulation, area: Rect2i) -> bool:
	return count_in(simulation, ENEMY, area) == 0


static func _is_zone_held(simulation: Simulation, index: int) -> bool:
	return index < simulation.zones.size() and simulation.zones[index].is_held()


static func _is_everyone_gone(simulation: Simulation) -> bool:
	return count_all(simulation, ENEMY) == 0


## Op makkelijk blijft een deel van de soldaten thuis, normaal elke derde.
static func _thin_out(units: Array[Unit], leaves_out: int = 3) -> void:
	for i: int in range(units.size() - 1, -1, -leaves_out):
		units.remove_at(i)


static func _format(seconds: float) -> String:
	return EndScreen.format_time(maxf(0.0, seconds))


static func _is_time(simulation: Simulation, seconds: float) -> bool:
	return simulation.get_seconds() >= seconds


## Een unit zonder bevel en zonder doel, die ook niemand helpt.
static func _is_waiting(unit: Unit) -> bool:
	return (
		unit.combat.target == null and not unit.combat.is_assaulting() and unit.movement.is_idle()
		and unit.patient == null
	)


static func _attack_nearest(simulation: Simulation, unit: Unit) -> void:
	var target: Entity = _find_nearest(simulation, unit.position)
	if target != null:
		var group: Array[Unit] = [unit]
		simulation.execute(AttackMoveCommand.new(group, Vector2i(target.position.round())))


static func _find_nearest(simulation: Simulation, from: Vector2) -> Entity:
	var targets: Array[Entity] = []
	targets.append_array(simulation.get_team_units(PLAYER))
	targets.append_array(simulation.teams[PLAYER].buildings)
	var best: Entity = null
	for target: Entity in targets:
		if best == null or target.distance_from(from) < best.distance_from(from):
			best = target
	return best
