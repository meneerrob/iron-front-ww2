class_name Unit
extends Entity
## Toestand van één unit, zonder iets te weten van sprites of pixels.

## Zoveel cellen verder schiet een geweer of bazooka vanuit een huis.
const SHELTER_REACH: float = 1.0

var type: UnitType
## Kijkrichting in celruimte.
var facing: Vector2
var movement: UnitMovement
## Alleen voor vrachtwagens, anders null.
var harvest: HarvestState
## Soldaten aan boord, voor een transport.
var passengers: Array[Unit] = []
var is_unloading: bool = false
## Het transport waar deze soldaat naartoe loopt, of null.
var boarding: Unit
## Het huis waar deze soldaat naartoe loopt, of null.
var entering: Obstacle
## Het huis waar deze soldaat in zit, of null. Zie GarrisonSystem.
var shelter: Obstacle
## Wie deze hospik nu verzorgt, of het voertuig dat deze engineer repareert, of null.
var patient: Unit
## De brug waar deze engineer aan gaat werken, of een leeg vlak. Zie BridgeSystem.
var bridge: Rect2i = Rect2i()
## Of hij daar nu mee bezig is.
var is_at_bridge: bool = false
## Blijft op zijn plek: schiet op wat binnen bereik komt, maar gaat er niet achteraan.
var is_holding: bool = false
## Bevelen die nog komen, in volgorde. Zie OrderQueue.
var orders: Array[QueuedOrder] = []
## Groep waar een missie deze unit later aan herkent, of leeg.
var tag: String = ""


func _init(
	unit_type: UnitType,
	at_position: Vector2,
	facing_direction: Vector2,
	of_team: Team = Team.PLAYER
) -> void:
	type = unit_type
	team = of_team
	position = at_position
	previous_position = at_position
	facing = facing_direction
	movement = UnitMovement.new(get_cell())
	combat = CombatState.new(type.max_health, facing.angle())
	if type.cargo_capacity > 0:
		harvest = HarvestState.new()


func get_cell() -> Vector2i:
	return Vector2i(position.round())


## Infanterie kan tussen bomen door.
func is_on_foot() -> bool:
	return not type.is_vehicle()


## In een huis is niemand te raken; alle schade gaat naar het huis.
func is_protected() -> bool:
	return shelter != null


func can_be_attacked_by(other: Entity) -> bool:
	return super(other) and not combat.is_hidden and not combat.is_aboard


func get_display_name() -> String:
	return type.display_name


func get_max_health() -> float:
	return type.max_health


func get_armor() -> WeaponType.Armor:
	return type.armor


func get_weapon() -> WeaponType:
	return type.weapon


func has_turret() -> bool:
	return type.has_turret()


func get_turret_speed() -> float:
	return type.turret_speed


func get_rest_angle() -> float:
	return facing.angle()


func get_muzzle() -> Vector2:
	return Vector2(type.muzzle_length, type.muzzle_height)


## Vanuit een huis telt de muur aan de kant van het doel.
func get_fire_point(target: Entity) -> Vector2:
	return position if shelter == null else shelter.get_closest_point(target.position)


func get_attack_range() -> float:
	var is_reaching: bool = shelter != null and type.gains_reach_indoors
	return type.weapon.attack_range + (SHELTER_REACH if is_reaching else 0.0)
