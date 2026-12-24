class_name BuildingPanel
extends PanelContainer
## Informatie over een geselecteerd eigen gebouw, met repareren en verkopen.

signal repair_requested(building: Building)
signal sell_requested(building: Building)

var _building: Building
var _title: Label
var _details: Label
var _repair: Button
var _sell: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel(16.0))
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	_title = UiStyle.create_title("", 24)
	column.add_child(_title)
	_details = UiStyle.create_label("", 19, UiStyle.TEXT_DIM)
	column.add_child(_details)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	_repair = _add_button(row, func() -> void: repair_requested.emit(_building))
	_sell = _add_button(row, func() -> void: sell_requested.emit(_building))
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	hide()


func show_building(building: Building) -> void:
	_building = building
	visible = building != null
	refresh()
	reset_size()


func refresh() -> void:
	if _building == null:
		return
	_title.text = _building.type.display_name
	_details.text = describe(_building)
	if _building.is_repairing:
		_repair.text = "Stop reparatie"
	else:
		_repair.text = "Repareren  $%d" % RepairSystem.get_repair_cost(_building)
	_repair.disabled = not RepairSystem.can_repair(_building)
	# De Construction Yard is niets waard; die verkoop je nooit per ongeluk.
	_sell.disabled = _building.type.cost == 0
	_sell.text = "Verkopen  +$%d" % RepairSystem.get_sell_value(_building)


static func describe(building: Building) -> String:
	var text: String = "Conditie %d / %d" % [
		ceili(building.combat.health), roundi(building.type.max_health)
	]
	if building.type.weapon != null:
		text += "\n%s, bereik %.1f" % [
			building.type.weapon.display_name, building.type.weapon.attack_range
		]
	if can_rally(building):
		text += "\nRechtsklik op de kaart: verzamelpunt"
	return text


static func can_rally(building: Building) -> bool:
	return building.type.produces in [
		ProductType.Category.INFANTRY, ProductType.Category.VEHICLE
	]


func _add_button(parent: Node, action: Callable) -> Button:
	var button: Button = Button.new()
	UiStyle.apply_to_button(button, 21)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
