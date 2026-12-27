class_name Entity
extends RefCounted
## Alles wat bij een partij hoort en vernietigd kan worden: units en gebouwen.

## Neutraal is van niemand, zoals huizen op de kaart.
enum Team { PLAYER, ENEMY, NEUTRAL }

var team: Team
## Positie in celruimte. Hele getallen zijn het midden van een cel.
var position: Vector2
## Positie bij de vorige simulatietik, voor vloeiende weergave.
var previous_position: Vector2
var combat: CombatState


func is_enemy_of(other: Entity) -> bool:
	if other.is_protected():
		return false
	return team != other.team and team != Team.NEUTRAL and other.team != Team.NEUTRAL


## Of dit niet kapot kan: niemand mikt erop.
func is_protected() -> bool:
	return false


## Of een speler dit op bevel mag aanvallen.
func can_be_attacked_by(other: Entity) -> bool:
	return is_enemy_of(other) and not is_protected()


func get_display_name() -> String:
	return ""


func get_max_health() -> float:
	return 1.0


func get_armor() -> WeaponType.Armor:
	return WeaponType.Armor.NONE


## Het wapen, of null.
func get_weapon() -> WeaponType:
	return null


func has_turret() -> bool:
	return false


## Graden per seconde.
func get_turret_speed() -> float:
	return 0.0


## Hoek waar een koepel naar terugdraait zonder doel.
func get_rest_angle() -> float:
	return combat.turret_angle


## Afstand van de loop tot het midden in cellen (x) en hoogte in pixels (y).
func get_muzzle() -> Vector2:
	return Vector2(0.3, 20.0)


## Plek vanwaar dit object op een doel schiet.
func get_fire_point(_target: Entity) -> Vector2:
	return position


## Hoever dit object kan schieten, in cellen.
func get_attack_range() -> float:
	return get_weapon().attack_range


## Of dit een schot tegenhoudt dat over deze cel gaat.
func blocks_fire_at(_at_cell: Vector2i) -> bool:
	return false


## Punt van dit object dat het dichtst bij een positie ligt.
func get_closest_point(_from: Vector2) -> Vector2:
	return position


func distance_from(point: Vector2) -> float:
	return point.distance_to(get_closest_point(point))
