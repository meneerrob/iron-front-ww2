class_name SimulationWriter
extends RefCounted
## Zet een lopende simulatie om in gewone gegevens. Units en gebouwen krijgen een
## nummer, zodat verwijzingen zoals doelen bewaard blijven.

const COMBAT_FIELDS: Array[String] = [
	"health", "is_pursuing", "is_retaliating", "assault_goal", "assault_attempts", "reload_left",
	"reload_speed", "turret_angle", "dig_progress", "alarm_left", "pursuit_cell",
	"is_hidden", "is_aboard",
]
const MOVEMENT_FIELDS: Array[String] = [
	"cell", "next_cell", "is_stepping", "step_cost", "has_target", "target", "order_id",
	"needs_path", "avoid_units", "wait_ticks", "is_making_way", "pace",
	"march_id", "march_left", "march_step",
]
const HARVEST_FIELDS: Array[String] = ["step", "cargo", "time_left", "is_travelling"]
const PROJECTILE_FIELDS: Array[String] = ["position", "previous_position", "goal", "is_finished"]
const ORDER_FIELDS: Array[String] = ["kind", "cell", "goal", "order_id", "pace", "march_id"]
const LANDING_FIELDS: Array[String] = [
	"step", "start", "goal", "position", "previous_position", "rally", "time_left",
]
const TRAIN_FIELDS: Array[String] = [
	"step", "team", "cars", "row", "start", "goal", "position", "previous_position", "speed",
	"is_staying", "exit", "rally", "time_left", "closed_area",
]
const SITE_FIELDS: Array[String] = ["team", "cell", "time_left"]
const ZONE_FIELDS: Array[String] = ["team", "area", "clear_area", "required", "elapsed"]
const BARRAGE_FIELDS: Array[String] = [
	"team", "times", "places", "elapsed", "announced", "landed",
]
const STRIKE_FIELDS: Array[String] = [
	"team", "target", "elapsed", "dropped", "downed_at", "plane", "heading", "exit_seconds",
	"is_strafing", "aim",
]
const LANDING_PLANE_FIELDS: Array[String] = ["touchdown", "stop", "elapsed"]
const CAPTURE_FIELDS: Array[String] = ["holder", "contender", "progress"]
const CATEGORIES: Array[ProductType.Category] = [
	ProductType.Category.BUILDING, ProductType.Category.INFANTRY, ProductType.Category.VEHICLE,
]

var _simulation: Simulation
var _entities: Array[Entity] = []
var _ids: Dictionary[Entity, int] = {}
var _living_count: int = 0


func _init(simulation: Simulation) -> void:
	_simulation = simulation
	for unit: Unit in simulation.units:
		get_id(unit)
	for state: TeamState in simulation.teams.values():
		for building: Building in state.buildings:
			get_id(building)
	_living_count = _entities.size()


## Nummer van een unit of gebouw, of -1 voor null. Wat al vernietigd is maar nog
## ergens als doel of schutter genoemd wordt, komt er achteraan bij.
func get_id(entity: Entity) -> int:
	if entity == null:
		return -1
	if not _ids.has(entity):
		_ids[entity] = _entities.size()
		_entities.append(entity)
	return _ids[entity]


