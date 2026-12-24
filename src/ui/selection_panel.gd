class_name SelectionPanel
extends PanelContainer
## Informatie over de selectie, linksonder. Bij meer soorten staat er een knop
## per soort; klikken houdt alleen die soort over.

signal type_chosen(type: UnitType)
signal advance_requested
signal unload_requested

const ICON_SIZE: Vector2 = Vector2(84, 64)

var _units: Array[Unit] = []
var _row: HBoxContainer
var _health: ProgressBar
var _details: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel(16.0))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 14)
	add_child(_row)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	hide()


func show_units(units: Array[Unit]) -> void:
	_units = units
	_health = null
	_details = null
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	visible = not units.is_empty()
	if units.is_empty():
		return
	var counts: Dictionary[UnitType, int] = count_types(units)
	if units.size() == 1:
		_show_single(units[0])
	else:
		for type: UnitType in counts:
			_add_type_button(type, counts[type])
	if units.any(func(unit: Unit) -> bool: return unit.type.weapon != null):
		_add_advance_button()
	if units.any(func(unit: Unit) -> bool: return unit.type.seats > 0):
		_add_button("Uitstappen\n(U)", "Iedereen stapt uit", unload_requested.emit)
	# Krimpt niet vanzelf na een bredere selectie.
	reset_size()
	refresh()


func refresh() -> void:
	if _health == null or _units.is_empty():
		return
	var unit: Unit = _units[0]
	_health.value = maxf(unit.combat.health, 0.0)
	_details.text = describe(unit)


static func count_types(units: Array[Unit]) -> Dictionary[UnitType, int]:
	var counts: Dictionary[UnitType, int] = {}
	for unit: Unit in units:
		counts[unit.type] = counts.get(unit.type, 0) + 1
	return counts


static func describe(unit: Unit) -> String:
	var lines: PackedStringArray = [
		"Conditie %d / %d" % [ceili(unit.combat.health), roundi(unit.type.max_health)]
	]
	if unit.harvest != null:
		lines.append("Lading %d / %d" % [unit.harvest.cargo, unit.type.cargo_capacity])
	elif unit.type.weapon != null:
		lines.append("%s, bereik %.1f" % [
			unit.type.weapon.display_name, unit.type.weapon.attack_range
		])
	if unit.type.seats > 0:
		lines.append("Aan boord %d / %d" % [unit.passengers.size(), unit.type.seats])
	if unit.type.heal_rate > 0.0:
		lines.append("Verzorgt gewonde soldaten")
	if unit.combat.is_dug_in():
		lines.append("Ingegraven: minder schade")
	return "\n".join(lines)


func _show_single(unit: Unit) -> void:
	_row.add_child(_create_icon(unit.type))
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = 250.0
	column.add_child(UiStyle.create_title(unit.type.display_name, 24))
	_health = ProgressBar.new()
	_health.max_value = unit.type.max_health
	_health.show_percentage = false
	_health.custom_minimum_size.y = 10.0
	_health.add_theme_stylebox_override("background", _create_bar(UiStyle.PANEL_DARK))
	_health.add_theme_stylebox_override("fill", _create_bar(UiStyle.GOOD))
	column.add_child(_health)
	_details = UiStyle.create_label("", 19, UiStyle.TEXT_DIM)
	column.add_child(_details)
	_row.add_child(column)


func _add_type_button(type: UnitType, count: int) -> void:
	var button: Button = Button.new()
	UiStyle.apply_to_button(button, 22)
	button.tooltip_text = "Alleen %s" % type.display_name
	button.custom_minimum_size = Vector2(110, 104)
	button.pressed.connect(type_chosen.emit.bind(type))
	var icon: TextureRect = _create_icon(type)
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 6)
	button.add_child(icon)
	var label: Label = UiStyle.create_label("%d" % count, 22)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	_row.add_child(button)


func _add_advance_button() -> void:
	_add_button(
		"Oprukken\n(Q)",
		"Klik daarna op de kaart: units vechten onderweg met wie ze tegenkomen",
		advance_requested.emit
	)


func _add_button(text: String, hint: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.tooltip_text = hint
	UiStyle.apply_to_button(button, 21)
	button.pressed.connect(action)
	_row.add_child(button)


func _create_icon(type: UnitType) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = type.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = ICON_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _create_bar(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	return style
