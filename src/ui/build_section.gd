class_name BuildSection
extends VBoxContainer
## Groep in het bouwmenu: eerst grote knoppen voor wat de speler kan maken, daaronder
## klein wat nog op slot zit.

signal product_chosen(type: ProductType)
signal product_cancelled(type: ProductType)

const COLUMNS: int = 3
const LOCKED_COLUMNS: int = 6
const GAP: int = 5

var _buttons: Array[ProductButton] = []
var _open: GridContainer
var _locked: GridContainer


func setup(products: Array[ProductType]) -> void:
	add_theme_constant_override("separation", GAP)
	_open = _add_grid(COLUMNS)
	_locked = _add_grid(LOCKED_COLUMNS)
	for product: ProductType in products:
		var button: ProductButton = ProductButton.new()
		button.setup(product)
		button.chosen.connect(product_chosen.emit)
		button.cancelled.connect(product_cancelled.emit)
		_open.add_child(button)
		_buttons.append(button)


func set_compact(is_compact: bool) -> void:
	for button: ProductButton in _buttons:
		button.is_compact = is_compact


## Geeft true als er knoppen zijn verhuisd, dus als de hoogte kan veranderen.
func refresh(simulation: Simulation, team: Entity.Team) -> bool:
	var is_moved: bool = false
	for button: ProductButton in _buttons:
		button.refresh(simulation, team)
		is_moved = is_moved or button.get_parent() != _get_grid(button)
	if is_moved:
		_arrange()
	return is_moved


## Verdeelt de knoppen opnieuw; binnen een rij blijft de volgorde altijd gelijk.
func _arrange() -> void:
	for button: ProductButton in _buttons:
		button.get_parent().remove_child(button)
		_get_grid(button).add_child(button)
	_open.visible = _open.get_child_count() > 0
	_locked.visible = _locked.get_child_count() > 0


func _get_grid(button: ProductButton) -> GridContainer:
	return _locked if button.is_locked() else _open


func _add_grid(columns: int) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", GAP + (1 if columns == COLUMNS else 0))
	grid.add_theme_constant_override("v_separation", GAP)
	add_child(grid)
	return grid
