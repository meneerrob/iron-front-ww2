class_name BattleReport
extends RefCounted
## Houdt bij wat beide partijen verliezen en hoe sterk ze zijn, voor het verslag na afloop.
## Kijkt alleen mee: het gevecht verandert er niet door.

const SAMPLE_SECONDS: int = 30

## Per partij hoeveel er van elke soort verloren is, met het pad van de soort als sleutel.
var losses: Dictionary[Entity.Team, Dictionary] = {
	Entity.Team.PLAYER: {}, Entity.Team.ENEMY: {},
}
## Elke halve minuut één meting: speltijd, en dan legerwaarde, geld en totaal verloren, telkens
## eerst van de speler en dan van de vijand.
var samples: Array[PackedInt32Array] = []
## Onwaar als het begin van het gevecht ontbreekt, bij een spel uit een oudere versie.
var is_complete: bool = true

var _simulation: Simulation
var _is_closed: bool = false


func _init(simulation: Simulation) -> void:
	_simulation = simulation
	simulation.unit_died.connect(_on_unit_died)
	simulation.building_destroyed.connect(_on_building_lost)
	simulation.aircraft_lost.connect(_on_building_lost)
	_measure()


## Na elke simulatietik aanroepen.
func tick() -> void:
	var ticks: int = roundi(SAMPLE_SECONDS / Simulation.TICK_SECONDS)
	if not _is_closed and _simulation.combat.tick_count % ticks == 0:
		_measure()


## Het gevecht is beslist: wie blijft kijken, verandert het verslag niet meer.
func close() -> void:
	if not _is_closed:
		_measure()
	_is_closed = true


## Verliezen van één partij, de grootste aantallen eerst, per soort product.
func get_losses(team: Entity.Team, category: ProductType.Category) -> Dictionary[ProductType, int]:
	var found: Dictionary[ProductType, int] = {}
	var paths: Array = losses[team].keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return losses[team][a] > losses[team][b])
	for path: String in paths:
		var type: ProductType = load(path) as ProductType
		if type != null and _get_category(type) == category:
			found[type] = losses[team][path]
	return found


func count_losses(team: Entity.Team, category: ProductType.Category) -> int:
	var total: int = 0
	for amount: int in get_losses(team, category).values():
		total += amount
	return total


## Legerwaarde in dollars per meting.
func get_strength(team: Entity.Team) -> PackedInt32Array:
	return _get_column(1 if team == Entity.Team.PLAYER else 2)


## Speltijd in seconden per meting.
func get_times() -> PackedInt32Array:
	return _get_column(0)


## Voor het opgeslagen spel en voor BattleArchive.
func get_state() -> Dictionary:
	return {
		"player_losses": losses[Entity.Team.PLAYER].duplicate(),
		"enemy_losses": losses[Entity.Team.ENEMY].duplicate(),
		"samples": samples.map(func(sample: PackedInt32Array) -> Array: return Array(sample)),
		"is_complete": is_complete,
	}


func restore(state: Dictionary) -> void:
	is_complete = state.get("is_complete", false)
	if state.is_empty():
		return
	losses[Entity.Team.PLAYER] = state["player_losses"].duplicate()
	losses[Entity.Team.ENEMY] = state["enemy_losses"].duplicate()
	samples.clear()
	for sample: Array in state["samples"]:
		samples.append(PackedInt32Array(sample))


func _get_column(index: int) -> PackedInt32Array:
	var values: PackedInt32Array = []
	for sample: PackedInt32Array in samples:
		values.append(sample[index])
	return values


## Gebouwen zonder categorie, zoals geparkeerde vliegtuigen, tellen gewoon als gebouw.
static func _get_category(type: ProductType) -> ProductType.Category:
	return ProductType.Category.BUILDING if type is BuildingType else type.category


func _on_unit_died(unit: Unit) -> void:
	_add_loss(unit.team, unit.type)


func _on_building_lost(building: Building) -> void:
	_add_loss(building.team, building.type)


func _add_loss(team: Entity.Team, type: ProductType) -> void:
	if not _is_closed and losses.has(team):
		losses[team][type.resource_path] = losses[team].get(type.resource_path, 0) + 1


func _measure() -> void:
	var sample: PackedInt32Array = [roundi(_simulation.get_seconds())]
	for team: Entity.Team in losses:
		sample.append(_get_army_value(team))
	for team: Entity.Team in losses:
		sample.append(_simulation.teams[team].credits)
	for team: Entity.Team in losses:
		var total: int = 0
		for amount: int in losses[team].values():
			total += amount
		sample.append(total)
	samples.append(sample)


func _get_army_value(team: Entity.Team) -> int:
	var total: int = 0
	for unit: Unit in _simulation.units:
		if unit.team == team:
			total += _get_value(unit)
			for soldier: Unit in unit.passengers:
				total += _get_value(soldier)
	return total


## Vrachtwagens en hospikken vechten niet mee.
static func _get_value(unit: Unit) -> int:
	return unit.type.cost if unit.type.weapon != null else 0
