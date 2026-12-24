class_name MissionScenario
extends CountryScenario
## Basis voor de missies van de campagne.

const CAPTAIN: RadioMessage.Speaker = RadioMessage.Speaker.CAPTAIN
const SERGEANT: RadioMessage.Speaker = RadioMessage.Speaker.SERGEANT
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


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
