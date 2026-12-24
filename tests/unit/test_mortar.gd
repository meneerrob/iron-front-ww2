extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const GUN: BuildingType = preload("res://data/buildings/german_gun.tres")


func test_mortar_is_strong_against_guns_and_weak_against_tanks() -> void:
	var weapon: WeaponType = MORTAR.weapon
	var gun: float = weapon.get_damage_against(WeaponType.Armor.GUN)
	check(gun > weapon.get_damage_against(WeaponType.Armor.BUILDING), "geschut")
	check(gun > weapon.get_damage_against(WeaponType.Armor.HEAVY) * 4.0, "tank")
	var rifle: WeaponType = TestScenario.RIFLEMAN.weapon
	check_equal(
		rifle.get_damage_against(WeaponType.Armor.GUN),
		rifle.get_damage_against(WeaponType.Armor.BUILDING), "ander wapen maakt geen verschil"
	)


func test_mortar_outranges_and_destroys_a_gun() -> void:
	var simulation: Simulation = _create()
	check(MORTAR.weapon.attack_range > GUN.weapon.attack_range, "reikt verder")
	var gun: Building = Building.new(GUN, Vector2i(25, 10), ENEMY)
	check(simulation.add_building(gun), "geschut past")
	var mortar: Unit = _add(simulation, MORTAR, Vector2(5, 10), PLAYER)
	simulation.execute(AttackCommand.new([mortar], gun))
	_run(simulation, 20 * 60)
	check(gun.combat.is_dead(), "geschut vernietigd, nog %.0f" % gun.combat.health)
	check_equal(mortar.combat.health, MORTAR.max_health, "zonder zelf geraakt te worden")


func test_mortar_cannot_fire_at_close_enemies() -> void:
	var simulation: Simulation = _create()
	_add(simulation, MORTAR, Vector2(10, 10), PLAYER)
	var enemy: Unit = _add(simulation, TestScenario.GERMAN, Vector2(11, 10), ENEMY)
	enemy.combat.reload_left = 999.0
	_run(simulation, 200)
	check_equal(enemy.combat.health, enemy.type.max_health, "te dichtbij")


func test_shell_hits_a_group_but_misses_who_walked_away() -> void:
	var simulation: Simulation = _create()
	var mortar: Unit = _add(simulation, MORTAR, Vector2(5, 10), PLAYER)
	var group: Array[Unit] = []
	for i: int in range(3):
		group.append(_add(simulation, TestScenario.GERMAN, Vector2(14, 9 + i), ENEMY))
		group[i].combat.reload_left = 999.0
	simulation.execute(AttackCommand.new([mortar], group[1]))
	for i: int in range(200):
		simulation.tick()
		if group[1].combat.health < group[1].type.max_health:
			break
	for unit: Unit in group:
		check(unit.combat.health < unit.type.max_health, "hele groep geraakt")

	var shell: Projectile = Projectile.new(mortar, group[0])
	var aimed_at: Vector2 = group[0].position
	group[0].position += Vector2(6, 0)
	while not shell.advance(0.05):
		pass
	check_equal(shell.position, aimed_at, "valt waar het doel stond")


func test_computer_brings_mortars_later() -> void:
	var scenario: FirstStrikeScenario = FirstStrikeScenario.new()
	var profile: AiProfile = scenario.get_enemy_profile()
	check(profile.mortar != null, "mortier bekend")
	check(profile.mortar_seconds > profile.first_attack_seconds, "niet bij de eerste aanval")
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, profile)
	var is_mortar: Callable = func(unit: Unit) -> bool: return unit.type == profile.mortar
	for i: int in range(20 * int(profile.mortar_seconds - 10.0)):
		simulation.tick()
		ai.tick()
	check(not simulation.units.any(is_mortar), "nog geen mortieren")
	var has_seen: bool = false
	for i: int in range(20 * 180):
		simulation.tick()
		ai.tick()
		has_seen = has_seen or simulation.units.any(is_mortar)
	check(has_seen, "later wel")


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(40, 30), load(CATALOG_PATH)))


func _add(simulation: Simulation, type: UnitType, at: Vector2, team: Entity.Team) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "geen plaats op %s" % at)
	return unit


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
