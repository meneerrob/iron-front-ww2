class_name ProductButton
extends Control
## Knop in het bouwmenu. Links klikken produceert, rechts klikken annuleert.
## Wat nog op slot zit, is een klein plaatje; de tooltip zegt wat ervoor nodig is.

signal chosen(type: ProductType)
signal cancelled(type: ProductType)

const SIZE: Vector2 = Vector2(94, 98)
## Steeds lager, voor als het hele bouwmenu anders niet boven de minimap past.
const HEIGHTS: Array[float] = [98.0, 84.0, 80.0, 76.0]
const PICTURE: Rect2 = Rect2(6, 6, 82, 45)
const LOCKED_SIZE: Vector2 = Vector2(45, 34)
const LOCKED_PICTURE: Rect2 = Rect2(3, 3, 39, 28)
const SHADE: Color = Color(0.0, 0.0, 0.0, 0.6)
const FONT_SIZE: int = 15
const PLATES: Dictionary[String, Texture2D] = {
	"normal": preload("res://assets/ui/slot_normal.png"),
	"hover": preload("res://assets/ui/slot_hover.png"),
	"ready": preload("res://assets/ui/slot_ready.png"),
}
const LOCK: Texture2D = preload("res://assets/ui/icon_lock.png")

var type: ProductType
## Een hoogte uit HEIGHTS; alleen het plaatje wordt lager.
var height: float = SIZE.y:
	set(value):
		height = value
		_fit()

var _is_unlocked: bool = false
var _is_affordable: bool = false
var _is_at_limit: bool = false
var _count: int = 0
var _progress: float = 0.0
var _is_ready: bool = false


func setup(product: ProductType) -> void:
	type = product
	custom_minimum_size = SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func refresh(simulation: Simulation, team: Entity.Team) -> void:
	var queue: ProductionQueue = simulation.production.get_queue(team, type.category)
	var is_current: bool = queue.get_current() == type
	_is_unlocked = simulation.production.is_unlocked(team, type)
	_is_affordable = simulation.teams[team].credits >= type.cost
	_is_at_limit = simulation.production.is_at_limit(team, type)
	_count = queue.count(type)
	_progress = queue.progress if is_current else 0.0
	_is_ready = is_current and queue.is_ready
	_fit()
	tooltip_text = _describe()


func _fit() -> void:
	if is_locked():
		custom_minimum_size = LOCKED_SIZE
	else:
		custom_minimum_size = Vector2(SIZE.x, height)
	queue_redraw()


## Nog niet te maken, en er wordt ook niets van afgebouwd.
func is_locked() -> bool:
	return not _is_unlocked and _count == 0


## De naam, op twee regels als hij niet op één regel past.
func get_name_lines() -> PackedStringArray:
	var text: String = type.display_name
	if get_text_width(text) <= SIZE.x - 6 or not text.contains(" "):
		return [text]
	return text.split(" ", true, 1)


func get_text_width(text: String) -> float:
	return _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _make_custom_tooltip(for_text: String) -> Object:
	return HintBox.create(for_text)


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_LEFT and _can_choose():
		chosen.emit(type)
		accept_event()
	elif button.button_index == MOUSE_BUTTON_RIGHT and _count > 0:
		cancelled.emit(type)
		accept_event()


func _can_choose() -> bool:
	return _is_ready or (_is_unlocked and not _is_at_limit)


