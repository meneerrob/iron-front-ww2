class_name TerrainType
extends Resource
## Eigenschappen van één terreinsoort.

@export var display_name: String = ""
@export var walkable: bool = true
## Minimaal 1.0, omdat pathfinding anders niet altijd de kortste route vindt.
@export_range(1.0, 10.0, 0.1) var movement_cost: float = 1.0
## Kosten voor wielen en rupsbanden, en voor tanks. Bij 0 zijn ze gelijk aan movement_cost.
@export_range(0.0, 10.0, 0.1) var vehicle_cost: float = 0.0
@export_range(0.0, 10.0, 0.1) var tank_cost: float = 0.0
## Infanterie heeft hier dekking, net als in een bos.
@export var gives_cover: bool = false
## Of er gebouwen op mogen staan.
@export var buildable: bool = true


func get_cost(is_on_foot: bool = true, is_tank: bool = false) -> float:
	if is_tank and tank_cost > 0.0:
		return tank_cost
	return vehicle_cost if not is_on_foot and vehicle_cost > 0.0 else movement_cost
