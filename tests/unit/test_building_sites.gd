extends "res://tests/test_case.gd"
## Een gebouw op een plek waar eigen units staan: eerst gaan zij opzij, dan komt het gebouw.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")
const POWER: BuildingType = preload("res://data/buildings/power_plant.tres")
const SITE: Vector2i = Vector2i(14, 10)


func test_a_full_site_is_cleared_before_the_building_comes() -> void:
	for type: UnitType in [TestScenario.RIFLEMAN, TestScenario.SHERMAN]:
		var simulation: Simulation = _create()
		# Ook rondom staan units, dus iedereen moet verder weg.
		var area: Rect2i = Rect2i(SITE, POWER.get_size())
		for cell: Vector2i in MapData.cells_in(area.grow(1)):
			simulation.add_unit(Unit.new(type, cell, Vector2.RIGHT))
		var count: int = simulation.units.size()
		_place(simulation)
		check_equal(simulation.teams[PLAYER].buildings.size(), 1, "nog niet gebouwd")
		check(simulation.construction.get_site(PLAYER) != null, "bouwplek gekozen")
		var ticks: int = _wait_for_building(simulation)
		check_equal(simulation.teams[PLAYER].buildings.size(), 2, "%s: gebouwd" % type.display_name)
		print("  %d x %s weg na %.1f s" % [count, type.display_name, ticks * Simulation.TICK_SECONDS])
		check_equal(simulation.units.size(), count, "iedereen leeft nog")
		for unit: Unit in simulation.units:
			check(not area.has_point(unit.movement.cell), "niemand onder het gebouw")
		check(simulation.production.get_ready_building(PLAYER) == null, "wachtrij is leeg")


func test_an_empty_site_is_built_at_once() -> void:
	var simulation: Simulation = _create()
	_place(simulation)
	check_equal(simulation.teams[PLAYER].buildings.size(), 2, "meteen gebouwd")


func test_units_that_hold_position_move_and_keep_holding() -> void:
	var simulation: Simulation = _create()
	var unit: Unit = _add(simulation, TestScenario.RIFLEMAN, SITE)
	simulation.execute(StopCommand.new([unit], true))
	_place(simulation)
	_wait_for_building(simulation)
	check_equal(simulation.teams[PLAYER].buildings.size(), 2, "gebouwd")
	check(unit.is_holding, "houdt daarna weer positie")


func test_traffic_goes_around_a_waiting_site() -> void:
	var simulation: Simulation = _create()
	var stuck: Unit = _add(simulation, TestScenario.RIFLEMAN, SITE)
	var walker: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(6, 14))
	simulation.execute(MoveCommand.new([walker], Vector2i(24, 9)))
	_place(simulation)
	var area: Rect2i = Rect2i(SITE, POWER.get_size())
	for i: int in range(400):
		# Houd de plek bezet, zodat de tank er echt omheen moet.
		if i < 300:
			stuck.position = SITE
			stuck.movement = UnitMovement.new(SITE)
			simulation._grid.reserve(SITE, stuck)
		simulation.tick()
		check(not area.has_point(walker.movement.cell), "tank rijdt niet over de bouwplek")
	check_equal(walker.get_cell(), Vector2i(24, 9), "tank is aangekomen")


func test_shut_in_units_do_not_lose_the_building() -> void:
	var simulation: Simulation = _create()
	var unit: Unit = _add(simulation, TestScenario.RIFLEMAN, SITE)
	var area: Rect2i = Rect2i(SITE, POWER.get_size())
	for cell: Vector2i in MapData.cells_in(area.grow(1)):
		if not area.has_point(cell):
			simulation.map.set_terrain(cell, TerrainCatalog.Id.WATER)
	var abandoned: Array[ConstructionSite] = []
	simulation.construction.site_abandoned.connect(
		func(site: ConstructionSite) -> void: abandoned.append(site)
	)
	_place(simulation)
	_run(simulation, ceili(SiteSystem.MAX_SECONDS / Simulation.TICK_SECONDS) + 2)
	check_equal(abandoned.size(), 1, "opgegeven")
	check_equal(unit.get_cell(), SITE, "kon niet weg")
	check(simulation.production.get_ready_building(PLAYER) == POWER, "gebouw nog te plaatsen")


