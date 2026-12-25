extends "res://tests/test_case.gd"
## Lage mist tussen de bomen.


func test_every_row_of_the_map_has_a_band() -> void:
	var layer: Node2D = Node2D.new()
	var mist: GroundMist = _create(layer)
	check_equal(layer.get_child_count(), 49, "rijen op een kaart van 30 bij 20")
	var middle: MistBand = layer.get_child(24)
	check_equal(middle.get_width(), 20 * 128.0, "middelste rij is het breedst")
	check_equal((layer.get_child(0) as MistBand).get_width(), 128.0, "hoek is één cel breed")
	check_equal(middle.position.y, 24.5 * 32.0, "sorteert net voor zijn rij")
	mist.free()
	layer.free()


func test_lights_fade_and_stay_limited() -> void:
	var layer: Node2D = Node2D.new()
	var mist: GroundMist = _create(layer)
	for i: int in range(20):
		mist.add_light(Vector2(i, 0), 100.0, 0.5, 0.5)
	check_equal(mist.get_light_count(), GroundMist.MAX_LIGHTS, "niet meer dan de shader aankan")
	mist.advance(0.4)
	check_equal(mist.get_light_count(), GroundMist.MAX_LIGHTS, "gloeien nog na")
	mist.advance(1.0)
	check_equal(mist.get_light_count(), 0, "allemaal gedoofd")
	mist.free()
	layer.free()


func test_only_the_forest_has_ground_mist() -> void:
	check(ForestScenario.new().get_mood().ground_mist > 0.0, "bos")
	check_equal(StationScenario.new().get_mood().ground_mist, 0.0, "station")


func _create(layer: Node2D) -> GroundMist:
	var mist: GroundMist = GroundMist.new()
	mist.setup(Vector2i(30, 20), ForestScenario.new().get_mood(), layer)
	return mist
