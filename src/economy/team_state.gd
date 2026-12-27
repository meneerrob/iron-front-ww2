class_name TeamState
extends RefCounted
## Geld, stroom en gebouwen van één partij.

const LOW_POWER_SPEED: float = 0.5

var credits: int = 0
var power_produced: int = 0
var power_used: int = 0
var buildings: Array[Building] = []
## Luchtsteun die een missie geeft, los van gebouwen.
var has_air_support: bool = false
## Seconden tot de volgende luchtaanval.
var air_wait: float = 0.0
## Seconden tot de houwitsers weer kunnen schieten.
var artillery_wait: float = 0.0
## Waar nieuwe units heen gaan, per soort.
var rally_points: Dictionary[ProductType.Category, Vector2i] = {}


func add_building(building: Building) -> void:
	buildings.append(building)
	_update_power()


func remove_building(building: Building) -> void:
	buildings.erase(building)
	_update_power()


func has_low_power() -> bool:
	return power_used > power_produced


## Snelheid van productie en geschut.
func get_work_speed() -> float:
	return LOW_POWER_SPEED if has_low_power() else 1.0


func count(type: ProductType) -> int:
	return buildings.reduce(
		func(sum: int, building: Building) -> int: return sum + int(building.type == type), 0
	)


func owns(type: ProductType) -> bool:
	return count(type) > 0


## Eigen vliegtuigen die op de grond staan of net in de lucht zijn.
func count_aircraft() -> int:
	return get_aircraft().size()


func get_aircraft() -> Array[Building]:
	return buildings.filter(func(building: Building) -> bool: return building.type.is_aircraft)


## Eigen vliegtuigen die nu kunnen vertrekken.
func get_waiting_aircraft() -> Array[Building]:
	return get_aircraft().filter(func(plane: Building) -> bool: return not plane.is_flying())


## Of een radar met genoeg stroom aanvallen ziet aankomen.
func has_radar() -> bool:
	return not has_low_power() and buildings.any(
		func(building: Building) -> bool: return building.type.detects_attacks
	)


## Geschut alleen telt niet als basis.
func has_base() -> bool:
	return buildings.any(func(building: Building) -> bool: return building.type.is_base())


## Het eerste gebouw dat deze categorie kan produceren, of null.
func get_producer(category: ProductType.Category) -> Building:
	for building: Building in buildings:
		if building.type.produces == category:
			return building
	return null


func _update_power() -> void:
	power_produced = 0
	power_used = 0
	for building: Building in buildings:
		power_produced += maxi(building.type.power, 0)
		power_used += maxi(-building.type.power, 0)
	for building: Building in buildings:
		building.combat.reload_speed = get_work_speed()
