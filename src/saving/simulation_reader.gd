class_name SimulationReader
extends RefCounted
## Bouwt een simulatie op uit de gegevens van SimulationWriter.

var _data: Dictionary
var _entities: Array[Entity] = []


func _init(data: Dictionary) -> void:
	_data = data


func create_simulation(scenario: Scenario, catalog: TerrainCatalog) -> Simulation:
	var simulation: Simulation = ScenarioLoader.create_world(scenario, catalog)
	for i: int in range(simulation.supply_points.size()):
		simulation.supply_points[i].amount = _data["supplies"][i][0]
		simulation.supply_points[i].growth = _data["supplies"][i][1]
	_restore_obstacles(simulation)
	for area: Rect2i in _data.get("blown_bridges", []):
		simulation.map.remove_bridge(area)
		simulation.blown_bridges.append(area)
	simulation.bridges.progress.assign(_data.get("bridge_work", {}))
	_restore_captures(simulation)
	for entry: Dictionary in _data["entities"]:
		_entities.append(_create_entity(entry, simulation))
	_restore_garrisons(simulation)
	_add_living(simulation)
	for i: int in range(_entities.size()):
		_link(_entities[i], _data["entities"][i], simulation)
	for entry: Dictionary in _data["projectiles"]:
		var shooter: Entity = get_entity(entry["shooter"])
		var projectile: Projectile = Projectile.new(shooter, get_entity(entry["target"]))
		_apply(projectile, entry, SimulationWriter.PROJECTILE_FIELDS)
		simulation.combat.projectiles.append(projectile)
	for id: int in _data["path_queue"]:
		simulation.movement.path_queue.append(get_entity(id) as Unit)
	for entry: Dictionary in _data["landing"]:
		var craft: LandingCraft = LandingCraft.new()
		_apply(craft, entry, SimulationWriter.LANDING_FIELDS)
		craft.cargo.assign(entry["cargo"].map(_load_type))
		simulation.landing.add(craft)
	for entry: Dictionary in _data["trains"]:
		var train: Train = Train.new()
		_apply(train, entry, SimulationWriter.TRAIN_FIELDS)
		train.cargo.assign(entry["cargo"].map(_load_type))
		simulation.trains.add(train)
	for entry: Dictionary in _data.get("sites", []):
		var site: ConstructionSite = ConstructionSite.new()
		_apply(site, entry, SimulationWriter.SITE_FIELDS)
		site.type = _load_type(entry["type"])
		simulation.construction.add(site)
	simulation.trains.is_line_closed = _data["is_line_closed"]
	for entry: Dictionary in _data["barrages"]:
		var barrage: Barrage = Barrage.new()
		_apply(barrage, entry, SimulationWriter.BARRAGE_FIELDS)
		simulation.barrages.append(barrage)
	for entry: Dictionary in _data["strikes"]:
		var strike: AirStrike = AirStrike.new()
		_apply(strike, entry, SimulationWriter.STRIKE_FIELDS)
		simulation.air.strikes.append(strike)
	for entry: Dictionary in _data.get("plane_landings", []):
		var plane: PlaneLanding = PlaneLanding.new()
		_apply(plane, entry, SimulationWriter.LANDING_PLANE_FIELDS)
		simulation.air.landings.append(plane)
	simulation.air.runway = _data.get("runway", Rect2i())
	for entry: Dictionary in _data["zones"]:
		var zone: ZoneHold = ZoneHold.new()
		_apply(zone, entry, SimulationWriter.ZONE_FIELDS)
		simulation.zones.append(zone)
	simulation.combat.tick_count = _data["tick_count"]
	simulation.last_order_id = _data["last_order_id"]
	for team: Entity.Team in simulation.teams:
		_restore_team(simulation, team)
	return simulation


## Na het maken van de computerspeler, want die begint met zijn startgeld.
func restore_ai(ai: AiPlayer, data: Dictionary, simulation: Simulation) -> void:
	for team: Entity.Team in simulation.teams:
		simulation.teams[team].credits = _data["teams"][int(team)]["credits"]
	ai.ticks = data["ticks"]
	ai.base.skipped.assign(data["skipped"].map(_load_type))
	ai.army.garrison.clear()
	for member: Variant in data["garrison"]:
		ai.army.garrison[_get_member(member)] = true
	ai.army.attackers.assign(data["attackers"].map(_get_member))
	ai.army.next_attack = data["next_attack"]
	ai.army.attack_size = data["attack_size"]
	ai.army.launches = data.get("launches", 0)
	ai.army.last_side = data.get("last_side", -1)
	ai.army.dice = data.get("dice", 0)
	for entry: Dictionary in data.get("marches", []):
		var march: AttackMarch = AttackMarch.new()
		march.units.assign(entry["units"].map(_get_member))
		march.points.assign(entry["points"])
		march.has_started = entry["has_started"]
		march.deadline = entry["deadline"]
		ai.army.marches.append(march)
	if data.has("raid"):
		var raid: Dictionary = data["raid"]
		ai.army.raids.raiders.assign(raid["raiders"].map(get_entity))
		ai.army.raids.prey = get_entity(raid["prey"]) as Unit
		ai.army.raids.next_raid = raid["next"]
		ai.army.raids.deadline = raid["deadline"]


func get_entity(id: int) -> Entity:
	return _entities[id] if id >= 0 else null


