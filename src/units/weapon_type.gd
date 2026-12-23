class_name WeaponType
extends Resource
## Eigenschappen van een wapen.

enum Armor { NONE, LIGHT, HEAVY, BUILDING }

@export var display_name: String = ""
@export var damage: float = 10.0
## Bereik in cellen.
@export var attack_range: float = 5.0
## Seconden tussen twee schoten.
@export var reload_time: float = 1.0
## Cellen per seconde. Bij 0 raakt het schot meteen, zoals een geweer.
@export var projectile_speed: float = 0.0
## Straal in cellen waarbinnen andere vijanden ook schade krijgen.
@export var splash_radius: float = 0.0
@export var is_rocket: bool = false

@export_group("Effect per pantser")
## Varianten van het schot; er klinkt er steeds één.
@export var sounds: Array[AudioStream] = []
@export var against_none: float = 1.0
@export var against_light: float = 1.0
@export var against_heavy: float = 1.0
@export var against_building: float = 1.0


func get_damage_against(armor: Armor) -> float:
	match armor:
		Armor.LIGHT:
			return damage * against_light
		Armor.HEAVY:
			return damage * against_heavy
		Armor.BUILDING:
			return damage * against_building
	return damage * against_none
