class_name FlankArmor
extends RefCounted
## Tanks zijn van voren het sterkst. Een kanon of raket doet van opzij en van achteren meer
## schade. Kogels, splinters en wat van boven komt, maken geen verschil.

enum Face { FRONT, FLANK, REAR }

## Tot deze hoek met de neus telt een treffer als van voren.
const FRONT_ANGLE: float = deg_to_rad(60.0)
## Vanaf deze hoek met de neus telt een treffer als van achteren.
const REAR_ANGLE: float = deg_to_rad(135.0)
const FLANK_FACTOR: float = 1.3
const REAR_FACTOR: float = 1.6
## Graden per seconde waarmee een stilstaande tank zijn voorkant naar zijn doel draait.
const HULL_TURN: float = 40.0


## De kant van het doel die wordt geraakt door een schot vanaf deze plek.
static func get_face(victim: Entity, from: Vector2) -> Face:
	var unit: Unit = victim as Unit
	if unit == null or not unit.type.has_weak_flanks or from == unit.position:
		return Face.FRONT
	var angle: float = absf(unit.facing.angle_to(from - unit.position))
	# De speling vangt afronding op, zodat links en rechts gelijk zijn.
	if angle > REAR_ANGLE - 0.001:
		return Face.REAR
	return Face.FLANK if angle > FRONT_ANGLE + 0.001 else Face.FRONT


static func get_factor(face: Face) -> float:
	match face:
		Face.FLANK:
			return FLANK_FACTOR
		Face.REAR:
			return REAR_FACTOR
	return 1.0


## Een tank die stilstaat, draait langzaam zijn voorkant naar zijn doel.
static func turn_to_target(unit: Unit, target: Entity, delta: float) -> void:
	if not unit.type.has_weak_flanks or not unit.movement.is_idle():
		return
	var angle: float = (target.position - unit.position).angle()
	var step: float = deg_to_rad(HULL_TURN) * delta
	unit.facing = Vector2.from_angle(rotate_toward(unit.facing.angle(), angle, step))
