class_name Train
extends RefCounted
## Een trein op een recht spoor langs x. Plekken zijn de x van de westelijke kant
## van de hele trein, in cellen.

enum Step { ANNOUNCED, APPROACHING, HALTED, DEPARTING, LEAVING }

const LOCOMOTIVE: String = "locomotive"
const LOCOMOTIVE_LENGTH: int = 5
const WAGON_LENGTH: int = 3

var step: Step = Step.ANNOUNCED
var team: Entity.Team = Entity.Team.ENEMY
## Afbeeldingen van west naar oost.
var cars: PackedStringArray = PackedStringArray()
var row: int
var start: float
var goal: float
## Hier verdwijnt de trein weer: aan de andere kant van de kaart.
var exit: float
var position: float
var previous_position: float
var speed: float = 0.0
## Blijft na het uitladen staan.
var is_staying: bool = false
var cargo: Array[UnitType] = []
## Hier gaan de units na het uitstappen naartoe.
var rally: Vector2i
var time_left: float = 0.0
## Dit stuk spoor is dicht zolang de trein er is.
var closed_area: Rect2i


static func get_car_length(car: String) -> int:
	return LOCOMOTIVE_LENGTH if car.begins_with(LOCOMOTIVE) else WAGON_LENGTH


func get_length() -> int:
	var length: int = 0
	for car: String in cars:
		length += get_car_length(car)
	return length


func is_moving() -> bool:
	return step == Step.APPROACHING or step == Step.LEAVING


## Cellen waar de trein nu boven staat, ook als dat maar half is.
func get_covered_area() -> Rect2i:
	var first: int = floori(position)
	return Rect2i(first, row, ceili(position + get_length()) - first, 1)


## Cel naast de wagons waar de volgende soldaat uitstapt.
func get_exit() -> Vector2i:
	var wagons: int = get_length() - LOCOMOTIVE_LENGTH
	var first: int = LOCOMOTIVE_LENGTH if cars[0].begins_with(LOCOMOTIVE) else 0
	return Vector2i(roundi(goal) + first + (cargo.size() * 4) % wagons, row + 1)
