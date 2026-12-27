class_name UnitGrid
extends RefCounted
## Welke unit welke cel bezet of gereserveerd heeft.

var _unit_by_cell: Dictionary[Vector2i, Unit] = {}


func get_unit(cell: Vector2i) -> Unit:
	return _unit_by_cell.get(cell)


func reserve(cell: Vector2i, unit: Unit) -> void:
	_unit_by_cell[cell] = unit


## Laat een cel alleen los als deze unit hem nog heeft.
func release(cell: Vector2i, unit: Unit) -> void:
	if _unit_by_cell.get(cell) == unit:
		_unit_by_cell.erase(cell)


## De unit die een stap verhindert, of null als de weg vrij is.
func get_blocker(from: Vector2i, to: Vector2i) -> Unit:
	if _unit_by_cell.has(to):
		return _unit_by_cell[to]
	if from.x != to.x and from.y != to.y:
		# Twee units mogen elkaar niet schuin kruisen.
		var first: Unit = _unit_by_cell.get(Vector2i(to.x, from.y))
		var second: Unit = _unit_by_cell.get(Vector2i(from.x, to.y))
		if first != null and first == second:
			return first
	return null


## Of niemand in dit gebied staat of er net in stapt.
func is_free(area: Rect2i) -> bool:
	return MapData.cells_in(area).all(
		func(cell: Vector2i) -> bool: return not _unit_by_cell.has(cell)
	)


## Cellen van units die niet aan het bewegen zijn.
func get_stationary_cells(except: Unit) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in _unit_by_cell:
		var unit: Unit = _unit_by_cell[cell]
		if unit != except and not unit.movement.is_stepping:
			cells.append(cell)
	return cells
