class_name BuildPanel
extends PanelContainer
## Bouwmenu rechts in beeld: geld, stroom en alles wat de speler kan maken.

signal product_chosen(type: ProductType)
signal product_cancelled(type: ProductType)

const WIDTH: float = 326.0
const COLUMNS: int = 3
const BACKGROUND: Color = Color(0.12, 0.14, 0.1, 0.95)
const BORDER: Color = Color(0.36, 0.4, 0.29)
const MONEY_COLOR: Color = Color(0.98, 0.85, 0.42)
const POWER_COLOR: Color = Color(0.55, 0.92, 0.45)
const LOW_POWER_COLOR: Color = Color(1.0, 0.45, 0.35)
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
	_credits = _add_label(column, 34, MONEY_COLOR)
	_power = _add_label(column, 18, POWER_COLOR)
	for category: ProductType.Category in SECTIONS:
		_add_section(column, SECTIONS[category], faction.get_products(category))


func refresh(simulation: Simulation, team: Entity.Team) -> void:
	var state: TeamState = simulation.teams[team]
	_credits.text = "$ %d" % state.credits
	_power.text = "Stroom %d / %d" % [state.power_used, state.power_produced]
	if state.has_low_power():
		_power.text += "  TEKORT: halve snelheid"
	_power.modulate = LOW_POWER_COLOR if state.has_low_power() else Color.WHITE
	for button: ProductButton in _buttons:
		button.refresh(simulation, team)


func _add_section(column: VBoxContainer, title: String, products: Array[ProductType]) -> void:
	_add_label(column, 18, Color(0.75, 0.78, 0.66)).text = title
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
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _apply_style() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.border_color = BORDER
	style.border_width_left = 3
	style.set_content_margin_all(14.0)
	add_theme_stylebox_override("panel", style)
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
