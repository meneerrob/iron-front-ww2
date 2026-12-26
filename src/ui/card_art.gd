class_name CardArt
extends RefCounted
## Tekent de plaatjes op bouw- en selectieknoppen: een ingelijst landschap met
## het gebouw of de unit ervoor.

const BACKDROPS: Dictionary[ProductType.Category, Texture2D] = {
	ProductType.Category.NONE: preload("res://assets/ui/backdrop_vehicle.png"),
	ProductType.Category.BUILDING: preload("res://assets/ui/backdrop_building.png"),
	ProductType.Category.INFANTRY: preload("res://assets/ui/backdrop_infantry.png"),
	ProductType.Category.VEHICLE: preload("res://assets/ui/backdrop_vehicle.png"),
}
const FRAME: Color = Color(0.03, 0.035, 0.025)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.45)
const BADGE: Color = Color(0.05, 0.055, 0.04, 0.92)
const LOCKED: Color = Color(0.72, 0.73, 0.69)
## De plaatjes zijn van zichzelf donker, net als de wereld; op een knop mag het lichter.
const BRIGHT: Color = Color(1.4, 1.38, 1.32)
const MARGIN: float = 3.0


static func draw_picture(
	canvas: CanvasItem, area: Rect2, type: ProductType, tint: Color = Color.WHITE
) -> void:
	canvas.draw_rect(area.grow(1.0), FRAME)
	canvas.draw_texture_rect(BACKDROPS[type.category], area, false, tint)
	if type.icon != null:
		var room: Rect2 = area.grow(-MARGIN)
		var source: Vector2 = type.icon.get_size()
		var icon_size: Vector2 = source * minf(room.size.x / source.x, room.size.y / source.y)
		var place: Rect2 = Rect2(room.get_center() - icon_size * 0.5, icon_size)
		canvas.draw_texture_rect(type.icon, Rect2(place.position + Vector2(2, 2), icon_size), false, SHADOW)
		canvas.draw_texture_rect(type.icon, place, false, tint)
	# Lichtrandje onderin, zodat het plaatje verdiept lijkt.
	canvas.draw_line(
		area.position + Vector2(0.0, area.size.y + 1.5), area.end + Vector2(0.0, 1.5),
		Color(1.0, 1.0, 0.85, 0.16), 1.0
	)


## Aantal op een donker plaatje; at is de hoek rechtsboven.
static func draw_badge(canvas: CanvasItem, at: Vector2, count: int, font: Font, font_size: int) -> void:
	var text: String = str(count)
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var width: float = maxf(text_size.x + 10.0, font_size + 6.0)
	var area: Rect2 = Rect2(at.x - width, at.y, width, font_size + 5.0)
	canvas.draw_rect(area, BADGE)
	canvas.draw_rect(area, UiStyle.GOLD, false, 1.0)
	canvas.draw_string(
		font, Vector2(area.position.x, area.end.y - 5.0), text, HORIZONTAL_ALIGNMENT_CENTER, width,
		font_size, UiStyle.GOLD
	)
