class_name UnitType
extends Resource
## Eigenschappen van een unitsoort.

@export var display_name: String = ""
## Eén rij met een frame per kijkrichting, in de volgorde van Facing.
@export var texture: Texture2D
@export var direction_count: int = 8
## Pixel binnen een frame die op de grondpositie van de unit ligt.
@export var anchor: Vector2 = Vector2.ZERO
