class_name ArtillerySupport
extends RefCounted
## Houwitsers achter het front, of een schip voor de kust: wie ze mag laten schieten
## en de wachttijd. De granaten zelf zijn een gewone Barrage.

const COOLDOWN: float = 150.0
const RADIUS: float = 3.2
## Vier houwitsers met elk drie granaten.
const SHELLS: int = 12
const SECONDS: float = 4.5

## Of een Command Post in dit gevecht steun geeft.
var is_enabled: bool = true
## Of er een schip voor de kust ligt. Dat schiet voor de speler, zonder Command Post.
var has_ship: bool = false

var _teams: Dictionary[Entity.Team, TeamState]
var _bombard: Callable


## Bombard is Simulation.bombard().
func _init(teams: Dictionary[Entity.Team, TeamState], bombard: Callable) -> void:
	_teams = teams
	_bombard = bombard


func is_available(team: Entity.Team) -> bool:
	if has_ship and team == Entity.Team.PLAYER:
		return true
	return is_enabled and _teams[team].buildings.any(
		func(building: Building) -> bool: return building.type.gives_artillery_support
	)


func is_ready(team: Entity.Team) -> bool:
	return is_available(team) and _teams[team].artillery_wait <= 0.0


func call_fire(team: Entity.Team, at: Vector2i) -> void:
	if not is_ready(team):
		return
	_teams[team].artillery_wait = COOLDOWN
	_bombard.call(team, Vector2(at), RADIUS, SHELLS, SECONDS)


## Zonder Command Post of schip staat er niets klaar: na het bouwen loopt eerst de hele
## wachttijd af.
func tick(delta: float) -> void:
	for team: Entity.Team in _teams:
		var state: TeamState = _teams[team]
		state.artillery_wait = maxf(0.0, state.artillery_wait - delta) if is_available(team) else COOLDOWN
