extends Node2D
## Zet het scenario klaar en verbindt de onderdelen met elkaar.

## Na een hapering hoogstens zoveel tikken inhalen.
const MAX_TICKS_PER_FRAME: int = 4
const PLAYER: Entity.Team = Entity.Team.PLAYER

@export var terrain_catalog: TerrainCatalog
@export var faction: Faction

## Kan vóór het toevoegen aan de scene vervangen worden, bijvoorbeeld in tests.
var scenario: Scenario = BaseScenario.new()
var simulation: Simulation
var selection: Selection = Selection.new()

var _enemy: AiPlayer
var _tick_time: float = 0.0
var _play_seconds: float = 0.0
var _is_over: bool = false

@onready var _terrain_layer: TerrainLayer = $World/TerrainLayer
@onready var _track_marks: TrackMarks = $World/TrackMarks
@onready var _ground_details: GroundDetails = $World/GroundDetails
@onready var _object_layer: ObjectLayer = $World/ObjectLayer
@onready var _cell_highlight: CellHighlight = $World/CellHighlight
@onready var _order_marker: OrderMarker = $World/OrderMarker
@onready var _selection_input: SelectionInput = $World/SelectionInput
@onready var _command_input: CommandInput = $World/CommandInput
@onready var _building_placer: BuildingPlacer = $World/BuildingPlacer
@onready var _effects: EffectsView = $Effects
@onready var _cell_cursor: CellCursor = $CellCursor
@onready var _camera: RtsCamera = $Camera
@onready var _cell_info_label: CellInfoLabel = $UI/CellInfoLabel
@onready var _build_panel: BuildPanel = $UI/BuildPanel
@onready var _alert_label: AlertLabel = $UI/AlertLabel
@onready var _end_screen: EndScreen = $UI/EndScreen
@onready var _stress_test: StressTest = $StressTest
@onready var _stress_label: Label = $UI/StressTestLabel


func _ready() -> void:
	var map: MapData = TestMapBuilder.build(terrain_catalog)
	_terrain_layer.show_map(map)
	_ground_details.setup(map)
	for scenery: Obstacle in TestMapBuilder.create_scenery():
		_object_layer.add_obstacle(scenery)
	simulation = Simulation.new(map)
	_effects.setup(simulation, _object_layer, _object_layer.ground)
	_track_marks.dust_raised.connect(_effects.add_dust)
	simulation.unit_added.connect(_object_layer.add_unit)
	simulation.unit_died.connect(_on_unit_died)
	_load_scenario()
	simulation.building_added.connect(_object_layer.add_building.bind(true))
	simulation.building_destroyed.connect(_on_building_destroyed)

	simulation.combat.entity_damaged.connect(_on_entity_damaged)
	simulation.team_defeated.connect(_on_team_defeated)
	_end_screen.restart_requested.connect(get_tree().reload_current_scene)
	if scenario.get_enemy_profile() != null:
		_enemy = AiPlayer.new(simulation, Entity.Team.ENEMY, scenario.get_enemy_profile())

	_camera.setup(map.size, scenario.get_start_cell())
	_selection_input.setup(selection, simulation)
	_command_input.setup(selection, simulation)
	_building_placer.setup(simulation)
	_build_panel.setup(faction)
	_stress_test.setup(simulation, _stress_label)
	selection.changed.connect(_on_selection_changed)
	_command_input.command_issued.connect(_on_command_issued)
	_building_placer.placement_chosen.connect(_on_placement_chosen)
	_build_panel.product_chosen.connect(_on_product_chosen)
	_build_panel.product_cancelled.connect(_on_product_cancelled)
	_cell_cursor.hovered_cell_changed.connect(_on_hovered_cell_changed)


