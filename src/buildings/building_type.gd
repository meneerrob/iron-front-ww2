class_name BuildingType
extends ProductType
## Eigenschappen van een gebouwsoort.

@export_group("Gebouw")
@export var footprint: Vector2i = Vector2i.ONE
@export var max_health: float = 500.0
## Positief levert stroom, negatief verbruikt.
@export var power: int = 0
## Wat dit gebouw kan produceren.
@export var produces: ProductType.Category = ProductType.Category.NONE
@export var accepts_supplies: bool = false
## Unit die gratis meekomt bij het plaatsen.
@export var free_unit: UnitType
@export var weapon: WeaponType
## Hoogstens zoveel cellen van een eigen gebouw af. Geschut mag verder weg.
@export var build_radius: int = 4

@export_group("Weergave")
@export var texture: Texture2D
## Pixel in de texture die op de achterste hoek van de voetafdruk ligt.
@export var anchor: Vector2 = Vector2.ZERO
@export var shadow_texture: Texture2D
@export var shadow_anchor: Vector2 = Vector2.ZERO
@export var turret_texture: Texture2D
@export var turret_anchor: Vector2 = Vector2.ZERO
## Eind van de loop: afstand tot het midden in cellen en hoogte in pixels.
@export var muzzle: Vector2 = Vector2(0.79, 28.5)
