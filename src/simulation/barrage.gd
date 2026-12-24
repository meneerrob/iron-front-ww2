class_name Barrage
extends RefCounted
## Een artilleriebeschieting van buiten de kaart. Elke granaat wordt kort van
## tevoren aangekondigd, zodat units nog weg kunnen.

signal shell_announced(at: Vector2, seconds: float)

const WARNING_SECONDS: float = 2.2

var team: Entity.Team
## Per granaat: seconden tot de inslag en de plek in cellen, op volgorde.
var times: PackedFloat32Array = PackedFloat32Array()
var places: PackedVector2Array = PackedVector2Array()
var elapsed: float = 0.0
var announced: int = 0
var landed: int = 0


## Verdeelt de granaten over een cirkel. Met hetzelfde getal vallen ze altijd gelijk.
static func create(
	owner: Entity.Team, center: Vector2, radius: float, count: int, seconds: float, number: int
) -> Barrage:
	var barrage: Barrage = Barrage.new()
	barrage.team = owner
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = number
	for i: int in range(count):
		var angle: float = random.randf_range(0.0, TAU)
		var distance: float = radius * sqrt(random.randf())
		barrage.times.append(WARNING_SECONDS + seconds * (i + random.randf() * 0.8) / count)
		barrage.places.append(center + Vector2.from_angle(angle) * distance)
	return barrage


## Geeft de plekken waar deze tik een granaat inslaat.
func advance(delta: float) -> Array[Vector2]:
	elapsed += delta
	while announced < times.size() and elapsed >= times[announced] - WARNING_SECONDS:
		shell_announced.emit(places[announced], WARNING_SECONDS)
		announced += 1
	var hits: Array[Vector2] = []
	while landed < times.size() and elapsed >= times[landed]:
		hits.append(places[landed])
		landed += 1
	return hits


func is_finished() -> bool:
	return landed >= times.size()
