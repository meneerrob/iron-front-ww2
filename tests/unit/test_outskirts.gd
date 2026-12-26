extends "res://tests/test_case.gd"

const SIZE: Vector2i = Vector2i(60, 50)


func test_the_edge_is_mirrored() -> void:
	var cells: Array[Vector2i] = Outskirts.get_reflections(Rect2i(2, 25, 1, 1), SIZE)
	check_equal(cells, [Vector2i(-3, 25)] as Array[Vector2i], "links")
	cells = Outskirts.get_reflections(Rect2i(30, 8, 2, 3), SIZE)
	check_equal(cells, [Vector2i(30, -11)] as Array[Vector2i], "alleen boven, met de juiste maat")


func test_reflections_stay_off_the_map() -> void:
	var misplaced: Array[Vector2i] = []
	var map: Rect2i = Rect2i(Vector2i.ZERO, SIZE)
	for cell: Vector2i in MapData.cells_in(map):
		for copy: Vector2i in Outskirts.get_reflections(Rect2i(cell, Vector2i.ONE), SIZE):
			if map.has_point(copy):
				misplaced.append(copy)
	check_equal(misplaced.size(), 0, "spiegelbeelden op de kaart")


func test_scenery_fades_into_the_haze() -> void:
	check_equal(Outskirts.get_visibility(Rect2i(-1, 5, 1, 1), SIZE), 1.0, "vlak bij de rand")
	check_equal(Outskirts.get_visibility(Rect2i(-20, 5, 1, 1), SIZE), 0.0, "ver weg")