func write() -> Dictionary:
	var teams: Dictionary = {}
	for team: Entity.Team in _simulation.teams:
		teams[int(team)] = _write_team(team)
	var projectiles: Array = _simulation.combat.projectiles.map(_write_projectile)
	var path_queue: Array = _simulation.movement.path_queue.map(get_id)
	# Als laatste, want de lijst kan tijdens het schrijven nog groeien.
	var entities: Array = []
	var index: int = 0
	while index < _entities.size():
		entities.append(_write_entity(_entities[index], index < _living_count))
		index += 1
	return {
		"entities": entities,
		"living_count": _living_count,
		"teams": teams,
		"supplies": _simulation.supply_points.map(
			func(point: SupplyPoint) -> Array: return [point.amount, point.growth]
		),
		"projectiles": projectiles,
		"path_queue": path_queue,
		"barrages": _simulation.barrages.map(
			func(barrage: Barrage) -> Dictionary: return copy_fields(barrage, BARRAGE_FIELDS)
		),
		"strikes": _simulation.air.strikes.map(
			func(strike: AirStrike) -> Dictionary: return copy_fields(strike, STRIKE_FIELDS)
		),
		"plane_landings": _simulation.air.landings.map(
			func(plane: PlaneLanding) -> Dictionary: return copy_fields(plane, LANDING_PLANE_FIELDS)
		),
		"runway": _simulation.air.runway,
		"obstacles": _write_obstacles(),
		"garrisons": _write_garrisons(),
		"blown_bridges": _simulation.blown_bridges.duplicate(),
		"bridge_work": _simulation.bridges.progress.duplicate(),
		"captures": _write_captures(),
		"zones": _simulation.zones.map(
			func(zone: ZoneHold) -> Dictionary: return copy_fields(zone, ZONE_FIELDS)
		),
		"landing": _simulation.landing.crafts.map(_write_craft),
		"trains": _simulation.trains.trains.map(_write_train),
		"sites": _simulation.construction.sites.map(_write_site),
		"is_line_closed": _simulation.trains.is_line_closed,
		"tick_count": _simulation.combat.tick_count,
		"last_order_id": _simulation.last_order_id,
	}


func write_ai(ai: AiPlayer) -> Dictionary:
	return {
		"ticks": ai.ticks,
		"skipped": ai.base.skipped.map(_get_path),
		"garrison": _write_members(ai.army.garrison.keys()),
		"attackers": _write_members(ai.army.attackers),
		"next_attack": ai.army.next_attack,
		"attack_size": ai.army.attack_size,
		"launches": ai.army.launches,
		"last_side": ai.army.last_side,
		"dice": ai.army.dice,
		"marches": ai.army.marches.map(_write_march),
		"raid": {
			"raiders": ai.army.raids.raiders.filter(_is_known).map(get_id),
			"prey": get_id(ai.army.raids.prey) if _is_known(ai.army.raids.prey) else -1,
			"next": ai.army.raids.next_raid, "deadline": ai.army.raids.deadline,
		},
	}


func _write_march(march: AttackMarch) -> Dictionary:
	return {
		"units": _write_members(march.units), "points": march.points.duplicate(),
		"has_started": march.has_started, "deadline": march.deadline,
	}


static func copy_fields(from: Object, fields: Array[String]) -> Dictionary:
	var values: Dictionary = {}
	for field: String in fields:
		values[field] = from.get(field)
	return values


func _write_entity(entity: Entity, is_living: bool) -> Dictionary:
	var data: Dictionary = {
		"team": int(entity.team),
		"combat": copy_fields(entity.combat, COMBAT_FIELDS),
		# Vernietigde objecten houden geen doel, anders blijft de lijst groeien.
		"target": get_id(entity.combat.target) if is_living else -1,
	}
	if entity is Obstacle:
		data["obstacle"] = _simulation.map.obstacles.find(entity)
		return data
	var building: Building = entity as Building
	if building != null:
		data["building"] = building.type.resource_path
		data["cell"] = building.cell
		data["has_yard"] = building.has_yard
		data["is_repairing"] = building.is_repairing
		data["repair_debt"] = building.repair_debt
		data["flight"] = building.flight
		return data
	var unit: Unit = entity as Unit
	data["unit"] = unit.type.resource_path
	data["position"] = unit.position
	data["previous_position"] = unit.previous_position
	data["facing"] = unit.facing
	data["movement"] = copy_fields(unit.movement, MOVEMENT_FIELDS)
	data["path"] = Array(unit.movement.path, TYPE_NIL, &"", null)
	data["is_unloading"] = unit.is_unloading
	data["tag"] = unit.tag
	data["boarding"] = get_id(unit.boarding) if is_living else -1
	data["entering"] = _simulation.map.obstacles.find(unit.entering) if is_living else -1
	data["is_holding"] = unit.is_holding
	data["bridge"] = unit.bridge
	data["orders"] = unit.orders.map(_write_order) if is_living else []
	data["passengers"] = unit.passengers.map(_write_entity.bind(false))
	if unit.harvest != null:
		data["harvest"] = copy_fields(unit.harvest, HARVEST_FIELDS)
		data["source"] = _simulation.supply_points.find(unit.harvest.source)
		data["depot"] = get_id(unit.harvest.depot) if is_living else -1
	return data


