class_name ObstacleType
extends Resource
## Eigenschappen van een obstakel of landschapselement.

## Wat een gebouw doet voor de partij die het verovert, zie CaptureSystem.
enum Service { NONE, HARBOUR, HOSPITAL, GARAGE }

const LOOK_SPREAD: int = 61

@export var display_name: String = ""
@export var footprint: Vector2i = Vector2i.ONE
@export var texture: Texture2D
## Dezelfde afbeelding met ingestort dak, uit tools/art/damage.py. Mag leeg zijn.
@export var damaged_texture: Texture2D
## Plek in de texture die op de achterste hoek van de voetafdruk ligt.
@export var anchor: Vector2 = Vector2.ZERO
@export var shadow_texture: Texture2D
@export var shadow_anchor: Vector2 = Vector2.ZERO
## Andere afbeeldingen voor afwisseling, met elk een schaduw op dezelfde plek in
## variant_shadows. De cel bepaalt welke het wordt, dus een kaart ziet er altijd gelijk uit.
@export var variants: Array[Texture2D] = []
@export var variant_shadows: Array[Texture2D] = []
## Uitslag van de top in de wind, in pixels van de afbeelding.
@export var sway: float = 0.0
## Ligt plat op de grond, zoals een brug: units lopen er altijd overheen.
@export var is_flat: bool = false
## Bomen: infanterie loopt ertussendoor en heeft er dekking, voertuigen niet.
@export var is_forest: bool = false
## Voertuigen rijden erdoorheen en maken het daarbij kapot, zoals een hek.
@export var is_crushable: bool = false
## Muren en rotsheuvels die een schot tegenhouden, zie LineOfFire. Lage dingen zoals een hek of een heg niet.
@export var blocks_fire: bool = false
## Valt zo op dat er buiten de kaart geen spiegelbeeld van hoort, zoals een kasteelmuur.
@export var is_landmark: bool = false
## Er staat een lichtbundel op die langs de lucht zwaait.
@export var has_searchlight: bool = false
## Licht van ramen en lampen op zwart, even groot als texture op enkele grootte.
@export var lights_texture: Texture2D
## Voor grillige vormen, zoals een heuvel: per strook de hoogte op het scherm
## waarop hij sorteert. Leeg betekent dat de hele voetafdruk meetelt.
@export var strip_depths: PackedFloat32Array = PackedFloat32Array()

@export_group("Schade")
## Bij 0 is het obstakel onverwoestbaar.
@export var max_health: float = 0.0
## Zoveel soldaten kunnen dit bezetten. Bij 0 kan niemand naar binnen.
@export var garrison_size: int = 0
## Gaat met een zware klap de lucht in, zoals een wagon met granaten. Alleen beeld.
@export var is_explosive: bool = false
## Ontploft bij het instorten en raakt dan iedereen eromheen, zoals een gashouder. Mag leeg zijn.
@export var blast: WeaponType
@export var service: Service = Service.NONE
## Puin dat achterblijft en waar units overheen kunnen. Mag leeg zijn.
@export var rubble_texture: Texture2D
@export var rubble_anchor: Vector2 = Vector2.ZERO

@export_group("Draaiend deel")
## Plat vooraanzicht van een rad dat in het vlak langs y draait.
@export var rotor_texture: Texture2D
## As in cellen vanaf de achterste hoek, met de hoogte als z.
@export var rotor_hub: Vector3 = Vector3.ZERO
## Halve breedte van de afbeelding in cellen.
@export var rotor_reach: float = 1.0


## Nummer van de afbeelding op een cel; 0 is de gewone.
func get_look(cell: Vector2i) -> int:
	# Een echte hash: met een simpele som ontstaan er rijen van dezelfde boom.
	return posmod(hash(cell) / LOOK_SPREAD, variants.size() + 1)


func get_texture_at(cell: Vector2i) -> Texture2D:
	var look: int = get_look(cell)
	return texture if look == 0 else variants[look - 1]


func get_shadow_at(cell: Vector2i) -> Texture2D:
	var look: int = get_look(cell)
	return shadow_texture if look == 0 else variant_shadows[look - 1]
