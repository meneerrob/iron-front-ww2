class_name BuildPanel
extends PanelContainer
## Bouwmenu rechts in beeld: geld, stroom en alles wat de speler kan maken.

signal product_chosen(type: ProductType)
signal product_cancelled(type: ProductType)

const WIDTH: float = 326.0
const COLUMNS: int = 3
const SECTIONS: Dictionary[ProductType.Category, String] = {
	ProductType.Category.BUILDING: "Gebouwen",
	ProductType.Category.INFANTRY: "Infanterie",
	ProductType.Category.VEHICLE: "Voertuigen",
}

var _credits: Label
var _power: Label
var _buttons: Array[ProductButton] = []


func setup(faction: Faction) -> void:
	_apply_style()
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	_credits = UiStyle.create_title("", 36)
	column.add_child(_credits)
	_power = _add_label(column, 19, UiStyle.TEXT)
	for category: ProductType.Category in SECTIONS:
		_add_section(column, SECTIONS[category], faction.get_products(category))


func refresh(simulation: Simulation, team: Entity.Team) -> void:
	var state: TeamState = simulation.teams[team]
	_credits.text = "$ %d" % state.credits
	_power.text = "Stroom %d / %d" % [state.power_used, state.power_produced]
	if state.has_low_power():
		_power.text += "  TEKORT: halve snelheid"
	_power.modulate = UiStyle.BAD if state.has_low_power() else UiStyle.GOOD
	for button: ProductButton in _buttons:
		button.refresh(simulation, team)


func _add_section(column: VBoxContainer, title: String, products: Array[ProductType]) -> void:
	_add_label(column, 19, UiStyle.TEXT_DIM).text = title
	var grid: GridContainer = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for product: ProductType in products:
		var button: ProductButton = ProductButton.new()
		button.setup(product)
		button.chosen.connect(product_chosen.emit)
		button.cancelled.connect(product_cancelled.emit)
		grid.add_child(button)
		_buttons.append(button)


func _add_label(parent: Node, font_size: int, color: Color) -> Label:
	var label: Label = UiStyle.create_label("", font_size, color)
	parent.add_child(label)
	return label


func _apply_style() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel())
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
