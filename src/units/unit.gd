class_name Unit
extends Entity
## Toestand van één unit, zonder iets te weten van sprites of pixels.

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
## Wie deze hospik nu verzorgt, of null.
var patient: Unit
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