func test_cancelling_or_choosing_again_replaces_the_site() -> void:
	var simulation: Simulation = _create()
	_add(simulation, TestScenario.RIFLEMAN, SITE)
	_place(simulation)
	simulation.execute(PlaceBuildingCommand.new(PLAYER, Vector2i(10, 15)))
	check(simulation.construction.get_site(PLAYER) == null, "oude plek vervalt")
	check_equal(simulation.teams[PLAYER].buildings.size(), 2, "op de nieuwe plek gebouwd")

	simulation = _create()
	_add(simulation, TestScenario.RIFLEMAN, SITE)
	_place(simulation)
	simulation.execute(ProductionCommand.new(PLAYER, POWER, true))
	_run(simulation, 200)
	check(simulation.construction.get_site(PLAYER) == null, "geannuleerd")
	check_equal(simulation.teams[PLAYER].buildings.size(), 1, "niets gebouwd")


func test_enemies_still_block_a_site() -> void:
	var simulation: Simulation = _create()
	_add(simulation, TestScenario.GERMAN, SITE, ENEMY)
	_place(simulation)
	check(simulation.construction.get_site(PLAYER) == null, "geen bouwplek")
	check_equal(simulation.teams[PLAYER].buildings.size(), 1, "niets gebouwd")


func test_a_waiting_site_is_saved() -> void:
	var scenario: SkirmishScenario = SkirmishScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var base: Vector2i = simulation.teams[PLAYER].buildings[0].cell
	var cell: Vector2i = Vector2i.MIN
	for candidate: Vector2i in MapData.cells_in(Rect2i(base, Vector2i.ONE).grow(8)):
		if simulation.can_place(PLAYER, POWER, candidate):
			if simulation.is_free_of_units(Rect2i(candidate, POWER.get_size())):
				cell = candidate
				break
	check(_add(simulation, TestScenario.SHERMAN, cell) != null, "tank op de plek")
	_finish_production(simulation)
	simulation.execute(PlaceBuildingCommand.new(PLAYER, cell))
	_run(simulation, 3)
	var state: Dictionary = SaveGames.decode(
		SaveGames.encode(SimulationWriter.new(simulation).write())
	)
	var copy: Simulation = SimulationReader.new(state).create_simulation(
		scenario, load(CATALOG_PATH)
	)
	check(copy.construction.get_site(PLAYER) != null, "bouwplek bewaard")
	_run(simulation, 200)
	_run(copy, 200)
	check(
		SimulationWriter.new(simulation).write() == SimulationWriter.new(copy).write(),
		"gaat hetzelfde verder"
	)
	check(simulation.construction.get_site(PLAYER) == null, "gebouwd")


func _create() -> Simulation:
	var simulation: Simulation = Simulation.new(MapData.new(Vector2i(40, 40), load(CATALOG_PATH)))
	check(simulation.add_building(Building.new(YARD, Vector2i(10, 10))), "yard")
	return simulation


func _add(
	simulation: Simulation, type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER
) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, team)
	return unit if simulation.add_unit(unit) else null


func _finish_production(simulation: Simulation) -> void:
	simulation.teams[PLAYER].credits = 1000
	simulation.execute(ProductionCommand.new(PLAYER, POWER))
	simulation.production.get_queue(PLAYER, ProductType.Category.BUILDING).progress = 1.0
	simulation.production.tick(Simulation.TICK_SECONDS)


func _place(simulation: Simulation) -> void:
	_finish_production(simulation)
	simulation.execute(PlaceBuildingCommand.new(PLAYER, SITE))


func _wait_for_building(simulation: Simulation) -> int:
	for i: int in range(400):
		if simulation.teams[PLAYER].buildings.size() > 1:
			return i
		simulation.tick()
	return 400


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
