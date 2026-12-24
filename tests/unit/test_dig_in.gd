extends "res://tests/test_case.gd"
## Ingraven, mitrailleurs en lichte pantserwagens.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const SCOUT: UnitType = preload("res://data/units/sdkfz_222.tres")
const POST: BuildingType = preload("res://data/buildings/mg_post.tres")


func test_soldier_under_tank_fire_digs_in() -> void:
	var simulation: Simulation = _create()
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(10, 10), PLAYER)
	_add(simulation, TestScenario.PANZER, Vector2(16, 10), ENEMY)
	var needed: int = 0
	while not soldier.combat.is_dug_in() and needed < 400 and not soldier.combat.is_dead():
		simulation.tick()
		needed += 1
	check(soldier.combat.is_dug_in(), "ingegraven")
	check_equal(soldier.get_cell(), Vector2i(10, 10), "blijft op zijn plek")
	simulation.execute(MoveCommand.new([soldier], Vector2i(4, 10)))
	_run(simulation, 5)
	check(not soldier.combat.is_dug_in(), "wie loopt, verlaat zijn put")


func test_digging_in_helps_against_tanks_but_not_mortars() -> void:
	var gun: WeaponType = TestScenario.PANZER.weapon
	check(gun.against_dug_in < 0.5, "granaten doen veel minder")
	check_equal(load("res://data/weapons/mortar.tres").against_dug_in, 1.0, "mortier blijft sterk")
	var damage: Array[float] = []
	for progress: float in [0.0, 1.0]:
		var simulation: Simulation = _create()
		var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(10, 10), PLAYER)
		soldier.combat.dig_progress = progress
		_add(simulation, TestScenario.PANZER, Vector2(16, 10), ENEMY)
		for i: int in range(200):
			simulation.tick()
			if soldier.combat.health < soldier.type.max_health:
				break
		damage.append(soldier.type.max_health - soldier.combat.health)
	check(damage[1] > 0.0 and damage[1] < damage[0] * 0.5, "schade %s" % [damage])


func test_infantry_fire_does_not_make_soldiers_dig() -> void:
	var simulation: Simulation = _create()
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(10, 10), PLAYER)
	_add(simulation, TestScenario.GERMAN, Vector2(14, 10), ENEMY)
	_run(simulation, 60)
	check_equal(soldier.combat.dig_progress, 0.0, "vecht gewoon door")


func test_armored_car_beats_infantry_but_not_tanks() -> void:
	for type: UnitType in [GREYHOUND, SCOUT]:
		check(type.speed > TestScenario.SHERMAN.speed * 1.4, "%s is snel" % type.display_name)
		var weapon: WeaponType = type.weapon
		var soldier: float = weapon.get_damage_against(WeaponType.Armor.NONE)
		check(soldier > weapon.get_damage_against(WeaponType.Armor.HEAVY) * 10.0, type.display_name)
		var simulation: Simulation = _create()
		var car: Unit = _add(simulation, type, Vector2(5, 10), PLAYER)
		var soldiers: Array[Unit] = []
		for i: int in range(3):
			soldiers.append(_add(simulation, TestScenario.GERMAN, Vector2(10, 9 + i), ENEMY))
		_run(simulation, 500)
		check(not car.combat.is_dead(), "%s wint van drie soldaten" % type.display_name)
		check(soldiers.all(func(unit: Unit) -> bool: return unit.combat.is_dead()), "verslagen")
		var tank: Unit = _add(simulation, TestScenario.PANZER, Vector2(10, 14), ENEMY)
		_run(simulation, 600)
		check(car.combat.is_dead() and not tank.combat.is_dead(), "verliest van een tank")


func test_machine_gun_post_stops_infantry() -> void:
	var simulation: Simulation = _create()
	var post: Building = Building.new(POST, Vector2i(10, 10))
	check(simulation.add_building(post), "post past")
	var attackers: Array[Unit] = []
	for i: int in range(5):
		attackers.append(_add(simulation, TestScenario.GERMAN, Vector2(24, 8 + i), ENEMY))
	simulation.execute(AttackMoveCommand.new(attackers, Vector2i(10, 12)))
	_run(simulation, 700)
	check(not post.combat.is_dead(), "post staat nog")
	var alive: int = attackers.filter(
		func(unit: Unit) -> bool: return not unit.combat.is_dead()
	).size()
	check_equal(alive, 0, "aanval afgeslagen")


func test_mill_sails_lie_in_front_of_the_mill() -> void:
	var type: ObstacleType = load("res://data/obstacles/windmill.tres")
	check(type.rotor_texture != null, "molen heeft wieken")
	var front: float = (type.footprint.x + type.footprint.y) * IsoMath.HALF_TILE.y
	check(Rotor.get_sort_y(type.footprint) < front, "units ervoor blijven zichtbaar")


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(40, 30), load(CATALOG_PATH)))


func _add(simulation: Simulation, type: UnitType, at: Vector2, team: Entity.Team) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "geen plaats op %s" % at)
	return unit


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
