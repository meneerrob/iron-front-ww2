extends "res://tests/test_case.gd"

const MAP_SIZE: Vector2i = Vector2i(64, 64)
const VIEW: Vector2 = Vector2(1920, 1080)


func test_position_on_the_map_is_unchanged() -> void:
	var point: Vector2 = IsoMath.cell_to_screen(Vector2(20.5, 40.25))
	check(CameraMath.clamp_to_map(point, MAP_SIZE).is_equal_approx(point), "punt op de kaart")


func test_position_outside_the_map_moves_to_the_edge() -> void:
	for point: Vector2 in [Vector2(-9000, 2016), Vector2(9000, 0), Vector2(0, 9000), Vector2(0, -500)]:
		var cell: Vector2 = IsoMath.screen_to_cell(CameraMath.clamp_to_map(point, MAP_SIZE))
		var inside: bool = cell.x > -0.01 and cell.y > -0.01 and cell.x < 63.01 and cell.y < 63.01
		check(inside, "%s wordt cel %s" % [point, cell])


func test_edge_direction() -> void:
	check_equal(CameraMath.edge_direction(VIEW / 2, VIEW, 16), Vector2.ZERO, "midden")
	check_equal(CameraMath.edge_direction(Vector2(0, 500), VIEW, 16), Vector2.LEFT, "links")
	check_equal(CameraMath.edge_direction(Vector2(1919, 500), VIEW, 16), Vector2.RIGHT, "rechts")
	check_equal(CameraMath.edge_direction(Vector2(900, 0), VIEW, 16), Vector2.UP, "boven")
	check_equal(CameraMath.edge_direction(Vector2(1919, 1079), VIEW, 16), Vector2.ONE, "hoek")


func test_zoom_keeps_the_point_under_the_mouse() -> void:
	var camera: Vector2 = Vector2(300, 700)
	var offset: Vector2 = Vector2(-450, 220)
	var before: Vector2 = camera + offset / 0.8
	var moved: Vector2 = CameraMath.zoom_around(camera, offset, 0.8, 1.3)
	check((moved + offset / 1.3).is_equal_approx(before), "punt onder de muis verschuift")


func test_smoothing_does_not_depend_on_frame_rate() -> void:
	var one_step: float = lerpf(0.0, 1.0, CameraMath.smoothing_weight(14.0, 1.0 / 30.0))
	var two_steps: float = 0.0
	for i: int in range(2):
		two_steps = lerpf(two_steps, 1.0, CameraMath.smoothing_weight(14.0, 1.0 / 60.0))
	check(is_equal_approx(one_step, two_steps), "30 en 60 FPS verschillen")


func test_keys_are_bound() -> void:
	var expected: Dictionary[Key, StringName] = {
		KEY_W: &"camera_up", KEY_A: &"camera_left", KEY_S: &"camera_down", KEY_D: &"camera_right",
		KEY_UP: &"camera_up", KEY_LEFT: &"camera_left",
		KEY_DOWN: &"camera_down", KEY_RIGHT: &"camera_right",
	}
	for key: Key in expected:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.pressed = true
		var bound: bool = InputMap.has_action(expected[key]) and event.is_action(expected[key])
		check(bound, "%s hoort bij %s" % [OS.get_keycode_string(key), expected[key]])


func test_clouds_only_show_when_zoomed_out() -> void:
	check_equal(CameraMath.cloud_height(0.8, 0.35), 0.0, "gewone zoom is helder")
	check_equal(CameraMath.cloud_height(0.35, 0.35), 1.0, "helemaal uitgezoomd")
	var halfway: float = CameraMath.cloud_height(0.42, 0.35)
	check(halfway > 0.0 and halfway < 1.0, "vloeiende overgang")
