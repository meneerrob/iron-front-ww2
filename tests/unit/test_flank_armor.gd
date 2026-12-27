extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const LUCHS: UnitType = preload("res://data/units/panzer_ii_luchs.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const CENTER: Vector2i = Vector2i(15, 15)


func test_sides_follow_the_hull() -> void:
	var tank: Unit = Unit.new(TestScenario.SHERMAN, Vector2(CENTER), Vector2.RIGHT)
	var sides: Dictionary[Vector2, FlankArmor.Face] = {
		Vector2(4, 0): FlankArmor.Face.FRONT,
		Vector2(4, 4): FlankArmor.Face.FRONT,
		Vector2(4, -4): FlankArmor.Face.FRONT,
		Vector2(0, 4): FlankArmor.Face.FLANK,
		Vector2(0, -4): FlankArmor.Face.FLANK,
		Vector2(-4, 4): FlankArmor.Face.REAR,
		Vector2(-4, -4): FlankArmor.Face.REAR,
		Vector2(-4, 0): FlankArmor.Face.REAR,
	}
	for offset: Vector2 in sides:
		check_equal(FlankArmor.get_face(tank, tank.position + offset), sides[offset], str(offset))
	tank.combat.turret_angle = PI
	check_equal(
		FlankArmor.get_face(tank, tank.position + Vector2(4, 0)), FlankArmor.Face.FRONT,
		"de koepel telt niet mee"
	)


func test_only_tanks_have_weak_flanks() -> void:
	var tanks: Array[UnitType] = [
		TestScenario.SHERMAN, TestScenario.STUART, TestScenario.PANZER, LUCHS,
	]
	for file_name: String in ResourceLoader.list_directory("res://data/units"):
		var type: UnitType = load("res://data/units/" + file_name)
		check_equal(type.has_weak_flanks, tanks.has(type), type.display_name)


func test_buttons_tell_about_flanks() -> void:
	check(Matchup.describe(TestScenario.SHERMAN).has(Matchup.WEAK_FLANKS), "tank")
	check(Matchup.describe(TestScenario.BAZOOKA).has(Matchup.HITS_FLANKS), "bazooka")
	for type: UnitType in [TestScenario.RIFLEMAN, HALFTRACK, load("res://data/units/m12_gmc.tres")]:
		for line: String in [Matchup.WEAK_FLANKS, Matchup.HITS_FLANKS]:
			check(not Matchup.describe(type).has(line), type.display_name)


func test_rocket_from_behind_hurts_more() -> void:
	var front: float = _get_first_hit(TestScenario.BAZOOKA, TestScenario.PANZER, Vector2i(5, 0))
	var side: float = _get_first_hit(TestScenario.BAZOOKA, TestScenario.PANZER, Vector2i(0, 5))
	var rear: float = _get_first_hit(TestScenario.BAZOOKA, TestScenario.PANZER, Vector2i(-5, 0))
	check(front > 0.0, "van voren geraakt")
	check(is_equal_approx(side, front * FlankArmor.FLANK_FACTOR), "van opzij: %s" % side)
	check(is_equal_approx(rear, front * FlankArmor.REAR_FACTOR), "van achteren: %s" % rear)


func test_bullets_and_other_vehicles_make_no_difference() -> void:
	for pair: Array in [
		[TestScenario.RIFLEMAN, TestScenario.PANZER], [TestScenario.BAZOOKA, HALFTRACK],
	]:
		var front: float = _get_first_hit(pair[0], pair[1], Vector2i(4, 0))
		var rear: float = _get_first_hit(pair[0], pair[1], Vector2i(-4, 0))
		check(front > 0.0 and is_equal_approx(front, rear), pair[0].display_name)


func test_standing_tank_turns_its_front_to_the_target() -> void:
	var simulation: Simulation = _create()
	var tank: Unit = _add(simulation, TestScenario.PANZER, CENTER, ENEMY)
	var target: Unit = _add(simulation, TestScenario.SHERMAN, CENTER - Vector2i(5, 0), PLAYER)
	tank.facing = Vector2.RIGHT
	target.combat.reload_left = 999.0
	_run(simulation, 20)
	check(FlankArmor.get_face(tank, target.position) == FlankArmor.Face.REAR, "draaien kost tijd")
	_run(simulation, 80)
	check(FlankArmor.get_face(tank, target.position) == FlankArmor.Face.FRONT, "en dan klaar")
	check_equal(tank.get_cell(), CENTER, "blijft op zijn plek")


func test_moving_tank_keeps_its_course() -> void:
	var simulation: Simulation = _create()
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(4, 15), PLAYER)
	var target: Unit = _add(simulation, TestScenario.PANZER, Vector2i(8, 11), ENEMY)
	target.combat.reload_left = 999.0
	simulation.execute(MoveCommand.new([tank], Vector2i(25, 15)))
	_run(simulation, 60)
	check(not tank.movement.is_idle() and tank.combat.target == target, "schiet rijdend")
	check(tank.facing.normalized().is_equal_approx(Vector2.RIGHT), "neus in de rijrichting")


func test_flank_hit_is_reported() -> void:
	var simulation: Simulation = _create()
	var tank: Unit = _add(simulation, TestScenario.PANZER, CENTER, ENEMY)
	tank.facing = Vector2.LEFT
	tank.combat.reload_left = 999.0
	_add(simulation, TestScenario.BAZOOKA, CENTER + Vector2i(5, 0), PLAYER)
	var sides: Array[FlankArmor.Face] = []
	simulation.combat.flank_hit.connect(
		func(_victim: Entity, face: FlankArmor.Face) -> void: sides.append(face)
	)
	_run(simulation, 200)
	check(not sides.is_empty() and sides[0] == FlankArmor.Face.REAR, "eerst van achteren")
	check(sides.size() < 3, "daarna staat de neus goed")


## Schade van het eerste schot op een tank die naar rechts kijkt en niet meedraait.
func _get_first_hit(shooter: UnitType, victim: UnitType, offset: Vector2i) -> float:
	var simulation: Simulation = _create()
	var target: Unit = _add(simulation, victim.duplicate(), CENTER, ENEMY)
	target.type.weapon = null
	target.facing = Vector2.RIGHT
	_add(simulation, shooter, CENTER + offset, PLAYER)
	for i: int in range(200):
		simulation.tick()
		if target.combat.health < target.get_max_health():
			break
	return target.get_max_health() - target.combat.health
func _create(size: Vector2i = Vector2i(30, 30)) -> Simulation:
	return Simulation.new(MapData.new(size, load(CATALOG_PATH)))


func _unit(type: UnitType, cell: Vector2i, team: Entity.Team) -> Unit:
	return Unit.new(type, cell, Vector2.RIGHT, team)


func _add(simulation: Simulation, type: UnitType, cell: Vector2i, team: Entity.Team) -> Unit:
	var unit: Unit = _unit(type, cell, team)
	check(simulation.add_unit(unit), "geen plaats op %s" % cell)
	return unit


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
