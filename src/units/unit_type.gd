class_name UnitType
extends Resource
## Eigenschappen van een unitsoort.

@export var display_name: String = ""
## Cellen per seconde op terrein met bewegingskosten 1.
@export var speed: float = 2.0
## Eén rij met een frame per kijkrichting, in de volgorde van Facing.
@export var texture: Texture2D
@export var direction_count: int = 8
## Pixel binnen een frame die op de grondpositie van de unit ligt.
@export var anchor: Vector2 = Vector2.ZERO
## Klikbaar gebied ten opzichte van de grondpositie, in pixels.
@export var body_rect: Rect2 = Rect2(-32, -32, 64, 64)
## Straal van de selectiering, in pixels.
@export var ring_radius: float = 32.0
