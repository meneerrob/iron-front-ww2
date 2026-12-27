class_name BuildingMarker
extends Node2D
## Tekent de rand van het geselecteerde gebouw en de vlag van het verzamelpunt.

const OUTLINE_COLOR: Color = Color(0.55, 1.0, 0.45, 0.9)
const FLAG_COLOR: Color = Color(0.98, 0.82, 0.4)
const FLAG_HEIGHT: float = 46.0

var _building: Building
var _state: TeamState


func show_building(building: Building, state: TeamState) -> void:
	_building = building
	_state = state
	# Vóór de sprites, anders valt de vlag achter het gebouw weg.
	z_index = 1
	queue_redraw()


func _draw() -> void:
	if _building == null:
		return
	var area: Rect2 = Rect2(_building.get_area())
	area.position -= Vector2(0.5, 0.5)
	# Alleen de voorkant, want de achterkant ligt achter het gebouw.
	draw_polyline(
		[
			IsoMath.ground_to_screen(Vector2(area.position.x, area.end.y)),
			IsoMath.ground_to_screen(area.end),
			IsoMath.ground_to_screen(Vector2(area.end.x, area.position.y)),
		],
		OUTLINE_COLOR, 4.0, true
	)
	if _state.rally_points.has(_building.type.produces):
		_draw_flag(IsoMath.ground_to_screen(_state.rally_points[_building.type.produces]))


func _draw_flag(at: Vector2) -> void:
	var start: Vector2 = IsoMath.ground_to_screen(_building.position)
	draw_dashed_line(start, at, Color(FLAG_COLOR, 0.55), 3.0, 14.0)
	var top: Vector2 = at - Vector2(0.0, FLAG_HEIGHT)
	draw_line(at, top, Color(0.25, 0.2, 0.14), 4.0, true)
	draw_colored_polygon(
		[top, top + Vector2(28.0, 8.0), top + Vector2(0.0, 18.0)], FLAG_COLOR
	)
