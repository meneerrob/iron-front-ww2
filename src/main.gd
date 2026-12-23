extends Node2D
## Zet de testkaart klaar en verbindt de onderdelen met elkaar.

## Na een hapering hoogstens zoveel tikken inhalen.
const MAX_TICKS_PER_FRAME: int = 4

@export var terrain_catalog: TerrainCatalog

var simulation: Simulation
var selection: Selection = Selection.new()

var _tick_time: float = 0.0

@onready var _terrain_layer: TerrainLayer = $World/TerrainLayer
@onready var _object_layer: ObjectLayer = $World/ObjectLayer
@onready var _cell_highlight: CellHighlight = $World/CellHighlight
@onready var _order_marker: OrderMarker = $World/OrderMarker
@onready var _selection_input: SelectionInput = $World/SelectionInput
@onready var _command_input: CommandInput = $World/CommandInput
@onready var _effects: EffectsView = $Effects
@onready var _cell_cursor: CellCursor = $CellCursor
@onready var _camera: RtsCamera = $Camera
@onready var _cell_info_label: CellInfoLabel = $UI/CellInfoLabel

@onready var _stress_test: StressTest = $StressTest
@onready var _stress_label: Label = $UI/StressTestLabel


func _ready() -> void:
	var map: MapData = TestMapBuilder.build(terrain_catalog)
	_terrain_layer.show_map(map)
	_add_obstacles(map)
	simulation = Simulation.new(map)
	simulation.unit_died.connect(_on_unit_died)
	_effects.setup(simulation, _object_layer)
	for unit: Unit in TestScenario.create_units():
		add_unit(unit)
	_camera.setup(map.size)
	_selection_input.setup(selection, simulation)
	_command_input.setup(selection, simulation)
	_stress_test.setup(simulation, add_unit, _stress_label)
	selection.changed.connect(_on_selection_changed)
	_command_input.command_issued.connect(_on_command_issued)
	_cell_cursor.hovered_cell_changed.connect(_on_hovered_cell_changed)


func _process(delta: float) -> void:
	var longest: float = Simulation.TICK_SECONDS * MAX_TICKS_PER_FRAME
	_tick_time = minf(_tick_time + delta, longest)
	while _tick_time >= Simulation.TICK_SECONDS:
		_tick_time -= Simulation.TICK_SECONDS
		simulation.tick()
	var weight: float = _tick_time / Simulation.TICK_SECONDS
	_object_layer.update_units(weight)
	_effects.update(weight)


func add_unit(unit: Unit) -> void:
	if simulation.add_unit(unit):
		_object_layer.add_unit(unit)
	else:
		push_error("Geen plaats voor %s op %s" % [unit.type.display_name, unit.get_cell()])


func _add_obstacles(map: MapData) -> void:
	for obstacle: Obstacle in TestScenario.create_obstacles():
		if map.add_obstacle(obstacle):
			_object_layer.add_obstacle(obstacle)
		else:
			push_error("Geen plaats voor %s op %s" % [obstacle.type.display_name, obstacle.cell])


func _on_selection_changed() -> void:
	_object_layer.show_selection(selection.get_units())


func _on_command_issued(command: Command) -> void:
	simulation.execute(command)
	if command is MoveCommand:
		_order_marker.show_at((command as MoveCommand).goal, OrderMarker.MOVE_COLOR)
	elif command is AttackCommand:
		var target: Unit = (command as AttackCommand).target
		_order_marker.show_at(target.get_cell(), OrderMarker.ATTACK_COLOR)


func _on_unit_died(unit: Unit) -> void:
	selection.remove(unit)
	_effects.add_wreck(unit, _object_layer.remove_unit(unit))


func _on_hovered_cell_changed(cell: Vector2i) -> void:
	_cell_info_label.show_cell(simulation.map, cell)
	if simulation.map.is_in_bounds(cell):
		_cell_highlight.show_cell(cell)
	else:
		_cell_highlight.hide()
