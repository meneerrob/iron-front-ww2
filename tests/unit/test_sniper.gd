extends "res://tests/test_case.gd"
## De scherpschutter: één schot per soldaat, van ver, en verder kwetsbaar.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const SNIPER: UnitType = preload("res://data/units/sniper.tres")
const GERMAN_SNIPER: UnitType = preload("res://data/units/german_sniper.tres")
const GERMAN_MEDIC: UnitType = preload("res://data/units/german_medic.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(50, 50), load(CATALOG_PATH)))
var _shots: int = 0


func test_one_shot_kills_any_soldier() -> void:
	var weapon: WeaponType = SNIPER.weapon
	var worst: float = weapon.damage * minf(CombatSystem.COVER_SHARE, weapon.against_dug_in)
	for file_name: String in DirAccess.get_files_at("res://data/units"):
		var type: UnitType = load("res://data/units/" + file_name.trim_suffix(".remap"))
		if type.armor == WeaponType.Armor.NONE:
			check(worst >= type.max_health, "%s, ook met dekking" % type.display_name)


func test_shoots_from_afar_and_reloads_slowly() -> void:
	_simulation.combat.shot_fired.connect(
		func(shooter: Entity, _target: Entity) -> void:
			if (shooter as Unit).type == SNIPER:
				_shots += 1
	)
	var sniper: Unit = _add(SNIPER, Vector2i(5, 5))
	var first: Unit = _add(TestScenario.GERMAN, Vector2i(13, 5), ENEMY)
	var second: Unit = _add(TestScenario.GERMAN, Vector2i(13, 6), ENEMY)
	for unit: Unit in [first, second]:
		_simulation.execute(StopCommand.new([unit], true))
	_run(20)
	check_equal(_shots, 1, "één schot")
	check(first.combat.is_dead() != second.combat.is_dead(), "één soldaat uitgeschakeld")
	_run(50)
	check_equal(_shots, 1, "nog aan het herladen")
	_run(40)
	check(first.combat.is_dead() and second.combat.is_dead(), "daarna de tweede")
	check_equal(sniper.combat.health, SNIPER.max_health, "zelf buiten bereik")


func test_is_weak_up_close() -> void:
	check(SNIPER.max_health <= TestScenario.RIFLEMAN.max_health * 0.5, "half zo sterk")
	check(SNIPER.weapon.attack_range > TestScenario.RIFLEMAN.weapon.attack_range, "reikt verder")
	check(not SNIPER.weapon.is_effective_against(WeaponType.Armor.LIGHT), "niets tegen voertuigen")
	check_equal(
		SNIPER.weapon.reload_time, GERMAN_SNIPER.weapon.reload_time, "beide partijen gelijk"
	)


func test_saves_his_shot_for_infantry() -> void:
	var sniper: Unit = _add(SNIPER, Vector2i(5, 5))
	var truck: Unit = _add(load("res://data/units/german_truck.tres"), Vector2i(9, 5), ENEMY)
	_run(40)
	check(sniper.combat.target == null, "laat voertuigen met rust")
	_simulation.execute(AttackCommand.new([sniper], truck))
	_run(20)
	check(truck.combat.health < truck.type.max_health, "op bevel schiet hij wel")
	var medic: Unit = _add(GERMAN_MEDIC, Vector2i(12, 5), ENEMY)
	_run(20)
	check_equal(sniper.combat.target, truck, "een bevel gaat voor")
	_simulation.execute(StopCommand.new([sniper]))
	_run(120)
	check(medic.combat.is_dead(), "daarna zoekt hij zelf een soldaat")


func test_switches_from_a_vehicle_while_advancing() -> void:
	var sniper: Unit = _add(SNIPER, Vector2i(5, 5))
	var truck: Unit = _add(load("res://data/units/german_truck.tres"), Vector2i(12, 5), ENEMY)
	_simulation.execute(AttackMoveCommand.new([sniper], Vector2i(20, 5)))
	_run(20)
	check_equal(sniper.combat.target, truck, "houdt halt voor het voertuig")
	var soldier: Unit = _add(TestScenario.GERMAN, Vector2i(12, 7), ENEMY)
	_simulation.execute(StopCommand.new([soldier], true))
	_run(110)
	check(soldier.combat.is_dead(), "schakelt om naar de soldaat")


func test_missions_offer_him_from_the_forest_on() -> void:
	for scenario: MissionScenario in [VillageScenario.new(), LastStandScenario.new()]:
		check(scenario.get_later_products().has("sniper"), "nog niet")
	for scenario: MissionScenario in [ForestScenario.new(), StationScenario.new()]:
		check(not scenario.get_later_products().has("sniper"), "wel")


func test_the_enemy_posts_them_from_the_forest_on() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		for scenario: MissionScenario in [
			ForestScenario.new(), StationScenario.new(), AirfieldScenario.new()
		]:
			scenario.difficulty = level
			var snipers: Array[Unit] = scenario.create_units().filter(
				func(unit: Unit) -> bool: return unit.type == GERMAN_SNIPER
			)
			check_equal(
				snipers.size(), MissionScenario.SNIPERS[level], "aantal in %s" % scenario.get_title()
			)
			for sniper: Unit in snipers:
				check(not sniper.combat.is_hidden, "niet in een hinderlaag")


func test_earlier_missions_have_no_enemy_snipers() -> void:
	for scenario: MissionScenario in [VillageScenario.new(), LastStandScenario.new()]:
		check(
			scenario.create_units().all(
				func(unit: Unit) -> bool: return unit.type != GERMAN_SNIPER
			),
			"geen scherpschutters in %s" % scenario.get_title()
		)


func _add(type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER) -> Unit:
	var unit: Unit = Unit.new(type, Vector2(cell), Vector2.RIGHT, team)
	check(_simulation.add_unit(unit), "%s past" % type.display_name)
	return unit


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
