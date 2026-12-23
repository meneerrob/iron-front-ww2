class_name ObstacleType
extends Resource
## Eigenschappen van een obstakel dat een of meer cellen blokkeert.

@export var display_name: String = ""
@export var footprint: Vector2i = Vector2i.ONE
@export var texture: Texture2D
## Pixel in de texture die op de achterste hoek van de voetafdruk ligt.
@export var anchor: Vector2 = Vector2.ZERO
