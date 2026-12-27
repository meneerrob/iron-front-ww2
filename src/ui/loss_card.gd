class_name LossCard
extends Control
## Plaatje van een soort met het aantal dat ervan verloren is.

const SIZE: Vector2 = Vector2(86, 58)

var _type: ProductType
var _count: int


func _init(type: ProductType, count: int) -> void:
	_type = type
	_count = count
	custom_minimum_size = SIZE
	tooltip_text = "%s: %d" % [type.display_name, count]
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _make_custom_tooltip(for_text: String) -> Object:
	return HintBox.create(for_text)


func _draw() -> void:
	var picture: Rect2 = Rect2(Vector2.ZERO, SIZE).grow(-3.0)
	CardArt.draw_picture(self, picture, _type, CardArt.BRIGHT)
	CardArt.draw_badge(
		self, Vector2(picture.end.x - 1, picture.position.y + 1), _count, get_theme_default_font(), 17
	)
