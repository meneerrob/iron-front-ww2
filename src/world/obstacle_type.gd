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
## Bomen: infanterie loopt ertussendoor en heeft er dekking, voertuigen niet.
@export var is_forest: bool = false
## Voor grillige vormen, zoals een heuvel: per strook de hoogte op het scherm
## waarop hij sorteert. Leeg betekent dat de hele voetafdruk meetelt.
@export var strip_depths: PackedFloat32Array = PackedFloat32Array()

@export_group("Schade")
## Bij 0 is het obstakel onverwoestbaar.
@export var max_health: float = 0.0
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
