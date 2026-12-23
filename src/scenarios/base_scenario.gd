class_name BaseScenario
extends Scenario
## Twee partijen met een Construction Yard en een beperkt budget. De vijand bouwt
## zelf een basis in het noordoosten en bewaakt de brug en de verre voorraden.

const CONSTRUCTION_YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")
const GERMAN_GUN: BuildingType = preload("res://data/buildings/german_gun.tres")
const GERMAN_YARD: BuildingType = preload("res://data/buildings/german_construction_yard.tres")
const ENEMY_PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const RIFLEMAN: UnitType = preload("res://data/units/rifle_infantry.tres")
const BAZOOKA: UnitType = preload("res://data/units/bazooka_infantry.tres")
const PANZER: UnitType = preload("res://data/units/panzer_iv.tres")
const GERMAN: UnitType = preload("res://data/units/german_infantry.tres")

const START_CREDITS: int = 3500
const YARD_CELL: Vector2i = Vector2i(13, 36)
const ENEMY_YARD_CELL: Vector2i = Vector2i(49, 13)
const GUN_CELLS: Array[Vector2i] = [Vector2i(44, 29), Vector2i(44, 32)]
const PANZER_CELLS: Array[Vector2i] = [Vector2i(47, 30), Vector2i(13, 17), Vector2i(53, 13)]
const GERMAN_CELLS: Array[Vector2i] = [
	Vector2i(45, 28), Vector2i(46, 33), Vector2i(46, 29), Vector2i(11, 18), Vector2i(15, 18),
	Vector2i(18, 15), Vector2i(52, 15), Vector2i(55, 14),
]


func create_obstacles() -> Array[Obstacle]:
	return TestScenario.new().create_obstacles()


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [
		Building.new(CONSTRUCTION_YARD, YARD_CELL),
		Building.new(GERMAN_YARD, ENEMY_YARD_CELL, Entity.Team.ENEMY),
	]
	for cell: Vector2i in GUN_CELLS:
		buildings.append(Building.new(GERMAN_GUN, cell, Entity.Team.ENEMY))
	return buildings


func create_supply_points() -> Array[SupplyPoint]:
	return [
		SupplyPoint.new(Vector2i(6, 46), 15000),
		SupplyPoint.new(Vector2i(15, 14), 12000),
		SupplyPoint.new(Vector2i(53, 10), 15000),
		SupplyPoint.new(Vector2i(46, 48), 12000),
	]


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	for x: int in range(18, 24):
		units.append(Unit.new(RIFLEMAN, Vector2(x, 36), Vector2.RIGHT))
	for x: int in range(19, 21):
		units.append(Unit.new(BAZOOKA, Vector2(x, 35), Vector2.RIGHT))
	for cell: Vector2i in PANZER_CELLS:
		units.append(Unit.new(PANZER, cell, Vector2.LEFT, Entity.Team.ENEMY))
	for cell: Vector2i in GERMAN_CELLS:
		units.append(Unit.new(GERMAN, cell, Vector2.LEFT, Entity.Team.ENEMY))
	return units


func get_start_credits() -> int:
	return START_CREDITS


func get_enemy_profile() -> AiProfile:
	return ENEMY_PROFILE


func get_start_cell() -> Vector2:
	return Vector2(17.0, 38.0)
