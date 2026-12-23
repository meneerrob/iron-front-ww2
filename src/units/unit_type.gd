class_name UnitType
extends ProductType
## Eigenschappen van een unitsoort.

## Cellen per seconde op terrein met bewegingskosten 1.
@export var speed: float = 2.0
## Voorraden per rit. Groter dan 0 maakt de unit een vrachtwagen.
@export var cargo_capacity: int = 0

@export_group("Gevecht")
@export var max_health: float = 100.0
@export var armor: WeaponType.Armor = WeaponType.Armor.NONE
@export var weapon: WeaponType
@export var can_fire_while_moving: bool = false
## Graden per seconde. Alleen voor units met een koepel.
@export var turret_speed: float = 180.0

@export_group("Weergave")
## Eén kolom per kijkrichting, in de volgorde van Facing. De eerste rij staat
## stil; eventuele volgende rijen zijn de stappen van het lopen.
@export var texture: Texture2D
@export var direction_count: int = 8
@export var walk_frames: int = 0
## Losse koepel met één rij; leeg voor units zonder koepel.
@export var turret_texture: Texture2D
@export var turret_direction_count: int = 16
## Pixel binnen een frame die op de grondpositie van de unit ligt.
@export var anchor: Vector2 = Vector2.ZERO
## Klikbaar gebied ten opzichte van de grondpositie, in pixels.
@export var body_rect: Rect2 = Rect2(-32, -32, 64, 64)
## Straal van de selectiering, in pixels.
@export var ring_radius: float = 32.0
## Hoogte van de loop boven de grond en afstand tot het midden, in pixels.
@export var muzzle_height: float = 20.0
@export var muzzle_length: float = 16.0


func has_turret() -> bool:
	return turret_texture != null


func is_vehicle() -> bool:
	return armor != WeaponType.Armor.NONE
