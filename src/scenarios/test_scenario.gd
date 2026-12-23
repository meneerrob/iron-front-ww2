class_name TestScenario
extends Scenario
## Vaste opstelling op de testkaart. De eigen units staan rondom obstakels, zodat
## fouten in de dieptesortering opvallen. De vijand bewaakt de brug en de
## doorgang in het noorden.

const HOUSE: ObstacleType = preload("res://data/obstacles/house.tres")
const HEDGE_X: ObstacleType = preload("res://data/obstacles/hedge_x.tres")
const HEDGE_Y: ObstacleType = preload("res://data/obstacles/hedge_y.tres")
const TREES: Array[ObstacleType] = [
	preload("res://data/obstacles/tree_0.tres"),
	preload("res://data/obstacles/tree_1.tres"),
	preload("res://data/obstacles/tree_2.tres"),
	preload("res://data/obstacles/tree_3.tres"),
	preload("res://data/obstacles/tree_4.tres"),
]
const RIFLEMAN: UnitType = preload("res://data/units/rifle_infantry.tres")
const SHERMAN: UnitType = preload("res://data/units/m4_sherman.tres")
const BAZOOKA: UnitType = preload("res://data/units/bazooka_infantry.tres")
const STUART: UnitType = preload("res://data/units/m5_stuart.tres")
const PANZER: UnitType = preload("res://data/units/panzer_iv.tres")
const GERMAN: UnitType = preload("res://data/units/german_infantry.tres")

const HOUSE_CELL: Vector2i = Vector2i(24, 34)
const HEDGE_X_CELL: Vector2i = Vector2i(26, 40)
const HEDGE_Y_CELL: Vector2i = Vector2i(30, 33)
const TREE_CELLS: Array[Vector2i] = [
	Vector2i(29, 27), Vector2i(30, 28), Vector2i(28, 28), Vector2i(20, 38), Vector2i(21, 40),
	Vector2i(45, 27), Vector2i(46, 25), Vector2i(48, 28), Vector2i(8, 12), Vector2i(17, 16),
	Vector2i(30, 8), Vector2i(50, 45), Vector2i(52, 42), Vector2i(12, 54), Vector2i(28, 56),
]

const PANZER_CELLS: Array[Vector2i] = [
	Vector2i(47, 30), Vector2i(47, 33), Vector2i(52, 28), Vector2i(13, 19),
]
const GERMAN_CELLS: Array[Vector2i] = [
	Vector2i(45, 28), Vector2i(45, 29), Vector2i(45, 32), Vector2i(45, 33), Vector2i(46, 27),
	Vector2i(46, 34), Vector2i(50, 20), Vector2i(51, 21), Vector2i(52, 20),
	Vector2i(11, 20), Vector2i(12, 21), Vector2i(10, 19),
]


func create_obstacles() -> Array[Obstacle]:
	var obstacles: Array[Obstacle] = [
		Obstacle.new(HOUSE, HOUSE_CELL),
		Obstacle.new(HEDGE_X, HEDGE_X_CELL),
		Obstacle.new(HEDGE_Y, HEDGE_Y_CELL),
	]
	for i: int in range(TREE_CELLS.size()):
		obstacles.append(Obstacle.new(TREES[i % TREES.size()], TREE_CELLS[i]))
	return obstacles


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	# Infanterie rondom het huis, met de blik naar buiten.
	var house_area: Rect2i = Rect2i(HOUSE_CELL, HOUSE.footprint)
	var house_center: Vector2 = Vector2(HOUSE_CELL) + Vector2(HOUSE.footprint - Vector2i.ONE) * 0.5
	for cell: Vector2i in _cells_around(house_area):
		units.append(Unit.new(RIFLEMAN, cell, Vector2(cell) - house_center))
	# Tanks voor, achter en naast de heggen.
	units.append(Unit.new(SHERMAN, Vector2(27, 39), Vector2(1, 0)))
	units.append(Unit.new(SHERMAN, Vector2(29, 41), Vector2(-1, 0)))
	units.append(Unit.new(SHERMAN, Vector2(31, 40), Vector2(1, 1)))
	units.append(Unit.new(SHERMAN, Vector2(29, 34), Vector2(0, 1)))
	units.append(Unit.new(SHERMAN, Vector2(31, 36), Vector2(0, -1)))
	units.append(Unit.new(SHERMAN, Vector2(29, 28), Vector2(-1, 1)))
	for y: int in range(35, 38):
		units.append(Unit.new(BAZOOKA, Vector2(21, y), Vector2(1, 0)))
	units.append(Unit.new(STUART, Vector2(25, 38), Vector2(1, 0)))
	units.append(Unit.new(STUART, Vector2(23, 38), Vector2(1, 0)))
	# Infanterie achter de heg, naast een tank.
	for x: int in range(28, 31):
		units.append(Unit.new(RIFLEMAN, Vector2(x, 39), Vector2(0, 1)))

	for cell: Vector2i in PANZER_CELLS:
		units.append(Unit.new(PANZER, cell, Vector2(-1, 0), Entity.Team.ENEMY))
	for cell: Vector2i in GERMAN_CELLS:
		units.append(Unit.new(GERMAN, cell, Vector2(-1, 0), Entity.Team.ENEMY))
	return units


static func _cells_around(area: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var outer: Rect2i = area.grow(1)
	for y: int in range(outer.position.y, outer.end.y):
		for x: int in range(outer.position.x, outer.end.x):
			if not area.has_point(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells
