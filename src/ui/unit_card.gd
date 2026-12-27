class_name UnitCard
extends Button
## Kaart van een soort units in de selectie: plaatje, naam, aantal en conditie.

const SIZE: Vector2 = Vector2(118, 116)
const PICTURE: Rect2 = Rect2(7, 7, 104, 66)
const FONT_SIZE: int = 16
const BADGE_SIZE: int = 19
const BAR_HEIGHT: float = 7.0

var type: UnitType

var _units: Array[Unit] = []


func setup(unit_type: UnitType, units: Array[Unit]) -> void:
	type = unit_type
	_units = units
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var hint: PackedStringArray = ["Alleen %s" % type.display_name]
	hint.append_array(Matchup.describe(type))
	tooltip_text = "\n".join(hint)
	for state: String in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _make_custom_tooltip(for_text: String) -> Object:
	return HintBox.create(for_text)


func refresh() -> void:
	queue_redraw()


## Gemiddelde conditie van deze soort, van 0 tot 1.
static func get_condition(units: Array[Unit]) -> float:
	var total: float = 0.0
	for unit: Unit in units:
		total += clampf(unit.combat.health / unit.type.max_health, 0.0, 1.0)
	return total / maxf(units.size(), 1.0)


func _draw() -> void:
	var plate: Texture2D = ProductButton.PLATES["hover" if is_hovered() else "normal"]
	draw_texture_rect(plate, Rect2(Vector2.ZERO, size), false)
	CardArt.draw_picture(self, PICTURE, type)
	CardArt.draw_badge(
		self, Vector2(PICTURE.end.x - 1, PICTURE.position.y + 1), _units.size(), _font(), BADGE_SIZE
	)
	var ratio: float = get_condition(_units)
	var bar: Rect2 = Rect2(PICTURE.position.x, PICTURE.end.y + 5, PICTURE.size.x, BAR_HEIGHT)
	draw_rect(bar, CardArt.FRAME)
	var fill: Rect2 = bar.grow(-1.0)
	fill.size.x *= ratio
	draw_rect(fill, UiStyle.get_health_color(ratio))
	var at: Vector2 = Vector2(3, size.y - 12)
	for layer: Array in [[Vector2(0, 1), Color(0, 0, 0, 0.7)], [Vector2.ZERO, UiStyle.TEXT]]:
		draw_string(
			_font(), at + layer[0], type.display_name, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6,
			FONT_SIZE, layer[1]
		)


func _font() -> Font:
	return get_theme_default_font()
