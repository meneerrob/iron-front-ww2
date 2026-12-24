class_name LandingSystem
extends RefCounted
## Laat landingsboten van de speler aanleggen, uitladen en weer vertrekken.

signal craft_added(craft: LandingCraft)
signal craft_removed(craft: LandingCraft)

## Cellen per seconde.
const SPEED: float = 1.6
const APPROACH_CELLS: float = 10.0
## Van het midden van de boot tot de voet van de laadklep.
const RAMP_REACH: float = 2.0
const UNLOAD_SECONDS: float = 0.4
const WAIT_SECONDS: float = 3.0

var crafts: Array[LandingCraft] = []

## Krijgt unittype, uitstapcel en verzamelplek; geeft false als er geen plaats is.
var _unload: Callable


func _init(unload: Callable) -> void:
	_unload = unload


## Shore is de eerste landcel waar de laadklep op valt. Boten komen van links.
func send(shore: Vector2i, cargo: Array[UnitType], rally: Vector2i, delay: float = 0.0) -> void:
	var craft: LandingCraft = LandingCraft.new()
	craft.goal = Vector2(shore) - Vector2(RAMP_REACH, 0.0)
	craft.start = craft.goal - Vector2(APPROACH_CELLS + delay * SPEED, 0.0)
	craft.position = craft.start
	craft.previous_position = craft.start
	craft.cargo = cargo.duplicate()
	craft.rally = rally
	add(craft)


func add(craft: LandingCraft) -> void:
	crafts.append(craft)
	craft_added.emit(craft)


func tick(delta: float) -> void:
	for craft: LandingCraft in crafts.duplicate():
		craft.previous_position = craft.position
		craft.time_left = maxf(0.0, craft.time_left - delta)
		match craft.step:
			LandingCraft.Step.APPROACHING:
				craft.position = craft.position.move_toward(craft.goal, SPEED * delta)
				if craft.position == craft.goal:
					craft.step = LandingCraft.Step.UNLOADING
					craft.time_left = UNLOAD_SECONDS
			LandingCraft.Step.UNLOADING:
				_unload_next(craft)
			LandingCraft.Step.LEAVING:
				if craft.time_left <= 0.0:
					craft.position = craft.position.move_toward(craft.start, SPEED * delta)
				if craft.position == craft.start:
					crafts.erase(craft)
					craft_removed.emit(craft)


## Boten die nog units aan boord hebben.
func has_cargo() -> bool:
	return crafts.any(func(craft: LandingCraft) -> bool: return not craft.cargo.is_empty())


func _unload_next(craft: LandingCraft) -> void:
	if craft.time_left > 0.0:
		return
	if craft.cargo.is_empty():
		craft.step = LandingCraft.Step.LEAVING
		craft.time_left = WAIT_SECONDS
		return
	craft.time_left = UNLOAD_SECONDS
	var exit: Vector2i = Vector2i((craft.goal + Vector2(RAMP_REACH, 0.0)).round())
	if _unload.call(craft.cargo[0], exit, craft.rally):
		craft.cargo.remove_at(0)
