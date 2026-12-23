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


func _expect(condition: bool, message: String) -> void:
	print("  %s %s" % ["ok     " if condition else "GEFAALD", message])
	if not condition:
		_failures += 1