## Een nummer, of het voertuig en de plaats van wie meerijdt.
func _get_member(member: Variant) -> Unit:
	if member is Vector2i:
		return (get_entity(member.x) as Unit).passengers[member.y]
	return get_entity(member) as Unit


## Kapotte huizen zijn weg vóórdat units en gebouwen hun plek krijgen.
func _restore_obstacles(simulation: Simulation) -> void:
	for index: int in _data["obstacles"]:
		var obstacle: Obstacle = simulation.map.obstacles[index]
		obstacle.combat.health = _data["obstacles"][index]
		if obstacle.combat.is_dead():
			simulation.map.vacate(obstacle.get_area())


func _restore_captures(simulation: Simulation) -> void:
	var captures: Dictionary = _data.get("captures", {})
	for point: CapturePoint in simulation.captures.points:
		var index: int = simulation.map.obstacles.find(point.house)
		if captures.has(index):
			_apply(point, captures[index], SimulationWriter.CAPTURE_FIELDS)


## Voordat units hun plek krijgen, want wie binnen zit, heeft er geen.
func _restore_garrisons(simulation: Simulation) -> void:
	var garrisons: Dictionary = _data.get("garrisons", {})
	for index: int in garrisons:
		var house: Obstacle = simulation.map.obstacles[index]
		for id: int in garrisons[index]:
			var unit: Unit = get_entity(id) as Unit
			unit.shelter = house
			house.occupants.append(unit)
			house.team = unit.team


func _create_entity(entry: Dictionary, simulation: Simulation) -> Entity:
	if entry.has("obstacle"):
		return simulation.map.obstacles[entry["obstacle"]]
	var team: Entity.Team = entry["team"] as Entity.Team
	if entry.has("building"):
		var building: Building = Building.new(_load_type(entry["building"]), entry["cell"], team)
		building.has_yard = entry.get("has_yard", false)
		building.is_repairing = entry["is_repairing"]
		building.repair_debt = entry["repair_debt"]
		building.flight = entry.get("flight", -1.0)
		return building
	var type: UnitType = _load_type(entry["unit"])
	var unit: Unit = Unit.new(type, entry["position"], entry["facing"], team)
	unit.previous_position = entry["previous_position"]
	_apply(unit.movement, entry["movement"], SimulationWriter.MOVEMENT_FIELDS)
	unit.movement.path.assign(entry["path"])
	unit.is_unloading = entry["is_unloading"]
	unit.tag = entry.get("tag", "")
	for data: Dictionary in entry["passengers"]:
		var passenger: Unit = _create_entity(data, simulation) as Unit
		_apply(passenger.combat, data["combat"], SimulationWriter.COMBAT_FIELDS)
		unit.passengers.append(passenger)
	return unit


func _add_living(simulation: Simulation) -> void:
	var units: Array[Unit] = []
	for i: int in range(_data["living_count"]):
		var building: Building = _entities[i] as Building
		if building == null:
			units.append(_entities[i] as Unit)
		elif not simulation.add_building(building):
			push_error("Geen plaats voor %s op %s" % [building.type.display_name, building.cell])
	simulation.restore_units(units)


## Pas als alles bestaat kunnen units en gebouwen naar elkaar verwijzen.
func _link(entity: Entity, entry: Dictionary, simulation: Simulation) -> void:
	_apply(entity.combat, entry["combat"], SimulationWriter.COMBAT_FIELDS)
	entity.combat.target = get_entity(entry["target"])
	var unit: Unit = entity as Unit
	if unit == null:
		return
	unit.boarding = get_entity(entry["boarding"]) as Unit
	var goal: int = entry.get("entering", -1)
	unit.entering = simulation.map.obstacles[goal] if goal >= 0 else null
	unit.is_holding = entry.get("is_holding", false)
	unit.bridge = entry.get("bridge", Rect2i())
	for data: Dictionary in entry.get("orders", []):
		var order: QueuedOrder = QueuedOrder.new()
		_apply(order, data, SimulationWriter.ORDER_FIELDS)
		order.target = get_entity(data["target"])
		unit.orders.append(order)
	if unit.harvest == null:
		return
	_apply(unit.harvest, entry["harvest"], SimulationWriter.HARVEST_FIELDS)
	unit.harvest.depot = get_entity(entry["depot"]) as Building
	var source: int = entry["source"]
	unit.harvest.source = simulation.supply_points[source] if source >= 0 else null


func _restore_team(simulation: Simulation, team: Entity.Team) -> void:
	var entry: Dictionary = _data["teams"][int(team)]
	var state: TeamState = simulation.teams[team]
	state.credits = entry["credits"]
	state.air_wait = entry["air_wait"]
	state.has_air_support = entry["has_air_support"]
	state.artillery_wait = entry.get("artillery_wait", 0.0)
	for category: int in entry["rally"]:
		state.rally_points[category as ProductType.Category] = entry["rally"][category]
	for category: ProductType.Category in SimulationWriter.CATEGORIES:
		var saved: Dictionary = entry["queues"][int(category)]
		var queue: ProductionQueue = simulation.production.get_queue(team, category)
		queue.items.assign(saved["items"].map(_load_type))
		queue.progress = saved["progress"]
		queue.is_ready = saved["is_ready"]


func _apply(to: Object, values: Dictionary, fields: Array[String]) -> void:
	for field: String in fields:
		# Een spel uit een oudere versie kent nieuwe velden nog niet.
		if values.has(field):
			to.set(field, values[field])


func _load_type(path: String) -> Resource:
	return load(path)
