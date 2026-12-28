class_name ScenarioLoader
extends RefCounted
## Maakt van een scenario een simulatie, zonder weergave.


static func create_simulation(scenario: Scenario, catalog: TerrainCatalog) -> Simulation:
	var simulation: Simulation = create_world(scenario, catalog)
	simulation.teams[Entity.Team.PLAYER].credits = scenario.get_start_credits()
	for building: Building in scenario.create_buildings():
		if not simulation.add_building(building):
			_report(building.type.display_name, building.cell)
	for unit: Unit in scenario.create_units():
		if not simulation.add_unit(unit):
			_report(unit.type.display_name, unit.get_cell())
	HousePlanner.new(simulation, Entity.Team.ENEMY).occupy_now(
		scenario.count_held_houses(), Difficulty.HOUSE_SQUAD[scenario.difficulty]
	)
	scenario.start(simulation)
	return simulation


## Alleen de kaart met obstakels en voorraden, nog zonder partijen.
static func create_world(scenario: Scenario, catalog: TerrainCatalog) -> Simulation:
	var simulation: Simulation = Simulation.new(scenario.create_map(catalog))
	simulation.air.is_enabled = scenario.has_air_support()
	simulation.artillery.is_enabled = scenario.has_artillery_support()
	simulation.artillery.has_ship = scenario.has_naval_support()
	for obstacle: Obstacle in scenario.create_obstacles():
		if not simulation.map.add_obstacle(obstacle):
			_report(obstacle.type.display_name, obstacle.cell)
	simulation.bridges.is_enabled = scenario.has_bridge_work()
	simulation.captures.add_houses(simulation.map.obstacles)
	for point: SupplyPoint in scenario.create_supply_points():
		if not simulation.add_supply_point(point):
			_report("voorraad", point.cell)
	return simulation


static func _report(what: String, cell: Vector2i) -> void:
	push_error("Geen plaats voor %s op %s" % [what, cell])
