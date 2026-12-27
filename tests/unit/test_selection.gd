extends "res://tests/test_case.gd"


func test_replace_add_and_toggle() -> void:
	var units: Array[Unit] = _create_units()
	var selection: Selection = Selection.new()
	selection.replace([units[0]])
	selection.add([units[0], units[1]])
	check_equal(selection.get_units().size(), 2, "geen dubbele units")
	selection.toggle(units[0])
	check(not selection.has(units[0]), "toggle haalt weg")
	selection.toggle(units[0])
	check(selection.has(units[0]), "toggle voegt toe")
	selection.replace([])
	check(selection.is_empty(), "leeg")


func test_groups() -> void:
	var units: Array[Unit] = _create_units()
	var selection: Selection = Selection.new()
	selection.replace([units[0], units[1]])
	selection.store_group(3)
	selection.replace([units[2]])
	selection.recall_group(3)
	check_equal(selection.get_units(), [units[0], units[1]] as Array[Unit], "groep 3")
	selection.recall_group(4)
	check_equal(selection.get_units().size(), 2, "onbekende groep verandert niets")
	selection.replace([])
	selection.store_group(3)
	selection.recall_group(3)
	check_equal(selection.get_units().size(), 2, "lege selectie wist de groep niet")


func test_pick_prefers_the_front_unit() -> void:
	var back: Unit = Unit.new(TestScenario.SHERMAN, Vector2(5, 5), Vector2.RIGHT)
	var front: Unit = Unit.new(TestScenario.SHERMAN, Vector2(5.5, 5.5), Vector2.RIGHT)
	var both: Array[Unit] = [front, back]
	var overlap: Vector2 = IsoMath.cell_to_screen(Vector2(5.5, 5.5)) + Vector2(0, -20)
	check_equal(UnitPicker.pick(both, overlap), front, "voorste unit")
	check_equal(UnitPicker.pick([back], overlap), back, "achterste unit alleen")
	check(UnitPicker.pick(both, overlap + Vector2(500, 0)) == null, "lege plek")


func test_pick_in_rect_and_same_type() -> void:
	var units: Array[Unit] = _create_units()
	var everything: Rect2 = Rect2(-5000, -5000, 10000, 10000)
	check_equal(UnitPicker.pick_in_rect(units, everything).size(), 3, "alles")
	var around_first: Rect2 = UnitPicker.body_rect(units[0]).grow(5)
	check_equal(UnitPicker.pick_in_rect(units, around_first), [units[0]] as Array[Unit], "eerste")
	var tanks: Array[Unit] = UnitPicker.pick_same_type(units, TestScenario.SHERMAN, everything)
	check_equal(tanks.size(), 1, "alleen tanks")


func _create_units() -> Array[Unit]:
	return [
		Unit.new(TestScenario.RIFLEMAN, Vector2(2, 2), Vector2.RIGHT),
		Unit.new(TestScenario.RIFLEMAN, Vector2(8, 2), Vector2.RIGHT),
		Unit.new(TestScenario.SHERMAN, Vector2(2, 9), Vector2.RIGHT),
	]


func test_unit_card_shows_average_condition() -> void:
	var units: Array[Unit] = _create_units()
	var pair: Array[Unit] = [units[0], units[1]]
	check(is_equal_approx(UnitCard.get_condition(pair), 1.0), "alles heel")
	units[0].combat.health = units[0].type.max_health * 0.5
	units[1].combat.health = 0.0
	check(is_equal_approx(UnitCard.get_condition(pair), 0.25), "gemiddelde van beide")
	check(is_equal_approx(UnitCard.get_condition([] as Array[Unit]), 0.0), "lege groep")
	check_equal(UiStyle.get_health_color(1.0), UiStyle.GOOD, "heel is groen")
	check_equal(UiStyle.get_health_color(0.5), UiStyle.GOLD, "half is geel")
	check_equal(UiStyle.get_health_color(0.2), UiStyle.BAD, "bijna stuk is rood")


func test_a_group_survives_a_ride() -> void:
	var units: Array[Unit] = _create_units()
	var vehicle: Unit = Unit.new(
		preload("res://data/units/m3_halftrack.tres"), Vector2(5, 5), Vector2.RIGHT
	)
	var selection: Selection = Selection.new()
	selection.replace([units[0], units[1]])
	selection.store_group(1)
	for unit: Unit in [units[0], units[1]]:
		unit.combat.is_aboard = true
		vehicle.passengers.append(unit)
		selection.deselect(unit)
	check(selection.is_empty(), "wie instapt, is niet meer gekozen")
	check(selection.recall_group(1, [vehicle]), "de groep bestaat nog")
	check_equal(selection.get_units(), [vehicle] as Array[Unit], "onderweg kies je het voertuig")
	for unit: Unit in vehicle.passengers:
		unit.combat.is_aboard = false
	vehicle.passengers.clear()
	selection.recall_group(1, [vehicle])
	check_equal(selection.get_units(), [units[0], units[1]] as Array[Unit], "daarna weer de groep")
	selection.remove(units[0])
	selection.remove(units[1])
	check(not selection.recall_group(1), "gesneuveld is weg uit de groep")


func test_the_center_is_always_at_a_unit() -> void:
	var selection: Selection = Selection.new()
	selection.replace(_create_units())
	var places: Array = selection.get_units().map(func(unit: Unit) -> Vector2: return unit.position)
	check(places.has(selection.get_center()), "op een unit: %s" % selection.get_center())


func test_all_troops_are_everyone_but_trucks() -> void:
	var units: Array[Unit] = _create_units()
	units.append(Unit.new(preload("res://data/units/supply_truck.tres"), Vector2.ONE, Vector2.RIGHT))
	check_equal(SelectionInput.find_troops(units).size(), 3, "zonder de vrachtwagen")
