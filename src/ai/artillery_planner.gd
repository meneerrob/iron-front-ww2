class_name ArtilleryPlanner
extends RefCounted
## Kiest waar de houwitsers van de computer schieten: op een groep bij zijn basis,
## of op wat zijn aanval tegenkomt. Hij schiet niet op wat zijn troepen niet zien.

## Zo ver kijken gebouwen en aanvallers om zich heen.
const VIEW_DISTANCE: float = 12.0
const BUILDING_WORTH: int = 2
## Eigen troepen binnen deze afstand van de inslagen houden het vuren tegen.
const SAFETY_DISTANCE: float = ArtillerySupport.RADIUS + 1.5

var _simulation: Simulation
var _team: Entity.Team
var _least_worth: int


func _init(simulation: Simulation, team: Entity.Team, least_worth: int) -> void:
	_simulation = simulation
	_team = team
	_least_worth = least_worth


func think(attackers: Array[Unit]) -> void:
	if not _simulation.artillery.is_ready(_team):
		return
	var cell: Vector2i = find_cell(attackers)
	if cell != Vector2i.MIN:
		_simulation.execute(ArtilleryCommand.new(_team, cell))


## De beste plek, of Vector2i.MIN als wachten beter is.
func find_cell(attackers: Array[Unit]) -> Vector2i:
	var targets: Array[Entity] = _get_visible_targets(attackers)
	var best: Vector2i = Vector2i.MIN
	var best_worth: int = _least_worth - 1
	for target: Entity in targets:
		var worth: int = 0
		for other: Entity in targets:
			if other.position.distance_to(target.position) <= ArtillerySupport.RADIUS:
				worth += BUILDING_WORTH if other is Building else 1
		if worth > best_worth and _is_safe(target.position):
			best = Vector2i(target.position.round())
			best_worth = worth
	return best


func _get_visible_targets(attackers: Array[Unit]) -> Array[Entity]:
	var eyes: Array[Entity] = []
	eyes.append_array(
		_simulation.teams[_team].buildings.filter(
			func(building: Building) -> bool: return building.type.weapon == null
		)
	)
	eyes.append_array(attackers.filter(func(unit: Unit) -> bool: return not unit.combat.is_aboard))
	var others: Array[Entity] = []
	others.append_array(_simulation.units)
	for team: Entity.Team in _simulation.teams:
		others.append_array(_simulation.teams[team].buildings)
	var targets: Array[Entity] = []
	for other: Entity in others:
		if other.team == _team or other.combat.is_dead():
			continue
		for eye: Entity in eyes:
			if eye.position.distance_to(other.position) <= VIEW_DISTANCE:
				targets.append(other)
				break
	return targets


func _is_safe(place: Vector2) -> bool:
	return not _simulation.get_team_units(_team).any(
		func(unit: Unit) -> bool: return unit.position.distance_to(place) <= SAFETY_DISTANCE
	)
