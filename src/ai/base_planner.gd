class_name BasePlanner
extends RefCounted
## Bouwt de basis van de computer op en herbouwt wat verloren gaat.

## Vrije ruimte rond elk gebouw, zodat units er altijd langs kunnen.
const MARGIN: int = 1
## Afstand die vrij blijft bij voorraden, voor de vrachtwagens.
const SUPPLY_MARGIN: int = 2
## De computer zet geschut niet verder van zijn basis dan dit.
const MAX_DISTANCE: int = 7
## Onder deze conditie laat de computer een gebouw repareren, als hij geld over heeft.
const REPAIR_BELOW: float = 0.7
const REPAIR_CREDITS: int = 600

## Zoveel eerder dan de eerste houwitser begint de computer aan het gebouw ervoor.
const HOWITZER_LEAD: float = 90.0

## Speeltijd in seconden, bijgehouden door AiPlayer.
var elapsed: float = 0.0
## Gebouwen waar geen plek voor was; die slaan we over.
var skipped: Array[BuildingType] = []

var _simulation: Simulation
var _team: Entity.Team
var _profile: AiProfile


func _init(simulation: Simulation, team: Entity.Team, profile: AiProfile) -> void:
	_simulation = simulation
	_team = team
	_profile = profile


func think(front: Vector2) -> void:
	_repair()
	var ready: BuildingType = _simulation.production.get_ready_building(_team)
	if ready != null:
		_place(ready, front)
		return
	var next: BuildingType = get_next()
	if next != null and _get_queue().items.is_empty():
		_simulation.execute(ProductionCommand.new(_team, next))


## Het gebouw dat nu het hardst nodig is, of null als alles er staat.
func get_next() -> BuildingType:
	var state: TeamState = _simulation.teams[_team]
	if state.get_producer(ProductType.Category.BUILDING) == null:
		return null
	if state.has_low_power():
		return _profile.power_plant
	var needed: Dictionary[BuildingType, int] = {}
	for type: BuildingType in _profile.build_order:
		if _is_too_early(type):
			continue
		needed[type] = needed.get(type, 0) + 1
		if state.count(type) < needed[type] and not skipped.has(type):
			return type
	return null


## Wat alleen voor houwitsers nodig is, kan wachten: eerder kost het vooral tanks.
func _is_too_early(type: BuildingType) -> bool:
	if _profile.howitzer == null or elapsed >= _profile.howitzer_seconds - HOWITZER_LEAD:
		return false
	return _profile.howitzer.prerequisites.has(type)


## Geld dat het leger niet mag uitgeven, omdat er eerst gebouwd moet worden.
func get_reserved_credits() -> int:
	var next: BuildingType = get_next()
	return next.cost if next != null and _get_queue().items.is_empty() else 0


## De beste vrije plek, of Vector2i.MIN als er geen is.
func find_cell(type: BuildingType, front: Vector2) -> Vector2i:
	var best: Vector2i = Vector2i.MIN
	var best_score: float = INF
	for cell: Vector2i in _get_candidates(type):
		var area: Rect2i = Rect2i(cell, type.get_size())
		if not _simulation.can_place(_team, type, cell) or not _has_room(area):
			continue
		# De computer kiest zoals altijd een plek waar niemand staat.
		if not _simulation.is_free_of_units(area):
			continue
		var score: float = _score(type, Vector2(area.position) + Vector2(area.size) * 0.5, front)
		if score < best_score:
			best = cell
			best_score = score
	return best


func _repair() -> void:
	var state: TeamState = _simulation.teams[_team]
	if state.credits < REPAIR_CREDITS:
		return
	for building: Building in state.buildings:
		var health: float = building.combat.health / building.type.max_health
		if health < REPAIR_BELOW and not building.is_repairing:
			_simulation.execute(RepairCommand.new(building))


func _place(type: BuildingType, front: Vector2) -> void:
	var cell: Vector2i = find_cell(type, front)
	if cell != Vector2i.MIN:
		_simulation.execute(PlaceBuildingCommand.new(_team, cell))
		return
	skipped.append(type)
	_simulation.execute(ProductionCommand.new(_team, type, true))


func _get_queue() -> ProductionQueue:
	return _simulation.production.get_queue(_team, ProductType.Category.BUILDING)


func _get_candidates(type: BuildingType) -> Array[Vector2i]:
	var seen: Dictionary[Vector2i, bool] = {}
	for building: Building in _simulation.teams[_team].buildings:
		# Los geschut of een opslag buiten de basis is geen plek om omheen te bouwen.
		if not building.type.is_base():
			continue
		var reach: Rect2i = building.get_area().grow(mini(type.build_radius, MAX_DISTANCE))
		reach.position -= type.get_size() - Vector2i.ONE
		reach.size += type.get_size() - Vector2i.ONE
		for cell: Vector2i in MapData.cells_in(reach):
			seen[cell] = true
	var cells: Array[Vector2i] = []
	cells.assign(seen.keys())
	return cells


func _has_room(area: Rect2i) -> bool:
	var map: MapData = _simulation.map
	for cell: Vector2i in MapData.cells_in(area.grow(MARGIN)):
		if map.is_in_bounds(cell) and map.get_occupant(cell) is Building:
			return false
	return _simulation.supply_points.all(
		func(point: SupplyPoint) -> bool:
			return not point.get_area().grow(SUPPLY_MARGIN).intersects(area)
	)


## Lager is beter: depots bij de voorraad, geschut aan het front, de rest bijeen.
func _score(type: BuildingType, center: Vector2, front: Vector2) -> float:
	if type.accepts_supplies:
		var nearest: float = INF
		for point: SupplyPoint in _simulation.supply_points:
			if not point.is_empty():
				nearest = minf(nearest, center.distance_to(point.get_area().get_center()))
		if nearest < INF:
			return nearest
	if type.weapon != null:
		return center.distance_to(front)
	var home: Building = _simulation.teams[_team].get_producer(ProductType.Category.BUILDING)
	# Is de bouwplaats net vernietigd, dan komt het laatste gebouw zo ver mogelijk naar achteren.
	var from_home: float = 0.0 if home == null else center.distance_to(home.position)
	return from_home - 0.2 * center.distance_to(front)