func _write_order(order: QueuedOrder) -> Dictionary:
	var data: Dictionary = copy_fields(order, ORDER_FIELDS)
	data["target"] = get_id(order.target)
	return data


## Alleen wat beschadigd of verdwenen is: volgnummer en conditie.
func _write_obstacles() -> Dictionary:
	var damaged: Dictionary = {}
	var obstacles: Array[Obstacle] = _simulation.map.obstacles
	for i: int in range(obstacles.size()):
		if obstacles[i].combat.health < obstacles[i].get_max_health():
			damaged[i] = obstacles[i].combat.health
	return damaged


## Per gebouw dat te veroveren is: volgnummer en stand.
func _write_captures() -> Dictionary:
	var captures: Dictionary = {}
	for point: CapturePoint in _simulation.captures.points:
		captures[_simulation.map.obstacles.find(point.house)] = copy_fields(point, CAPTURE_FIELDS)
	return captures


## Per bezet huis de bewoners, in volgorde van binnenkomst.
func _write_garrisons() -> Dictionary:
	var garrisons: Dictionary = {}
	for unit: Unit in _simulation.units:
		if unit.shelter != null:
			var index: int = _simulation.map.obstacles.find(unit.shelter)
			garrisons[index] = unit.shelter.occupants.map(get_id)
	return garrisons


func _write_team(team: Entity.Team) -> Dictionary:
	var state: TeamState = _simulation.teams[team]
	var rally: Dictionary = {}
	for category: ProductType.Category in state.rally_points:
		rally[int(category)] = state.rally_points[category]
	var queues: Dictionary = {}
	for category: ProductType.Category in CATEGORIES:
		var queue: ProductionQueue = _simulation.production.get_queue(team, category)
		queues[int(category)] = {
			"items": queue.items.map(_get_path),
			"progress": queue.progress,
			"is_ready": queue.is_ready,
		}
	return {
		"credits": state.credits, "rally": rally, "queues": queues,
		"air_wait": state.air_wait, "has_air_support": state.has_air_support,
		"artillery_wait": state.artillery_wait,
	}


func _write_projectile(projectile: Projectile) -> Dictionary:
	var data: Dictionary = copy_fields(projectile, PROJECTILE_FIELDS)
	data["shooter"] = get_id(projectile.shooter)
	data["target"] = get_id(projectile.target)
	return data


func _write_craft(craft: LandingCraft) -> Dictionary:
	var data: Dictionary = copy_fields(craft, LANDING_FIELDS)
	data["cargo"] = craft.cargo.map(_get_path)
	return data


func _write_train(train: Train) -> Dictionary:
	var data: Dictionary = copy_fields(train, TRAIN_FIELDS)
	data["cargo"] = train.cargo.map(_get_path)
	return data


func _write_site(site: ConstructionSite) -> Dictionary:
	var data: Dictionary = copy_fields(site, SITE_FIELDS)
	data["type"] = _get_path(site.type)
	return data


func _get_path(resource: Resource) -> String:
	return resource.resource_path


## Leden van een groep. Wie meerijdt heeft geen eigen nummer: dan het voertuig en de plaats.
func _write_members(units: Array) -> Array:
	var members: Array = []
	for unit: Unit in units:
		if _is_known(unit):
			members.append(get_id(unit))
		elif unit.combat.is_aboard:
			for vehicle: Unit in _simulation.units:
				var seat: int = vehicle.passengers.find(unit)
				if seat >= 0:
					members.append(Vector2i(get_id(vehicle), seat))
	return members


func _is_known(entity: Entity) -> bool:
	return _ids.has(entity)