func _draw() -> void:
	if is_locked():
		_draw_locked()
		return
	var picture: Rect2 = _get_picture()
	draw_texture_rect(PLATES[_get_state()], Rect2(Vector2.ZERO, size), false)
	CardArt.draw_picture(self, picture, type, CardArt.BRIGHT)
	if _count > 0 and not _is_ready:
		_draw_progress()
	var lines: PackedStringArray = get_name_lines()
	for i: int in range(lines.size()):
		# Een korte naam staat midden in de ruimte voor twee regels.
		var baseline: float = size.y - 26.0 if lines.size() == 1 else size.y - 34.0 + 13.0 * i
		_draw_text(lines[i], baseline, UiStyle.TEXT)
	if _is_at_limit:
		_draw_text("MAXIMUM", size.y - 6, UiStyle.TEXT_DIM)
	else:
		_draw_text("$ %d" % type.cost, size.y - 6, UiStyle.GOLD if _is_affordable else UiStyle.BAD)
	if _is_ready:
		var middle: float = picture.get_center().y
		draw_rect(Rect2(picture.position.x, middle - 11.0, picture.size.x, 22), Color(0.0, 0.0, 0.0, 0.8))
		_draw_text("PLAATSEN", middle + 5.0, UiStyle.GOOD)
	elif _count > 1:
		CardArt.draw_badge(self, Vector2(picture.end.x - 1, picture.position.y + 1), _count, _font(), 16)


func _draw_locked() -> void:
	var tint: Color = Color.WHITE if _is_hovered() else CardArt.LOCKED
	CardArt.draw_picture(self, LOCKED_PICTURE, type, tint)
	var corner: Rect2 = Rect2(LOCKED_PICTURE.end - Vector2(14, 14), Vector2(14, 14))
	draw_rect(corner, CardArt.BADGE)
	draw_texture_rect(LOCK, corner.grow(-1.0), false, UiStyle.TEXT_DIM)


func _get_picture() -> Rect2:
	return PICTURE.grow_side(SIDE_BOTTOM, height - SIZE.y)


func _get_state() -> String:
	if _is_ready:
		return "ready"
	return "hover" if _is_hovered() else "normal"


func _is_hovered() -> bool:
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())


## De schaduw zakt weg naarmate de productie vordert, met een balk eronder.
func _draw_progress() -> void:
	var picture: Rect2 = _get_picture()
	var shade: Rect2 = picture
	shade.size.y *= 1.0 - _progress
	draw_rect(shade, SHADE)
	var bar: Rect2 = Rect2(picture.position.x, picture.end.y - 5.0, picture.size.x, 5.0)
	draw_rect(bar, CardArt.FRAME)
	bar.size.x *= _progress
	draw_rect(bar.grow_individual(0.0, -1.0, 0.0, -1.0), UiStyle.GOLD)


func _draw_text(text: String, baseline: float, color: Color) -> void:
	draw_string(
		_font(), Vector2(3, baseline + 1.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, FONT_SIZE,
		Color(0.0, 0.0, 0.0, 0.7)
	)
	draw_string(
		_font(), Vector2(2, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, FONT_SIZE, color
	)


func _font() -> Font:
	return get_theme_default_font()


func _describe() -> String:
	var lines: PackedStringArray = [type.display_name, "Kosten: %d" % type.cost]
	var building: BuildingType = type as BuildingType
	if building != null and building.power != 0:
		lines.append("Stroom: %+d" % building.power)
	if building != null and building.is_aircraft:
		lines.append("Meer toestellen: korter wachten op luchtsteun")
	if building != null and building.max_owned > 0:
		lines.append("Je kunt er hoogstens %d hebben" % building.max_owned)
	var weapon: WeaponType = Matchup.get_weapon(type)
	if weapon != null:
		lines.append("Wapen: %s" % weapon.display_name)
	lines.append_array(Matchup.describe(type))
	var unit: UnitType = type as UnitType
	if unit != null and unit.seats > 0:
		lines.append("Vervoert %d soldaten" % unit.seats)
	if unit != null and unit.heal_rate > 0.0:
		lines.append("Geneest soldaten in de buurt")
	if unit != null and unit.repair_rate > 0.0:
		lines.append("Repareert voertuigen in de buurt, gratis")
	if not type.prerequisites.is_empty():
		var names: PackedStringArray = []
		for needed: ProductType in type.prerequisites:
			names.append(needed.display_name)
		lines.append("Nodig: " + ", ".join(names))
	return "\n".join(lines)
