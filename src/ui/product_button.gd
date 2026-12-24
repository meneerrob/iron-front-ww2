class_name ProductButton
extends Control
## Knop in het bouwmenu. Links klikken produceert, rechts klikken annuleert.

signal chosen(type: ProductType)
signal cancelled(type: ProductType)

const SIZE: Vector2 = Vector2(94, 106)
const SHADE: Color = Color(0.0, 0.0, 0.0, 0.55)
const LOCKED_SHADE: Color = Color(0.05, 0.06, 0.04, 0.42)
const FONT_SIZE: int = 15

var type: ProductType

var _is_unlocked: bool = false
var _is_affordable: bool = false
var _count: int = 0
var _progress: float = 0.0
var _is_ready: bool = false


func setup(product: ProductType) -> void:
	type = product
	custom_minimum_size = SIZE
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func refresh(simulation: Simulation, team: Entity.Team) -> void:
	var queue: ProductionQueue = simulation.production.get_queue(team, type.category)
	var is_current: bool = queue.get_current() == type
	_is_unlocked = simulation.production.is_unlocked(team, type)
	_is_affordable = simulation.teams[team].credits >= type.cost
	_count = queue.count(type)
	_progress = queue.progress if is_current else 0.0
	_is_ready = is_current and queue.is_ready
	tooltip_text = _describe()
	queue_redraw()


## De naam, op twee regels als hij niet op één regel past.
func get_name_lines() -> PackedStringArray:
	var text: String = type.display_name
	if get_text_width(text) <= SIZE.x - 6 or not text.contains(" "):
		return [text]
	return text.split(" ", true, 1)


func get_text_width(text: String) -> float:
	return _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_LEFT and (_is_unlocked or _is_ready):
		chosen.emit(type)
		accept_event()
	elif button.button_index == MOUSE_BUTTON_RIGHT and _count > 0:
		cancelled.emit(type)
		accept_event()


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	var is_hovered: bool = _is_unlocked and area.has_point(get_local_mouse_position())
	draw_rect(area, UiStyle.BUTTON_HOVER if is_hovered else UiStyle.BUTTON)
	_draw_icon(Rect2(6, 4, size.x - 12, size.y - 56))
	if _count > 0 and not _is_ready:
		# De schaduw zakt weg naarmate de productie vordert.
		draw_rect(Rect2(0, 0, size.x, size.y * (1.0 - _progress)), SHADE)
	var lines: PackedStringArray = get_name_lines()
	for i: int in range(lines.size()):
		_draw_text(lines[i], size.y - 21 - 15 * (lines.size() - 1 - i), UiStyle.TEXT)
	_draw_text(str(type.cost), size.y - 6, UiStyle.GOLD if _is_affordable else UiStyle.BAD)
	if _is_ready:
		draw_rect(Rect2(3, size.y * 0.42 - 16, size.x - 6, 22), Color(0.0, 0.0, 0.0, 0.8))
		_draw_text("PLAATSEN", size.y * 0.42, UiStyle.GOOD)
	elif _count > 1:
		draw_string(_font(), Vector2(size.x - 24, 20), "%d" % _count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var border: Color = UiStyle.GOLD if is_hovered else UiStyle.BORDER
	draw_rect(area.grow(-1), UiStyle.GOOD if _is_ready else border, false, 2.0)
	if not _is_unlocked and not _is_ready:
		draw_rect(area, LOCKED_SHADE)


func _draw_icon(area: Rect2) -> void:
	if type.icon == null:
		return
	var source: Vector2 = type.icon.get_size()
	var factor: float = minf(area.size.x / source.x, area.size.y / source.y)
	var icon_size: Vector2 = source * factor
	draw_texture_rect(type.icon, Rect2(area.get_center() - icon_size / 2, icon_size), false)


func _draw_text(text: String, baseline: float, color: Color) -> void:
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
	var weapon: WeaponType = _get_weapon()
	if weapon != null:
		lines.append("Wapen: %s" % weapon.display_name)
	var unit: UnitType = type as UnitType
	if unit != null and unit.seats > 0:
		lines.append("Vervoert %d soldaten" % unit.seats)
	if unit != null and unit.heal_rate > 0.0:
		lines.append("Geneest soldaten in de buurt")
	if not type.prerequisites.is_empty():
		var names: PackedStringArray = []
		for needed: ProductType in type.prerequisites:
			names.append(needed.display_name)
		lines.append("Nodig: " + ", ".join(names))
	return "\n".join(lines)


func _get_weapon() -> WeaponType:
	if type is BuildingType:
		return (type as BuildingType).weapon
	return (type as UnitType).weapon if type is UnitType else null
