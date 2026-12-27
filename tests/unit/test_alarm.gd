extends "res://tests/test_case.gd"
## Waarschuwingen bij een aanval, en de meldingen in beeld.

const TRUCK: UnitType = preload("res://data/units/supply_truck.tres")
const YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")


func test_each_kind_of_danger_has_its_own_pause() -> void:
	var alarm: AttackAlarm = AttackAlarm.new()
	var base: Building = Building.new(YARD, Vector2i(5, 5))
	check_equal(alarm.report(base, 0.0, true), AttackAlarm.BASE, "basis")
	check_equal(alarm.report(base, 10.0, true), "", "niet blijven herhalen")
	check_equal(alarm.report(_unit(TRUCK, 5), 10.0, true), AttackAlarm.TRUCK, "vrachtwagen")
	check_equal(alarm.report(base, 21.0, true), AttackAlarm.BASE, "later weer wel")


func test_troops_only_warn_out_of_view() -> void:
	var alarm: AttackAlarm = AttackAlarm.new()
	var soldier: Unit = _unit(TestScenario.RIFLEMAN, 40)
	check_equal(alarm.report(soldier, 0.0, true), "", "de speler kijkt al")
	check_equal(alarm.report(soldier, 1.0, false), AttackAlarm.TROOPS, "ver weg")
	check_equal(alarm.report(_unit(TestScenario.RIFLEMAN, 42), 8.0, false), "", "zelfde gevecht")
	check_equal(
		alarm.report(_unit(TestScenario.RIFLEMAN, 90), 8.0, false), AttackAlarm.TROOPS,
		"een ander gevecht"
	)


func test_enemies_never_warn() -> void:
	var enemy: Unit = Unit.new(
		TestScenario.GERMAN, Vector2.ZERO, Vector2.RIGHT, Entity.Team.ENEMY
	)
	check_equal(AttackAlarm.new().report(enemy, 0.0, false), "", "geen melding")


func test_good_news_does_not_hide_danger() -> void:
	var feed: AlertFeed = AlertFeed.new()
	feed._ready()
	feed.announce("Luchtsteun gereed")
	feed.warn(AttackAlarm.BASE)
	feed.warn(AttackAlarm.BASE)
	check_equal(
		feed.get_messages(), PackedStringArray([AttackAlarm.BASE, "Luchtsteun gereed"]),
		"gevaar bovenaan, en niet dubbel"
	)
	feed._process(AlertFeed.VISIBLE_SECONDS + 0.1)
	check(feed.get_messages().is_empty(), "daarna weer weg")
	feed.free()


func _unit(type: UnitType, column: int) -> Unit:
	return Unit.new(type, Vector2(column, 5), Vector2.RIGHT)
