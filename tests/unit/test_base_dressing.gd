extends "res://tests/test_case.gd"
## Het erf hoort bij het gebouw: de grond is bezet, en bandensporen liggen op vrije grond.

const BUILDINGS: String = "res://data/buildings/"
const CATALOG: TerrainCatalog = preload("res://data/terrain/terrain_catalog.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const TURRET: BuildingType = preload("res://data/buildings/gun_turret.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const AT: Vector2i = Vector2i(8, 8)


func test_yard_is_part_of_the_building() -> void:
	var simulation: Simulation = _create_simulation()
	var barracks: Building = Building.new(BARRACKS, AT)
	check(simulation.add_building(barracks), "kazerne past")
	var yard: Vector2i = AT + Vector2i(1, BARRACKS.footprint.y)
	check_equal(simulation.map.get_occupant(yard), barracks, "erf is bezet")
	check(simulation.map.is_walkable(yard + Vector2i.DOWN), "vlak voor het hek kun je lopen")
	check(not simulation.can_place(PLAYER, BARRACKS, yard), "niet bouwen op een erf")
	check(
		simulation.can_place(PLAYER, BARRACKS, AT + Vector2i(BARRACKS.footprint.x, 0)),
		"gebouwen mogen tegen elkaar"
	)


func test_building_itself_stays_in_place() -> void:
	var barracks: Building = Building.new(BARRACKS, AT)
	check_equal(barracks.position, Vector2(8.5, 8.5), "het midden verschuift niet")
	check_equal(Building.new(TURRET, AT).get_area().size, Vector2i.ONE, "geschut heeft geen erf")


func test_yard_fits_the_width() -> void:
	for file: String in DirAccess.get_files_at(BUILDINGS):
		var type: BuildingType = load(BUILDINGS + file.trim_suffix(".remap"))
		if not type.has_yard():
			continue
		check_equal(type.yard.size(), type.footprint.x, "één vak per cel: %s" % file)
		check(BaseDressing.FLOOR_WIDTHS.has(type.footprint.x), "er is grond voor %s" % file)
		for frame: int in type.yard:
			check(frame < BaseDressing.FRAME_COUNT, "bestaand frame")


func test_both_sides_get_the_same() -> void:
	for file: String in DirAccess.get_files_at(BUILDINGS):
		var path: String = BUILDINGS + file.trim_suffix(".remap")
		var other: String = BUILDINGS + "german_" + path.get_file()
		if ResourceLoader.exists(other):
			check_equal(load(path).get("yard"), load(other).get("yard"), path)


func test_ruts_stay_on_free_ground() -> void:
	var map: MapData = MapData.new(Vector2i(24, 24), CATALOG)
	var gate: Vector2i = AT + Vector2i(FACTORY.footprint.x, 1)
	map.fill_terrain(Rect2i(gate + Vector2i(1, 0), Vector2i.ONE), TerrainCatalog.Id.WATER)
	check_equal(BaseDressing.plan_ruts(map, FACTORY, AT), [gate] as Array[Vector2i], "tot het water")
	check(BaseDressing.plan_ruts(map, FACTORY, Vector2i(21, 21)).is_empty(), "niet buiten de kaart")


func test_dressing_comes_and_goes() -> void:
	var map: MapData = MapData.new(Vector2i(24, 24), CATALOG)
	var ground: Node2D = Node2D.new()
	var dressing: BaseDressing = BaseDressing.new()
	dressing.setup(map, ground)
	var factory: Building = Building.new(FACTORY, AT)
	dressing.add(factory, false)
	check(dressing.count_yard(factory) > FACTORY.footprint.x, "spullen en hek op het erf")
	var gate: Vector2i = AT + Vector2i(FACTORY.footprint.x, 1)
	check(dressing.has_rut(gate), "sporen voor de poort")
	map.occupy(Rect2i(gate, Vector2i.ONE), RefCounted.new())
	dressing.update()
	check(not dressing.has_rut(gate), "sporen verdwijnen waar gebouwd wordt")
	dressing.remove(factory)
	check_equal(dressing.count_yard(factory), 0, "alles weg met het gebouw")
	var old: Building = Building.new(BARRACKS, AT)
	old.has_yard = false
	dressing.add(old, false)
	check_equal(dressing.count_yard(old), 0, "geen spullen zonder erf")
	dressing.free()
	ground.free()


func _create_simulation() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(24, 24), CATALOG))
