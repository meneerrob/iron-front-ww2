class_name HillPlanner
extends RefCounted
## Zet een deel van het wachtende leger van de computer op een heuvel bij de verzamelplek.
## Vanaf daar schieten ze verder. Op een vlakke kaart doet hij niets.

## Zo ver van de verzamelplek mag de heuvel liggen.
const REACH: int = 20
## Een lagere heuvel is de moeite niet waard.
const MIN_HEIGHT: float = 1.5
## Hoogte telt mee voor zoveel cellen omlopen.
const HEIGHT_WORTH: float = 6.0
## De rest wacht bij de basis. Eén op de drie gaat naar boven, met een grens.
const SHARE: int = 3
const MOST: int = 5
## Wie zo dicht bij de top staat, is er al.
const ARRIVAL: float = 4.0

var _simulation: Simulation
var _team: Entity.Team
var _top: Vector2i = Vector2i.MIN
var _rally: Vector2i = Vector2i.MIN


func _init(simulation: Simulation, team: Entity.Team) -> void:
	_simulation = simulation
	_team = team


## Stuurt wachtposten naar de top en geeft terug wie daar hoort te staan.
func think(idle: Array[Unit], rally: Vector2i) -> Array[Unit]:
	if _simulation.map.relief == null:
		return []
	if rally != _rally:
		_rally = rally
		_top = find_top(rally)
	if _top == Vector2i.MIN:
		return []
	var sentries: Array[Unit] = idle.filter(
		func(unit: Unit) -> bool: return not unit.type.weapon.is_indirect
	)
	# Wie er al staat gaat voor, dan loopt er niemand heen en weer.
	sentries.sort_custom(
		func(a: Unit, b: Unit) -> bool:
			return a.position.distance_squared_to(_top) < b.position.distance_squared_to(_top)
	)
	sentries = sentries.slice(0, mini(MOST, idle.size() / SHARE))
	var walking: Array[Unit] = sentries.filter(
		func(unit: Unit) -> bool: return unit.position.distance_to(_top) > ARRIVAL
	)
	if not walking.is_empty():
		_simulation.execute(AttackMoveCommand.new(walking, _top))
	return sentries


## De beste top in de buurt, of Vector2i.MIN. Dichter bij de tegenstander is beter.
func find_top(rally: Vector2i) -> Vector2i:
	var map: MapData = _simulation.map
	var best: Vector2i = Vector2i.MIN
	var best_score: float = -INF
	var field: Rect2i = Rect2i(Vector2i.ZERO, map.size)
	for cell: Vector2i in MapData.cells_in(Rect2i(rally, Vector2i.ONE).grow(REACH).intersection(field)):
		var distance: float = Vector2(cell).distance_to(rally)
		var height: float = map.relief.get_height(cell)
		if distance > REACH or height < MIN_HEIGHT:
			continue
		if not map.is_area_walkable(Rect2i(cell, Vector2i.ONE).grow(1)):
			continue
		var score: float = height * HEIGHT_WORTH - distance - _get_enemy_distance(cell) * 0.5
		if score > best_score:
			best = cell
			best_score = score
	return best


func _get_enemy_distance(cell: Vector2i) -> float:
	var nearest: float = INF
	for team: Entity.Team in _simulation.teams:
		if team != _team:
			for building: Building in _simulation.teams[team].buildings:
				nearest = minf(nearest, building.distance_from(cell))
	return nearest if nearest < INF else 0.0
