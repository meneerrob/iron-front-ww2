class_name SelectionPanel
extends PanelContainer
## Informatie over de selectie, linksonder. Bij meer soorten staat er een kaart
## per soort; klikken houdt alleen die soort over.

signal type_chosen(type: UnitType)
signal advance_requested
signal unload_requested
signal stop_requested
signal hold_requested
signal bridge_requested

const ADVANCE_ICON: Texture2D = preload("res://assets/ui/icon_advance.png")
const UNLOAD_ICON: Texture2D = preload("res://assets/ui/icon_unload.png")
const BRIDGE_ICON: Texture2D = preload("res://assets/ui/icon_repair.png")
const ACTION_SIZE: Vector2 = Vector2(116, 0)

## Of engineers in dit gevecht bruggen kunnen opblazen en herstellen.
var can_work_on_bridges: bool = false

var _units: Array[Unit] = []
var _row: HBoxContainer
var _health: ProgressBar
var _details: Label
var _cards: Array[UnitCard] = []


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel(16.0))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 10)
	add_child(_row)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	hide()


func show_units(units: Array[Unit]) -> void:
	_units = units
	_health = null
	_details = null
	_cards.clear()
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
			_add_card(type)
	if units.any(func(unit: Unit) -> bool: return unit.type.weapon != null):
		_add_advance_button()
	if units.any(func(unit: Unit) -> bool: return unit.type.seats > 0):
		_add_button("Uitstappen\n(U)", "Iedereen stapt uit", UNLOAD_ICON, unload_requested.emit)
	elif units.any(func(unit: Unit) -> bool: return unit.shelter != null):
		_add_button("Naar buiten\n(U)", "Verlaat het huis", UNLOAD_ICON, unload_requested.emit)
	if can_work_on_bridges and units.any(BridgeSystem.can_work):
		_add_button(
			"Brug\n(B)", "Klik daarna op een brug: een hele gaat de lucht in, een kapotte wordt hersteld",
			BRIDGE_ICON, bridge_requested.emit
		)
	_add_stop_buttons(units.any(func(unit: Unit) -> bool: return unit.harvest == null))
	# Krimpt niet vanzelf na een bredere selectie.
	reset_size()
	refresh()


func refresh() -> void:
	for card: UnitCard in _cards:
		card.refresh()
	if _health == null or _units.is_empty():
		return
	var unit: Unit = _units[0]
	_health.value = maxf(unit.combat.health, 0.0)
	UiStyle.set_bar_color(_health, UiStyle.get_health_color(_health.value / _health.max_value))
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
		if unit.harvest.step == HarvestState.Step.PAUSED:
			lines.append("Wacht: rechtsklik op voorraad of depot")
	elif unit.type.weapon != null:
		lines.append("%s, bereik %.1f" % [
			unit.type.weapon.display_name, unit.get_attack_range()
		])
	if unit.type.seats > 0:
		lines.append("Aan boord %d / %d" % [unit.passengers.size(), unit.type.seats])
	if unit.type.heal_rate > 0.0:
		lines.append("Verzorgt gewonde soldaten")
	if unit.type.repair_rate > 0.0:
		lines.append("Repareert voertuigen in de buurt")
	if unit.is_at_bridge:
		lines.append("Werkt aan de brug")
	if unit.shelter != null:
		lines.append("Veilig zolang het huis er staat")
	if unit.is_holding:
		lines.append("Houdt positie")
	if not unit.orders.is_empty():
		lines.append("Bevelen in de wacht: %d" % unit.orders.size())
	if unit.combat.is_dug_in():
		lines.append("Ingegraven: minder schade")
	return "\n".join(lines)


func _show_single(unit: Unit) -> void:
	var picture: UnitPicture = UnitPicture.new()
	picture.show_type(unit.type)
	_row.add_child(picture)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = 250.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(UiStyle.create_title(unit.type.display_name, 24))
	_health = UiStyle.create_bar(UiStyle.GOOD, 12.0)
	_health.max_value = unit.type.max_health
	column.add_child(_health)
	_details = UiStyle.create_label("", 19, UiStyle.TEXT_DIM)
	column.add_child(_details)
	_row.add_child(column)


func _add_card(type: UnitType) -> void:
	var card: UnitCard = UnitCard.new()
	card.setup(type, _units.filter(func(unit: Unit) -> bool: return unit.type == type))
	card.pressed.connect(type_chosen.emit.bind(type))
	_row.add_child(card)
	_cards.append(card)


func _add_advance_button() -> void:
	_add_button(
		"Oprukken\n(Q)",
		"Klik daarna met de rechtermuisknop op de kaart: de groep blijft bij elkaar en vecht onderweg met wie ze tegenkomt",
		ADVANCE_ICON, advance_requested.emit
	)


## Klein en boven elkaar, zodat het paneel niet te breed wordt.
func _add_stop_buttons(can_hold: bool) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_create_small_button(
		"Stop (X)", "Blijf staan en vergeet alle bevelen", stop_requested.emit
	))
	if can_hold:
		column.add_child(_create_small_button(
			"Positie houden (C)", "Blijf hier: schiet wel, maar ga nergens achteraan",
			hold_requested.emit
		))
	_row.add_child(column)


func _create_small_button(text: String, hint: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.tooltip_text = hint
	UiStyle.apply_to_button(button, 17)
	button.pressed.connect(action)
	return button


func _add_button(text: String, hint: String, icon: Texture2D, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.tooltip_text = hint
	UiStyle.apply_to_button(button, 19)
	UiStyle.set_icon(button, icon, 32)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.custom_minimum_size = ACTION_SIZE
	button.pressed.connect(action)
	_row.add_child(button)
