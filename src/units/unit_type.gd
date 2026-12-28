class_name UnitType
extends ProductType
## Eigenschappen van een unitsoort.

## Cellen per seconde op terrein met bewegingskosten 1.
@export var speed: float = 2.0
## Voorraden per rit. Groter dan 0 maakt de unit een vrachtwagen.
@export var cargo_capacity: int = 0
## Plaatsen voor infanterie. Groter dan 0 maakt de unit een transport.
@export var seats: int = 0
## Conditie per seconde die deze unit bij gewonde soldaten herstelt.
@export var heal_rate: float = 0.0
## Conditie per seconde die deze unit bij beschadigde voertuigen herstelt.
@export var repair_rate: float = 0.0
## Op deze afstand ontdekt de unit een hinderlaag.
@export var sight: float = 4.5

@export_group("Gevecht")
@export var max_health: float = 100.0
@export var armor: WeaponType.Armor = WeaponType.Armor.NONE
@export var weapon: WeaponType
## Of kanonnen en raketten van opzij en van achteren meer schade doen, zie FlankArmor.
@export var has_weak_flanks: bool = false
## Of deze soldaat vanuit een huis verder schiet. Een sniper schiet al ver.
@export var gains_reach_indoors: bool = true
@export var can_fire_while_moving: bool = false
## Graden per seconde waarmee een koepel richt, of een heel voertuig zonder koepel.
@export var turret_speed: float = 180.0

@export_group("Weergave")
## Sprite sheet met acht kolommen (Art.COLUMNS). Elke houding heeft een frame per
## kijkrichting, in de volgorde van Facing. De eerste houding staat stil; daarna
## volgen de looppassen.
@export var texture: Texture2D
@export var direction_count: int = 8
@export var walk_frames: int = 0
## Na de looppassen volgen een richtende en een gevallen houding.
@export var has_combat_poses: bool = false
## Houdingen van een houwitser op rupsbanden: loop omlaag, half omhoog, omhoog en de
## terugslag. Nul voor alle andere units.
@export var gun_poses: int = 0
## Losse koepel; leeg voor units zonder koepel.
@export var turret_texture: Texture2D
@export var turret_direction_count: int = 32
@export var turret_anchor: Vector2 = Vector2.ZERO
## Uitgebrand voertuig, zie Wreck. Leeg voor infanterie.
@export var wreck_texture: Texture2D
## Pixel binnen een frame die op de grondpositie van de unit ligt.
@export var anchor: Vector2 = Vector2.ZERO
## Klikbaar gebied ten opzichte van de grondpositie, in pixels.
@export var body_rect: Rect2 = Rect2(-32, -32, 64, 64)
## Straal van de selectiering, in pixels.
@export var ring_radius: float = 32.0
## Hoogte van de loop boven de grond, in pixels.
@export var muzzle_height: float = 20.0
## Afstand van het midden tot het eind van de loop, in cellen.
@export var muzzle_length: float = 0.3
## Breedte van het spoor dat voertuigen achterlaten, in cellen.
@export var track_width: float = 0.45


func has_turret() -> bool:
	return turret_texture != null


## Hospikken en engineers: zonder wapen, maar ze rukken wel mee op.
func is_helper() -> bool:
	return heal_rate > 0.0 or repair_rate > 0.0


func is_vehicle() -> bool:
	return armor != WeaponType.Armor.NONE
