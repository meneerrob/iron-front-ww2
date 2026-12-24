class_name RepairSystem
extends RefCounted
## Herstelt gebouwen waarvoor dat gevraagd is, zolang er geld is.

## Deel van de volledige conditie dat er per seconde bij komt.
const SPEED: float = 0.03
## Volledig herstel kost dit deel van de bouwprijs.
const COST_SHARE: float = 0.4
const SELL_SHARE: float = 0.5
## Prijs voor gebouwen die niet te koop zijn, zoals de Construction Yard.
const DEFAULT_COST: int = 2000


func tick(teams: Dictionary[Entity.Team, TeamState], delta: float) -> void:
	for state: TeamState in teams.values():
		for building: Building in state.buildings:
			if building.is_repairing:
				_repair(building, state, delta)


static func can_repair(building: Building) -> bool:
	return building.combat.health < building.type.max_health


static func get_repair_cost(building: Building) -> int:
	var damage: float = 1.0 - building.combat.health / building.type.max_health
	return ceili(_get_price(building) * COST_SHARE * damage)


## Een beschadigd gebouw levert minder op.
static func get_sell_value(building: Building) -> int:
	return floori(building.type.cost * SELL_SHARE * building.combat.health / building.type.max_health)


static func _get_price(building: Building) -> int:
	return building.type.cost if building.type.cost > 0 else DEFAULT_COST


func _repair(building: Building, state: TeamState, delta: float) -> void:
	var price: float = _get_price(building) * COST_SHARE * SPEED * delta
	building.repair_debt += price
	var due: int = floori(building.repair_debt)
	if state.credits < maxi(due, 1):
		building.repair_debt -= price
		return
	state.credits -= due
	building.repair_debt -= due
	var limit: float = building.type.max_health
	building.combat.health = minf(limit, building.combat.health + limit * SPEED * delta)
	if building.combat.health >= limit:
		building.is_repairing = false
