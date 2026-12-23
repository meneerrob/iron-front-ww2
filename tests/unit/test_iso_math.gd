extends "res://tests/test_case.gd"


func test_known_positions() -> void:
	check_equal(IsoMath.cell_to_screen(Vector2(0, 0)), Vector2(0, 0), "cel (0, 0)")
	check_equal(IsoMath.cell_to_screen(Vector2(1, 0)), Vector2(64, 32), "cel (1, 0)")
	check_equal(IsoMath.cell_to_screen(Vector2(0, 1)), Vector2(-64, 32), "cel (0, 1)")
	check_equal(IsoMath.cell_to_screen(Vector2(3, 5)), Vector2(-128, 256), "cel (3, 5)")


func test_fractional_positions_survive_round_trip() -> void:
	for cell: Vector2 in [Vector2(0.25, 7.5), Vector2(-3.75, 12.1), Vector2(63.9, 0.4)]:
		var result: Vector2 = IsoMath.screen_to_cell(IsoMath.cell_to_screen(cell))
		check(result.is_equal_approx(cell), "heen en terug: %s werd %s" % [cell, result])


func test_every_point_inside_a_cell_maps_to_that_cell() -> void:
	# Net binnen elk hoekpunt van de ruit, ook voor cellen buiten de kaart.
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(-2, -5), Vector2i(63, 63), Vector2i(17, 40)]:
		var center: Vector2 = IsoMath.cell_to_screen(cell)
		check_equal(IsoMath.screen_to_cell_id(center), cell, "midden")
		for corner: Vector2 in IsoMath.cell_outline():
			check_equal(IsoMath.screen_to_cell_id(center + corner * 0.98), cell, "binnen de hoek")


func test_points_past_an_edge_map_to_the_neighbour() -> void:
	# Het midden van een rand ligt op een kwart van de tegelmaat.
	check_equal(IsoMath.screen_to_cell_id(Vector2(33, 17)), Vector2i(1, 0), "rechtsonder")
	check_equal(IsoMath.screen_to_cell_id(Vector2(-33, 17)), Vector2i(0, 1), "linksonder")
	check_equal(IsoMath.screen_to_cell_id(Vector2(-33, -17)), Vector2i(-1, 0), "linksboven")
	check_equal(IsoMath.screen_to_cell_id(Vector2(33, -17)), Vector2i(0, -1), "rechtsboven")
