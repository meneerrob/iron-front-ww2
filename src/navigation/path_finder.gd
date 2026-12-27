class_name PathFinder
extends RefCounted
## Zoekt routes over de kaart met A*. Volgt wijzigingen op de kaart vanzelf.

var _map: MapData
var _on_foot: bool
var _grid: AStarGrid2D = AStarGrid2D.new()


## Te voet gaan routes ook tussen bomen door; voertuigen gaan zo nodig door een hek.
func _init(map: MapData, on_foot: bool = false) -> void:
	_map = map
	_on_foot = on_foot
	_grid.region = Rect2i(Vector2i.ZERO, map.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_update_area(_grid.region)
	map.area_changed.connect(_update_area)


## Route zonder de startcel. Is het doel onbereikbaar, dan eindigt de route zo
## dicht mogelijk erbij. De cellen in avoid gelden alleen voor deze zoektocht.
func find_path(from: Vector2i, to: Vector2i, avoid: Array[Vector2i] = []) -> Array[Vector2i]:
	var temporary: Array[Vector2i] = []
	for cell: Vector2i in avoid:
		if cell != from and not _grid.is_point_solid(cell):
			_grid.set_point_solid(cell, true)
			temporary.append(cell)
	# Wie op een cel staat die intussen dicht is, zoals een spoor, moet er wel af kunnen.
	var is_shut_in: bool = _grid.is_point_solid(from)
	if is_shut_in:
		_grid.set_point_solid(from, false)
	var path: Array[Vector2i] = _grid.get_id_path(from, to, true)
	if is_shut_in:
		_grid.set_point_solid(from, true)
	for cell: Vector2i in temporary:
		_grid.set_point_solid(cell, false)
	if not path.is_empty() and path[0] == from:
		path.remove_at(0)
	return path


func _update_area(area: Rect2i) -> void:
	for cell: Vector2i in MapData.cells_in(area):
		var is_fence: bool = not _on_foot and _map.is_crushable(cell)
		var cost: float = MapData.CRUSH_COST if is_fence else _map.get_movement_cost(cell)
		if _map.relief != null:
			cost *= _map.relief.get_slope_cost(cell)
		_grid.set_point_weight_scale(cell, cost)
		_grid.set_point_solid(cell, not is_fence and not _map.is_walkable(cell, _on_foot))
