class_name WeaponType
extends Resource
## Eigenschappen van een wapen.

enum Armor { NONE, LIGHT, HEAVY, BUILDING, GUN, POST }

## Zoveel conditie telt een bezet huis, ongeacht zijn grootte. Leeg houdt een huis meer uit.
const HELD_HOUSE_HEALTH: float = 300.0
## Vanaf deze schade is een granaat uit een houwitser zwaar: grotere vuurflits en inslag.
const HEAVY_SHELL: float = 80.0

@export var display_name: String = ""
@export var damage: float = 10.0
## Bereik in cellen.
@export var attack_range: float = 5.0
## Dichterbij dan dit kan het wapen niet schieten.
@export var min_range: float = 0.0
## Seconden tussen twee schoten.
@export var reload_time: float = 1.0
## Cellen per seconde. Bij 0 raakt het schot meteen, zoals een geweer.
@export var projectile_speed: float = 0.0
## Straal in cellen waarbinnen andere vijanden ook schade krijgen.
@export var splash_radius: float = 0.0
@export var is_rocket: bool = false
## Schiet met een boog naar een plek, in plaats van een doel te volgen.
@export var is_indirect: bool = false
## Zoekt uit zichzelf infanterie uit en bewaart zijn schot voor haar, zoals een scherpschutter.
@export var picks_infantry: bool = false

@export_group("Effect per pantser")
## Varianten van het schot; er klinkt er steeds één.
@export var sounds: Array[AudioStream] = []
@export var against_none: float = 1.0
@export var against_light: float = 1.0
@export var against_heavy: float = 1.0
@export var against_building: float = 1.0
## Tegen los geschut. Negatief betekent hetzelfde als tegen gebouwen.
@export var against_gun: float = -1.0
## Tegen een mitrailleurpost achter zandzakken. Negatief betekent hetzelfde als tegen geschut.
@export var against_post: float = -1.0
## Tegen een huis met soldaten erin, door de ramen: even sterk bij elk formaat huis.
## Negatief betekent hetzelfde als tegen gebouwen.
@export var against_garrison: float = -1.0
## Extra factor tegen ingegraven infanterie.
@export var against_dug_in: float = 1.0


## Of het zin heeft om met dit wapen op dit pantser af te gaan.
func is_effective_against(armor: Armor) -> bool:
	return get_damage_against(armor) >= damage * 0.3


## Of dit een houwitser is, in tegenstelling tot een mortier.
func is_heavy_shell() -> bool:
	return is_indirect and damage >= HEAVY_SHELL


## Schade aan een bezet huis, dat hoe groot het ook is even snel instort.
func get_damage_against_garrison(house: Obstacle) -> float:
	return damage * get_garrison_factor() * house.get_max_health() / HELD_HOUSE_HEALTH


func get_garrison_factor() -> float:
	return against_garrison if against_garrison >= 0.0 else against_building


func get_damage_against(armor: Armor) -> float:
	return damage * get_factor_against(armor)


func get_factor_against(armor: Armor) -> float:
	match armor:
		Armor.LIGHT:
			return against_light
		Armor.HEAVY:
			return against_heavy
		Armor.BUILDING:
			return against_building
		Armor.GUN:
			return against_gun if against_gun >= 0.0 else against_building
		Armor.POST:
			return against_post if against_post >= 0.0 else get_factor_against(Armor.GUN)
	return against_none


## Het effect op het doel waar dit wapen het sterkst tegen is.
func get_best_factor() -> float:
	return maxf(
		maxf(against_none, against_light),
		maxf(against_heavy, maxf(against_building, against_gun))
	)
