extends "res://tests/test_case.gd"
## Gebouwen en muren houden schoten tegen; wapens van boven schieten eroverheen.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const WALL: ObstacleType = preload("res://data/obstacles/castle_wall_y.tres")
const CASTLE: ObstacleType = preload("res://data/obstacles/castle.tres")
const FENCE: ObstacleType = preload("res://data/obstacles/fence_y.tres")
const HOUSE: ObstacleType = preload("res://data/obstacles/house.tres")
const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const BUNKER: BuildingType = preload("res://data/buildings/german_bunker.tres")
const POST: BuildingType = preload("res://data/buildings/german_mg_post.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/german_barracks.tres")
const SHERMAN: UnitType = TestScenario.SHERMAN
const RIFLEMAN: UnitType = TestScenario.RIFLEMAN
const BAZOOKA: UnitType = TestScenario.BAZOOKA
const GERMAN: UnitType = TestScenario.GERMAN


func test_nobody_shoots_through_a_castle_wall() -> void:
	for type: UnitType in [SHERMAN, RIFLEMAN, BAZOOKA]:
		var simulation: Simulation = _create()
		_add_wall(simulation, WALL)
		var ours: Unit = _add(simulation, type, Vector2i(10, 12), PLAYER)
		var theirs: Unit = _add(simulation, GERMAN, Vector2i(14, 12), ENEMY)
		var shots: Array[Entity] = _watch_shots(simulation)
		_run(simulation, 200)
		check_equal(shots.size(), 0, "niemand schiet: %s" % type.display_name)
		check(ours.combat.target == null and theirs.combat.target == null, "geen doel")
		check_equal(ours.get_cell(), Vector2i(10, 12), "blijft staan zonder bevel")


func test_houses_block_but_fences_do_not() -> void:
	for type: ObstacleType in [HOUSE, CASTLE, FENCE]:
		var simulation: Simulation = _create()
		check(simulation.map.add_obstacle(Obstacle.new(type, Vector2i(12, 12))), "past")
		var middle: int = 12 + type.footprint.y / 2
		var ours: Unit = _add(simulation, SHERMAN, Vector2i(11, middle), PLAYER)
		var theirs: Unit = _add(
			simulation, GERMAN, Vector2i(12 + type.footprint.x, middle), ENEMY
		)
		var is_clear: bool = simulation.combat.line_of_fire.is_clear(ours, theirs)
		check_equal(is_clear, type == FENCE, type.display_name)
		check_equal(
			simulation.combat.line_of_fire.is_clear(theirs, ours), is_clear, "beide kanten op"
		)


func test_rock_hills_stop_shots() -> void:
	var scenario: SkirmishRiverScenario = SkirmishRiverScenario.new()
	var map: MapData = scenario.create_map(load(CATALOG_PATH) as TerrainCatalog)
	var line: LineOfFire = LineOfFire.new(map)
	var rocks: int = 0
	for hill: Obstacle in scenario.create_scenery():
		if not hill.type.blocks_fire:
			continue
		var area: Rect2 = Rect2(hill.get_area())
		var middle: float = area.get_center().y
		rocks += 1
		check(
			line.get_blocked_length(
				Vector2(area.position.x - 1.0, middle), Vector2(area.end.x + 1.0, middle)
			) > 2.0,
			"dwars door de rots"
		)
	check(rocks > 3, "rotsheuvels: %d" % rocks)


func test_an_ordered_attack_goes_around_the_wall() -> void:
	for type: UnitType in [SHERMAN, RIFLEMAN]:
		var simulation: Simulation = _create()
		_add_wall(simulation, WALL)
		var ours: Unit = _add(simulation, type, Vector2i(10, 12), PLAYER)
		var theirs: Unit = _add(simulation, GERMAN, Vector2i(14, 12), ENEMY)
		theirs.combat.reload_left = 999.0
		theirs.is_holding = true
		var starts: Array[Vector2] = []
		simulation.combat.shot_fired.connect(
			func(shooter: Entity, _target: Entity) -> void: starts.append(shooter.position)
		)
		simulation.execute(AttackCommand.new([ours], theirs))
		_run(simulation, 1200)
		check(theirs.combat.is_dead(), "doel vernietigd: %s" % type.display_name)
		check(not starts.is_empty() and starts[0].distance_to(Vector2(10, 12)) > 3.0, "liep om")


func test_mortars_fire_over_walls() -> void:
	var simulation: Simulation = _create()
	_add_wall(simulation, WALL)
	var mortar: Unit = _add(simulation, MORTAR, Vector2i(8, 12), PLAYER)
	var theirs: Unit = _add(simulation, GERMAN, Vector2i(14, 12), ENEMY)
	theirs.is_holding = true
	_run(simulation, 200)
	check(theirs.combat.health < theirs.type.max_health, "geraakt over de muur")
	check_equal(mortar.get_cell(), Vector2i(8, 12), "zonder te bewegen")


