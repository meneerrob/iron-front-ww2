class_name CountryScenario
extends Scenario
## Gevecht op een kaart uit data/maps: twee basissen, met Duitse wachtposten bij
## bruggen en voorraden.

const YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")
const GERMAN_YARD: BuildingType = preload("res://data/buildings/german_construction_yard.tres")
const GERMAN_GUN: BuildingType = preload("res://data/buildings/german_gun.tres")
const GERMAN_POST: BuildingType = preload("res://data/buildings/german_mg_post.tres")
const RIFLEMAN: UnitType = preload("res://data/units/rifle_infantry.tres")
const BAZOOKA: UnitType = preload("res://data/units/bazooka_infantry.tres")
const SHERMAN: UnitType = preload("res://data/units/m4_sherman.tres")
const STUART: UnitType = preload("res://data/units/m5_stuart.tres")
const PANZER: UnitType = preload("res://data/units/panzer_iv.tres")
const LUCHS: UnitType = preload("res://data/units/panzer_ii_luchs.tres")
const ROCKET: UnitType = preload("res://data/units/german_rocket.tres")
const SCOUT: UnitType = preload("res://data/units/sdkfz_222.tres")
const GERMAN: UnitType = preload("res://data/units/german_infantry.tres")
const START_CREDITS: int = 4000

var layout: MapLayout = MapLayout.new(get_map_path())


## Subklassen geven hier hun eigen kaart.
func get_map_path() -> String:
	return "res://data/maps/farmland.json"


func get_map_hash() -> String:
	return layout.get_hash()


func create_map(catalog: TerrainCatalog) -> MapData:
	return layout.create_map(catalog)


func get_paint() -> Array[Texture2D]:
	return layout.get_paint()


func has_calm_water() -> bool:
	return layout.has_calm_water()


func create_scenery() -> Array[Obstacle]:
	return layout.create_scenery()


func create_obstacles() -> Array[Obstacle]:
	return layout.create_obstacles()


func create_supply_points() -> Array[SupplyPoint]:
	return layout.create_supply_points()


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [
		Building.new(YARD, layout.get_yard("player")),
		Building.new(GERMAN_YARD, layout.get_yard("enemy"), Entity.Team.ENEMY),
	]
	for cell: Vector2i in layout.get_cells("enemy", "guns"):
		buildings.append(Building.new(GERMAN_GUN, cell, Entity.Team.ENEMY))
	for cell: Vector2i in layout.get_cells("enemy", "posts"):
		buildings.append(Building.new(GERMAN_POST, cell, Entity.Team.ENEMY))
	return buildings


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	_add_units(units, "player", "riflemen", RIFLEMAN)
	_add_units(units, "player", "bazookas", BAZOOKA)
	_add_units(units, "player", "shermans", get_start_tank())
	_add_units(units, "enemy", "panzers", PANZER)
	_add_units(units, "enemy", "scouts", SCOUT)
	_add_units(units, "enemy", "soldiers", GERMAN)
	return units


## De tanks waarmee de speler begint, als de kaart die heeft.
func get_start_tank() -> UnitType:
	return SHERMAN


func get_start_credits() -> int:
	return START_CREDITS


func get_start_cell() -> Vector2:
	return Vector2(layout.get_yard("player")) + Vector2(4.0, 2.0)


func _add_units(units: Array[Unit], side: String, group: String, type: UnitType) -> void:
	var team: Entity.Team = Entity.Team.PLAYER if side == "player" else Entity.Team.ENEMY
	var facing: Vector2 = Vector2.RIGHT if side == "player" else Vector2.LEFT
	for cell: Vector2i in layout.get_cells(side, group):
		units.append(Unit.new(type, cell, facing, team))


func count_held_houses() -> int:
	return Difficulty.HELD_HOUSES[difficulty]
