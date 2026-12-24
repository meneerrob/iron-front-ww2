extends "res://tests/test_case.gd"

const FOOTPRINTS: Array[Vector2i] = [
	Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3),
	Vector2i(5, 1), Vector2i(1, 5), Vector2i(4, 3),
]
## Halve breedte van de breedste unit, in schermpixels.
const UNIT_HALF_WIDTH: float = 60.0


func test_strips_cover_the_footprint() -> void:
	for footprint: Vector2i in FOOTPRINTS:
		var last: int = DepthStrips.count(footprint) - 1
		var left: float = DepthStrips.left_edge(footprint, 0)
		var right: float = DepthStrips.left_edge(footprint, last) + 64.0
		check_equal(left, -footprint.y * 64.0, "linkerkant van %s" % footprint)
		check_equal(right, footprint.x * 64.0, "rechterkant van %s" % footprint)


## Loopt alle cellen rond elke voetafdruk langs en vergelijkt met de werkelijke
## ligging: een unit is achter als hij links- of rechtsachter het object staat.
func test_units_around_an_object_sort_correctly() -> void:
	var compared: int = 0
	for footprint: Vector2i in FOOTPRINTS:
		for y: int in range(-3, footprint.y + 3):
			for x: int in range(-3, footprint.x + 3):
				var cell: Vector2i = Vector2i(x, y)
				if Rect2i(Vector2i.ZERO, footprint).has_point(cell):
					continue
				var is_behind: bool = x < 0 or y < 0
				# Positie ten opzichte van de achterste hoek van de voetafdruk.
				var unit: Vector2 = IsoMath.cell_to_screen(Vector2(cell) + Vector2(0.5, 0.5))
				for strip: int in range(DepthStrips.count(footprint)):
					var left: float = DepthStrips.left_edge(footprint, strip)
					if unit.x + UNIT_HALF_WIDTH <= left or unit.x - UNIT_HALF_WIDTH >= left + 64.0:
						continue
					compared += 1
					var drawn_behind: bool = unit.y < DepthStrips.sort_y(footprint, strip)
					check(
						drawn_behind == is_behind,
						"voetafdruk %s, unit op %s, strook %d" % [footprint, cell, strip]
					)
	check(compared > 200, "te weinig situaties vergeleken: %d" % compared)


func test_obstacle_strips_rebuild_the_whole_picture() -> void:
	for obstacle: Obstacle in TestScenario.new().create_obstacles():
		var type: ObstacleType = obstacle.type
		var view: Node2D = Node2D.new()
		StripSprites.add_to(view, type.texture, type.anchor, type.footprint)
		var next_left: float = 0.0
		for child: Node in view.get_children():
			var strip: Sprite2D = child as Sprite2D
			if not strip.region_enabled:
				# Een obstakel van één cel is één sprite.
				strip.region_rect.size = type.texture.get_size()
			check_equal(strip.region_rect.position.x, next_left, "%s: naad" % obstacle.type.display_name)
			next_left = strip.region_rect.end.x
			# Elke pixel moet op dezelfde plek uitkomen als zonder stroken.
			var drawn_at: Vector2 = strip.position + strip.offset * strip.scale
			var expected: Vector2 = strip.region_rect.position * strip.scale - type.anchor
			check(drawn_at.is_equal_approx(expected), "%s verschoven" % obstacle.type.display_name)
		check_equal(next_left, obstacle.type.texture.get_size().x, "volledige breedte")
		view.free()