func test_a_breach_opens_the_line() -> void:
	var simulation: Simulation = _create()
	var walls: Array[Obstacle] = _add_wall(simulation, WALL)
	var ours: Unit = _add(simulation, SHERMAN, Vector2i(10, 12), PLAYER)
	var theirs: Unit = _add(simulation, GERMAN, Vector2i(14, 12), ENEMY)
	simulation.execute(AttackCommand.new([ours], walls[1]))
	_run(simulation, 40)
	check(walls[1].combat.health < walls[1].get_max_health(), "de muur zelf is te raken")
	walls[1].combat.health = 1.0
	_run(simulation, 300)
	check(walls[1].combat.is_dead(), "bres")
	check(theirs.combat.is_dead(), "door de bres geraakt")


func test_buildings_block_and_can_be_hit() -> void:
	var simulation: Simulation = _create()
	var barracks: Building = Building.new(BARRACKS, Vector2i(12, 12), ENEMY)
	check(simulation.add_building(barracks), "past")
	var line: LineOfFire = simulation.combat.line_of_fire
	var ours: Unit = _add(simulation, SHERMAN, Vector2i(9, 12), PLAYER)
	var behind: Unit = _add(simulation, GERMAN, Vector2i(15, 12), ENEMY)
	check(line.is_clear(ours, barracks), "het gebouw zelf is te raken")
	check(not line.is_clear(ours, behind), "wie erachter staat niet")
	var yard: int = 12 + BARRACKS.footprint.y
	check(is_zero_approx(line.get_blocked_length(Vector2(9, yard), Vector2(15, yard))), "erf")


func test_a_bunker_fires_past_its_own_walls_and_over_sandbags() -> void:
	var simulation: Simulation = _create()
	var bunker: Building = Building.new(BUNKER, Vector2i(12, 12), ENEMY)
	check(simulation.add_building(bunker), "bunker past")
	check(simulation.add_building(Building.new(POST, Vector2i(10, 12), ENEMY)), "post past")
	var ours: Unit = _add(simulation, SHERMAN, Vector2i(8, 12), PLAYER)
	check(simulation.combat.line_of_fire.is_clear(bunker, ours), "vrij schootsveld")


func test_grazing_a_corner_is_allowed() -> void:
	var simulation: Simulation = _create()
	check(simulation.map.add_obstacle(Obstacle.new(HOUSE, Vector2i(10, 10))), "past")
	var line: LineOfFire = simulation.combat.line_of_fire
	check(line.get_blocked_length(Vector2(8, 9), Vector2(14, 9)) == 0.0, "vlak erlangs")
	check(line.get_blocked_length(Vector2(9, 10), Vector2(10, 9)) < 0.01, "langs de hoek")
	check(line.get_blocked_length(Vector2(9, 11), Vector2(13, 10)) > 2.9, "erdoorheen")
	check(is_equal_approx(
		line.get_blocked_length(Vector2(9, 9), Vector2(12, 12)),
		line.get_blocked_length(Vector2(12, 12), Vector2(9, 9))
	), "heen en terug gelijk")


## Een doel dat een unit zelf koos, maakt plaats voor wie wel te raken is.
func test_a_visible_enemy_goes_before_one_behind_a_wall() -> void:
	var simulation: Simulation = _create()
	_add_wall(simulation, WALL)
	var ours: Unit = _add(simulation, SHERMAN, Vector2i(10, 12), PLAYER)
	var hidden: Unit = _add(simulation, GERMAN, Vector2i(14, 12), ENEMY)
	var visible: Unit = _add(simulation, GERMAN, Vector2i(6, 12), ENEMY)
	ours.combat.target = hidden
	ours.combat.is_pursuing = true
	ours.combat.is_retaliating = true
	_run(simulation, 6)
	check(ours.combat.target == visible, "kiest wie hij kan raken")


func test_every_base_building_blocks_and_guns_do_not() -> void:
	for file: String in ResourceLoader.list_directory("res://data/buildings"):
		var type: BuildingType = load("res://data/buildings/" + file) as BuildingType
		# Een kanon in een kuil is laag, ook als het geen gewoon wapen heeft.
		var is_house: bool = type.is_base() and type.can_be_destroyed and type.turret_texture == null
		var is_solid: bool = is_house or type == BUNKER
		check_equal(type.blocks_fire, is_solid, file)


## Drie stukken muur onder elkaar op x = 12, van y = 6 tot en met 17.
func _add_wall(simulation: Simulation, type: ObstacleType) -> Array[Obstacle]:
	var walls: Array[Obstacle] = []
	for y: int in [6, 10, 14]:
		walls.append(Obstacle.new(type, Vector2i(12, y)))
		check(simulation.map.add_obstacle(walls[-1]), "muur past")
	return walls


func _watch_shots(simulation: Simulation) -> Array[Entity]:
	var shooters: Array[Entity] = []
	simulation.combat.shot_fired.connect(
		func(shooter: Entity, _target: Entity) -> void: shooters.append(shooter)
	)
	return shooters


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(30, 30), load(CATALOG_PATH)))


func _add(simulation: Simulation, type: UnitType, cell: Vector2i, team: Entity.Team) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "geen plaats op %s" % cell)
	return unit


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
