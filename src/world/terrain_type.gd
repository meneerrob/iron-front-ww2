class_name TerrainType
extends Resource
## Eigenschappen van één terreinsoort.

@export var display_name: String = ""
@export var walkable: bool = true
## Minimaal 1.0, omdat pathfinding anders niet altijd de kortste route vindt.
@export_range(1.0, 10.0, 0.1) var movement_cost: float = 1.0
## Rij in de terreinatlas; de kolommen zijn varianten van dezelfde soort.
@export var atlas_row: int = 0
@export var variant_count: int = 1
