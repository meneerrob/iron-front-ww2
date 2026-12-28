class_name BuildingType
extends ProductType
## Eigenschappen van een gebouwsoort.

@export_group("Gebouw")
@export var footprint: Vector2i = Vector2i.ONE
@export var max_health: float = 500.0
## Muren die een schot tegenhouden, zie LineOfFire. Geschut achter zandzakken niet.
@export var blocks_fire: bool = false
## Positief levert stroom, negatief verbruikt.
@export var power: int = 0
## Wat dit gebouw kan produceren.
@export var produces: ProductType.Category = ProductType.Category.NONE
@export var accepts_supplies: bool = false
## Unit die gratis meekomt bij het plaatsen.
@export var free_unit: UnitType
@export var weapon: WeaponType
## Een open post achter zandzakken: kwetsbaarder dan een bunker of een kanon met schild.
@export var is_open_post: bool = false
## Met dit gebouw kan een partij vliegtuigen oproepen.
@export var gives_air_support: bool = false
## Met dit gebouw kan een partij houwitsers laten schieten.
@export var gives_artillery_support: bool = false
## Met dit gebouw herstelt alle infanterie van een partij langzaam.
@export var heals_infantry: bool = false
## Haalt vijandelijke vliegtuigen neer waarvan het doel binnen zoveel cellen ligt.
@export var air_defense_range: float = 0.0
## Een eigen vliegtuig op de grond. Hoe meer er zijn, hoe korter de wachttijd.
@export var is_aircraft: bool = false
## Zoveel mag een partij er hoogstens hebben, wat in aanbouw is meegeteld. Nul is
## onbeperkt.
@export var max_owned: int = 0
## Meldt met genoeg stroom welke aanvallen eraan komen.
@export var detects_attacks: bool = false
## Telt niet als basis, zoals geparkeerde vliegtuigen: een partij is verslagen zonder.
@export var is_bystander: bool = false
## Hoogstens zoveel cellen van een eigen gebouw af. Geschut mag verder weg.
@export var build_radius: int = 4
## Uit bij de Construction Yard, zodat je nooit per ongeluk je basis kwijtraakt.
@export var can_be_sold: bool = true
## Uit voor wat heel moet blijven: niemand mikt erop en schade doet niets.
@export var can_be_destroyed: bool = true

@export_group("Weergave")
@export var texture: Texture2D
## Dezelfde afbeelding met ingestort dak, uit tools/art/damage.py. Mag leeg zijn.
@export var damaged_texture: Texture2D
## Wat er na verwoesting op de grond blijft liggen. Mag leeg zijn.
@export var wreck_texture: Texture2D
@export var wreck_anchor: Vector2 = Vector2.ZERO
## Pixel in de texture die op de achterste hoek van de voetafdruk ligt.
@export var anchor: Vector2 = Vector2.ZERO
@export var shadow_texture: Texture2D
@export var shadow_anchor: Vector2 = Vector2.ZERO
@export var turret_texture: Texture2D
@export var turret_anchor: Vector2 = Vector2.ZERO
## Schoorstenen waar rook uit komt: pixels vanaf de achterste hoek.
@export var smoke_points: PackedVector2Array = PackedVector2Array()
@export var smoke_size: float = 0.7
## Bewegend deel, zoals een vlag of een kraan. Mag leeg zijn.
@export var motion_texture: Texture2D
@export var motion_frames: int = 16
@export var motion_speed: float = 14.0
@export var motion_is_swinging: bool = false
## Draaipunt in een frame, en waar dat ligt vanaf de achterste hoek.
@export var motion_anchor: Vector2 = Vector2.ZERO
@export var motion_position: Vector2 = Vector2.ZERO

@export_group("Leven")
## Licht van ramen en lampen op zwart, even groot als texture op enkele grootte.
@export var lights_texture: Texture2D
## Waar tijdens de productie gelast wordt: cel vanaf de achterste hoek en hoogte in pixels.
@export var weld_point: Vector3 = Vector3.ZERO
## Poort waardoor het laswerk te zien is: twee overstaande hoeken, in dezelfde maten.
@export var weld_door_from: Vector3 = Vector3.ZERO
@export var weld_door_to: Vector3 = Vector3.ZERO

@export_group("Aankleding")
## Het erf: een extra rij cellen aan de voorkant die bij het gebouw hoort. Per cel in de
## breedte een frame van BaseDressing. Leeg betekent geen erf, zoals bij geschut.
@export var yard: PackedInt32Array = PackedInt32Array()
## Bandensporen voor de poort.
@export var has_ruts: bool = false

@export_group("Geschut")
## Eind van de loop: afstand tot het midden in cellen en hoogte in pixels.
@export var muzzle: Vector2 = Vector2(0.79, 28.5)
## Draaipunt van het zoeklicht: cel vanaf de achterste hoek en hoogte in pixels. Nul is geen
## zoeklicht.
@export var lamp: Vector3 = Vector3.ZERO


## Geschut en wat alleen op de kaart staat, tellen niet als basis.
func is_base() -> bool:
	return weapon == null and air_defense_range <= 0.0 and not is_bystander


func has_yard() -> bool:
	return not yard.is_empty()


## De grond die het gebouw inneemt, met het erf erbij.
func get_size() -> Vector2i:
	return footprint + (Vector2i.DOWN if has_yard() else Vector2i.ZERO)
