class_name UnitMovement
extends RefCounted
## Bewegingstoestand van één unit. Alleen MovementSystem wijzigt deze.

## Plaats in een groep die samen oprukt, zie MarchSystem.
enum MarchStep { STEADY, AHEAD, BEHIND }

## Cel die de unit bezet houdt. Tijdens een stap ook next_cell.
var cell: Vector2i
var next_cell: Vector2i
var is_stepping: bool = false
var step_cost: float = 1.0

var has_target: bool = false
var target: Vector2i
## Resterende cellen, zonder de cel waar de unit nu staat.
var path: Array[Vector2i] = []
## Units uit hetzelfde bevel mogen onderling van doelcel wisselen.
var order_id: int = 0

var needs_path: bool = false
var avoid_units: bool = false
var wait_ticks: int = 0
## Zo snel rijdt een unit hoogstens, zodat een groep bij elkaar blijft. Nul is zijn eigen tempo.
var pace: float = 0.0
## Units met hetzelfde nummer rukken samen op en wachten op elkaar. Nul is geen groep.
var march_id: int = 0
## Cellen tot het eind van de mars, of -1 zolang dat niet bekend is.
var march_left: int = -1
var march_step: MarchStep = MarchStep.STEADY
## Schuift op voor een bondgenoot. Een aanvaller blijft dan niet staan om te vuren.
var is_making_way: bool = false


func _init(start: Vector2i) -> void:
	cell = start
	next_cell = start
	target = start


## Cel waar de unit staat zodra een lopende stap klaar is.
func get_upcoming_cell() -> Vector2i:
	return next_cell if is_stepping else cell


func is_idle() -> bool:
	return not has_target and not is_stepping
