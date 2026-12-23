extends SceneTree
## Speelt een vast scenario in de echte game en controleert de uitkomst.
## Draait in GitHub Actions op een virtueel scherm.

const VisualScenario := preload("res://tests/visual/visual_scenario.gd")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: VisualScenario = VisualScenario.new(self)
	await game.start()
	await _selection(game)
	await _movement(game)
	await _combat(game)
	await _stress(game)
	if _failures == 0:
		print("BEELD GESLAAGD")
	quit(0 if _failures == 0 else 1)


func _selection(game: VisualScenario) -> void:
	var selection: Selection = game.main.selection
	await game.screenshot("01-start")

	# De tank op (31, 40): klik op de romp.
	var tank: Vector2 = game.view_of(Vector2(31, 40)) + Vector2(0, -12)
	await game.click(tank)
	_expect(selection.get_units().size() == 1, "klik selecteert één unit")
	await game.key(KEY_2, true)
	await game.screenshot("02-klik")

	await game.double_click(tank)
	_expect(selection.get_units().size() == 6, "dubbelklik selecteert alle tanks in beeld")
	await game.screenshot("03-dubbelklik")

	var from: Vector2 = game.view_of(Vector2(20, 34))
	var to: Vector2 = game.view_of(Vector2(30, 36))
	await game.drag_start(from, to)
	await game.screenshot("04-sleepkader")
	await game.drag_end(to)
	var boxed: int = selection.get_units().size()
	_expect(boxed > 3, "sleepkader selecteert meerdere units: %d" % boxed)
	await game.screenshot("05-na-slepen")

	await game.click(tank, MOUSE_BUTTON_LEFT, true)
	_expect(selection.get_units().size() == boxed + 1, "Shift voegt toe")
	await game.click(tank, MOUSE_BUTTON_LEFT, true)
	_expect(selection.get_units().size() == boxed, "Shift haalt weer weg")

	await game.key(KEY_2)
	_expect(selection.get_units().size() == 1, "cijfertoets roept de groep op")
	await game.click(game.view_of(Vector2(38, 28)))
	_expect(selection.is_empty(), "klik op lege grond maakt leeg")


func _movement(game: VisualScenario) -> void:
	var from: Vector2 = game.view_of(Vector2(20, 34))
	var to: Vector2 = game.view_of(Vector2(30, 36))
	await game.drag_start(from, to)
	await game.drag_end(to)
	var units: Array[Unit] = game.main.selection.get_units()
	var goal: Vector2i = Vector2i(36, 26)
	await game.click(game.view_of(goal), MOUSE_BUTTON_RIGHT)
	await game.wait(2.5)
	await game.screenshot("06-onderweg")
	for i: int in range(40):
		if game.main.simulation.is_everyone_idle():
			break
		await game.wait(0.5)
	_expect(game.main.simulation.is_everyone_idle(), "iedereen is aangekomen")
	var farthest: float = 0.0
	for unit: Unit in units:
		farthest = maxf(farthest, unit.position.distance_to(goal))
	_expect(farthest < 6.0, "groep staat bij het doel, verste op %.1f cellen" % farthest)
	await game.screenshot("07-aangekomen")


func _combat(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	await game.double_click(game.view_of(Vector2(31, 40)) + Vector2(0, -12))
	var enemy: Unit = null
	for unit: Unit in simulation.get_team_units(Unit.Team.ENEMY):
		if unit.get_cell() == Vector2i(47, 30):
			enemy = unit
	await game.click(game.view_of(enemy.position) + Vector2(0, -12), MOUSE_BUTTON_RIGHT)
	var attackers: Array[Unit] = game.main.selection.get_units()
	_expect(attackers[0].combat.target == enemy, "rechtsklik op een vijand geeft een aanvalsbevel")
	for i: int in range(60):
		await game.wait(0.5)
		if i == 14 or i == 20:
			await game.screenshot("08-gevecht-%d" % i)
		if enemy.combat.is_dead():
			break
	_expect(enemy.combat.is_dead(), "doelwit is vernietigd")
	_expect(not simulation.units.has(enemy), "vernietigde unit is van het veld")
	await game.screenshot("09-na-gevecht")


func _stress(game: VisualScenario) -> void:
	await game.key(KEY_P)
	var count: int = game.main.simulation.units.size()
	_expect(count >= 100, "prestatietest heeft 100 units: %d" % count)
	await game.wait(6.0)
	await game.screenshot("10-prestatietest")
	var moving: int = 0
	for unit: Unit in game.main.simulation.units:
		moving += 1 if unit.movement.is_stepping else 0
	_expect(moving > 50, "units zijn onderweg: %d" % moving)


func _expect(condition: bool, message: String) -> void:
	print("  %s %s" % ["ok     " if condition else "GEFAALD", message])
	if not condition:
		_failures += 1