func _process(delta: float) -> void:
	var longest: float = Simulation.TICK_SECONDS * MAX_TICKS_PER_FRAME
	_tick_time = minf(_tick_time + delta, longest)
	while _tick_time >= Simulation.TICK_SECONDS:
		_tick_time -= Simulation.TICK_SECONDS
		simulation.tick()
		_play_seconds += Simulation.TICK_SECONDS
		# De prestatietest geeft zelf bevelen aan beide legers.
		if _enemy != null and not _is_over and not _stress_test.is_running:
			_enemy.tick()
	var weight: float = _tick_time / Simulation.TICK_SECONDS
	_object_layer.update(weight)
	_effects.update(weight)
	_track_marks.update(simulation.units)
	_build_panel.refresh(simulation, PLAYER)


func _load_scenario() -> void:
	simulation.teams[PLAYER].credits = scenario.get_start_credits()
	for obstacle: Obstacle in scenario.create_obstacles():
		if simulation.map.add_obstacle(obstacle):
			_object_layer.add_obstacle(obstacle)
		else:
			push_error("Geen plaats voor %s op %s" % [obstacle.type.display_name, obstacle.cell])
	for point: SupplyPoint in scenario.create_supply_points():
		if simulation.add_supply_point(point):
			_object_layer.add_supply_point(point)
		else:
			push_error("Geen plaats voor voorraad op %s" % point.cell)
	for building: Building in scenario.create_buildings():
		if simulation.add_building(building):
			_object_layer.add_building(building, false)
		else:
			push_error("Geen plaats voor %s op %s" % [building.type.display_name, building.cell])
	for unit: Unit in scenario.create_units():
		if not simulation.add_unit(unit):
			push_error("Geen plaats voor %s op %s" % [unit.type.display_name, unit.get_cell()])


func _on_selection_changed() -> void:
	_object_layer.show_selection(selection.get_units())


func _on_command_issued(command: Command) -> void:
	simulation.execute(command)
	if command is MoveCommand:
		_order_marker.show_at((command as MoveCommand).goal, OrderMarker.MOVE_COLOR)
	elif command is AttackCommand:
		var target: Entity = (command as AttackCommand).target
		_order_marker.show_at(Vector2i(target.position.round()), OrderMarker.ATTACK_COLOR)
	elif command is HarvestCommand and (command as HarvestCommand).source != null:
		_order_marker.show_at((command as HarvestCommand).source.cell, OrderMarker.MOVE_COLOR)


## Een gebouw dat klaar is, wordt geplaatst in plaats van opnieuw gebouwd.
func _on_product_chosen(type: ProductType) -> void:
	if type is BuildingType and simulation.production.get_ready_building(PLAYER) == type:
		_building_placer.start(type as BuildingType)
	else:
		simulation.execute(ProductionCommand.new(PLAYER, type))


func _on_product_cancelled(type: ProductType) -> void:
	_building_placer.stop()
	simulation.execute(ProductionCommand.new(PLAYER, type, true))


func _on_placement_chosen(cell: Vector2i) -> void:
	simulation.execute(PlaceBuildingCommand.new(PLAYER, cell))


func _on_unit_died(unit: Unit) -> void:
	selection.remove(unit)
	_track_marks.remove(unit)
	_effects.add_wreck(unit, _object_layer.remove_unit(unit))


func _on_building_destroyed(building: Building) -> void:
	_effects.add_building_explosion(building)
	_object_layer.remove_building(building)


func _on_entity_damaged(victim: Entity) -> void:
	var is_truck: bool = victim is Unit and (victim as Unit).harvest != null
	if victim.team == PLAYER and (victim is Building or is_truck):
		_alert_label.alert("Vrachtwagen onder vuur!" if is_truck else "Je basis wordt aangevallen!")


func _on_team_defeated(team: Entity.Team) -> void:
	if not _is_over:
		_is_over = true
		_end_screen.show_result(team != PLAYER, _play_seconds)


func _on_hovered_cell_changed(cell: Vector2i) -> void:
	_cell_info_label.show_cell(simulation.map, cell)
	if simulation.map.is_in_bounds(cell):
		_cell_highlight.show_cell(cell)
	else:
		_cell_highlight.hide()
