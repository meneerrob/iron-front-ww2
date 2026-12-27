class_name AiPlayer
extends RefCounted
## Computertegenstander. Geeft dezelfde bevelen als een speler en speelt met
## hetzelfde geld en dezelfde bouwtijden.

const THINK_TICKS: int = 20
## Verzamelplek van het leger, in cellen vanaf de basis richting de tegenstander.
const RALLY_DISTANCE: float = 7.0

var base: BasePlanner
var army: ArmyCommander
var artillery: ArtilleryPlanner
var ticks: int = 0

var _simulation: Simulation
var _team: Entity.Team
var _scenario: Scenario


## Met een scenario erbij kan de missie het leger bijsturen.
func _init(
	simulation: Simulation, team: Entity.Team, profile: AiProfile, scenario: Scenario = null
) -> void:
	_scenario = scenario
	_simulation = simulation
	_team = team
	simulation.teams[team].credits = profile.start_credits
	# Zijn geweren bestormen ook bezette huizen, zoals een speler dat zou bevelen.
	if not simulation.combat.storming_teams.has(team):
		simulation.combat.storming_teams.append(team)
	base = BasePlanner.new(simulation, team, profile)
	army = ArmyCommander.new(simulation, team, profile)
	artillery = ArtilleryPlanner.new(simulation, team, profile.artillery_worth)


## Na elke simulatietik aanroepen.
func tick() -> void:
	ticks += 1
	if ticks % THINK_TICKS != 0:
		return
	var home: Vector2 = _get_center(true)
	var direction: Vector2 = home.direction_to(_get_center(false))
	var rally: Vector2 = home + direction * RALLY_DISTANCE
	base.elapsed = ticks * Simulation.TICK_SECONDS
	base.think(rally)
	if _scenario != null:
		_scenario.direct_army(_simulation, army)
	army.think(ticks * Simulation.TICK_SECONDS, Vector2i(rally.round()), base.get_reserved_credits())
	artillery.think(army.attackers)


## Midden van de eigen basis, of van die van de tegenstander.
func _get_center(is_own: bool) -> Vector2:
	var sum: Vector2 = Vector2.ZERO
	var count: int = 0
	for team: Entity.Team in _simulation.teams:
		if (team == _team) != is_own:
			continue
		for building: Building in _simulation.teams[team].buildings:
			if building.type.is_base():
				sum += building.position
				count += 1
	return sum / count if count > 0 else Vector2(_simulation.map.size) * 0.5
