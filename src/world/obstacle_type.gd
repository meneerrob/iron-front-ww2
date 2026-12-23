class_name ObstacleType
extends Resource
## Eigenschappen van een obstakel of landschapselement.

@export var display_name: String = ""
@export var footprint: Vector2i = Vector2i.ONE
@export var texture: Texture2D
## Plek in de texture die op de achterste hoek van de voetafdruk ligt.
@export var anchor: Vector2 = Vector2.ZERO
@export var shadow_texture: Texture2D
@export var shadow_anchor: Vector2 = Vector2.ZERO
## Ligt plat op de grond, zoals een brug: units lopen er altijd overheen.
@export var is_flat: bool = false
