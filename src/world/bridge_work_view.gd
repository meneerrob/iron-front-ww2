class_name BridgeWorkView
extends Node2D
## Balk boven een brug waar engineers aan werken: rood voor opblazen, groen voor herstellen.

const SIZE: Vector2 = Vector2(110.0, 12.0)
const HEIGHT: float = 84.0
const EDGE: Color = Color(0.08, 0.1, 0.06, 0.9)

var _share: float = -1.0
var _is_repair: bool = false


func setup(area: Rect2i) -> void:
	position = IsoMath.cell_to_screen(
		Vector2(area.position) + Vector2(area.size - Vector2i.ONE) * 0.5
	)
	z_index = 1


func show_progress(share: float, is_repair: bool) -> void:
	if not is_equal_approx(share, _share) or is_repair != _is_repair:
		_share = share
		_is_repair = is_repair
		queue_redraw()


func _draw() -> void:
	var at: Vector2 = Vector2(-SIZE.x * 0.5, -HEIGHT)
	draw_rect(Rect2(at, SIZE).grow(3.0), EDGE)
	draw_rect(
		Rect2(at, Vector2(SIZE.x * _share, SIZE.y)), UiStyle.GOOD if _is_repair else UiStyle.BAD
	)
	var text: String = "Brug herstellen" if _is_repair else "Springlading plaatsen"
	var font: Font = ThemeDB.fallback_font
	var line: Vector2 = Vector2(-150.0, -HEIGHT - 10.0)
	draw_string_outline(font, line, text, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 20, 6, Color.BLACK)
	draw_string(font, line, text, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 20)
