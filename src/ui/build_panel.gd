class_name BuildPanel
extends PanelContainer
## Bouwmenu rechts in beeld: geld, stroom en alles wat de speler kan maken.

signal product_chosen(type: ProductType)
signal product_cancelled(type: ProductType)

const WIDTH: float = 326.0
const SECTIONS: Dictionary[ProductType.Category, String] = {
	ProductType.Category.BUILDING: "Gebouwen",
	ProductType.Category.INFANTRY: "Infanterie",
	ProductType.Category.VEHICLE: "Voertuigen",
}

const ICONS: Dictionary[ProductType.Category, Texture2D] = {
	ProductType.Category.BUILDING: preload("res://assets/ui/icon_building.png"),
	ProductType.Category.INFANTRY: preload("res://assets/ui/icon_infantry.png"),
	ProductType.Category.VEHICLE: preload("res://assets/ui/icon_vehicle.png"),
}
const CREDITS_ICON: Texture2D = preload("res://assets/ui/icon_credits.png")
const POWER_ICON: Texture2D = preload("res://assets/ui/icon_power.png")

var _credits: Label
var _power: Label
var _power_bar: ProgressBar
var _power_icon: TextureRect
var _shortage: Label
var _sections: Array[BuildSection] = []
var _room: float = 0.0


func setup(faction: Faction) -> void:
	_apply_style()
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	add_child(column)
	column.add_child(_create_stores())
	for category: ProductType.Category in SECTIONS:
		_add_section(column, category, faction.get_products(category))


func refresh(simulation: Simulation, team: Entity.Team) -> void:
	var state: TeamState = simulation.teams[team]
	_credits.text = str(state.credits)
	var is_short: bool = state.has_low_power()
	var color: Color = UiStyle.BAD if is_short else UiStyle.GOOD
	_power.text = "%d / %d" % [state.power_used, state.power_produced]
	_power.add_theme_color_override("font_color", color)
	_shortage.visible = is_short
	_power_bar.visible = not is_short
	_power_icon.modulate = color
	_power_bar.max_value = maxf(state.power_produced, 1.0)
	_power_bar.value = state.power_used
	var room: float = get_viewport_rect().size.y - Minimap.SIZE.y
	var needs_fitting: bool = room != _room
	_room = room
	for section: BuildSection in _sections:
		needs_fitting = section.refresh(simulation, team) or needs_fitting
	if needs_fitting:
		_fit()


## Maakt de knoppen lager als de onderste rij anders achter de minimap valt.
func _fit() -> void:
	for height: float in ProductButton.HEIGHTS:
		_set_button_height(height)
		if get_combined_minimum_size().y <= _room + 1.0:
			break
	reset_size()


func _set_button_height(height: float) -> void:
	for section: BuildSection in _sections:
		section.set_button_height(height)


func _add_section(
	column: VBoxContainer, category: ProductType.Category, products: Array[ProductType]
) -> void:
	column.add_child(UiStyle.create_header(SECTIONS[category], ICONS[category]))
	var section: BuildSection = BuildSection.new()
	section.setup(products)
	section.product_chosen.connect(product_chosen.emit)
	section.product_cancelled.connect(product_cancelled.emit)
	column.add_child(section)
	_sections.append(section)


## Verdiept vak met geld links en stroom rechts.
func _create_stores() -> PanelContainer:
	var stores: PanelContainer = PanelContainer.new()
	stores.add_theme_stylebox_override("panel", UiStyle.create_inset(10.0))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	stores.add_child(row)
	row.add_child(UiStyle.create_icon(CREDITS_ICON, 30.0))
	_credits = UiStyle.create_title("", 29)
	_credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_credits)
	_power_icon = UiStyle.create_icon(POWER_ICON, 24.0)
	row.add_child(_power_icon)
	var power: VBoxContainer = VBoxContainer.new()
	power.alignment = BoxContainer.ALIGNMENT_CENTER
	power.add_theme_constant_override("separation", 1)
	power.custom_minimum_size.x = 92.0
	row.add_child(power)
	_power = UiStyle.create_label("", 16)
	power.add_child(_power)
	_power_bar = UiStyle.create_bar(UiStyle.GOOD, 9.0)
	power.add_child(_power_bar)
	_shortage = UiStyle.create_label("halve snelheid", 14, UiStyle.BAD)
	power.add_child(_shortage)
	return stores


func _apply_style() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel())
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -WIDTH
	mouse_filter = Control.MOUSE_FILTER_STOP
