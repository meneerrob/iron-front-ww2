extends Node2D
## Zet het scenario klaar en verbindt de onderdelen met elkaar.

## Na een hapering hoogstens zoveel tikken inhalen.
const MAX_TICKS_PER_FRAME: int = 4
const PLAYER: Entity.Team = Entity.Team.PLAYER
const CAPTURE_NEWS: Dictionary[ObstacleType.Service, String] = {
	ObstacleType.Service.HARBOUR: "Haven veroverd: 300 credits per minuut",
	ObstacleType.Service.HOSPITAL: "Hospitaal veroverd: geneest infanterie in de buurt",
	ObstacleType.Service.GARAGE: "Garage veroverd: repareert voertuigen in de buurt",
}

@export var terrain_catalog: TerrainCatalog
@export var faction: Faction

## Kan vóór het toevoegen aan de scene vervangen worden, bijvoorbeeld in tests.
var scenario: Scenario = GameSession.create_scenario()
## Een opgeslagen spel om verder te spelen, of leeg voor een nieuw spel.
var saved_game: Dictionary = GameSession.take_saved_game()
var simulation: Simulation
var selection: Selection = Selection.new()

var _enemy: AiPlayer
var _mission: MissionRunner
var _report: BattleReport
var _guide: TutorialGuide
var _crops: CropField = CropField.new()
var _alarm: AttackAlarm = AttackAlarm.new()
## Plek van de laatste waarschuwing; de spatiebalk springt erheen.
var _last_alert: Vector2 = Vector2.INF
var _tick_time: float = 0.0
var _saver: GameSaver = GameSaver.new()
var _is_over: bool = false
var _had_warning: bool = false

@onready var _terrain_layer: TerrainLayer = $World/TerrainLayer
@onready var _outskirts: Outskirts = $World/Outskirts
@onready var _track_marks: TrackMarks = $World/TrackMarks
@onready var _ground_details: GroundDetails = $World/GroundDetails
@onready var _ground_props: GroundProps = $World/GroundProps
@onready var _object_layer: ObjectLayer = $World/ObjectLayer
@onready var _cell_highlight: CellHighlight = $World/CellHighlight
@onready var _order_marker: OrderMarker = $World/OrderMarker
@onready var _order_path: OrderPath = $World/OrderPath
@onready var _selection_input: SelectionInput = $World/SelectionInput
@onready var _command_input: CommandInput = $World/CommandInput
@onready var _building_placer: BuildingPlacer = $World/BuildingPlacer
@onready var _effects: EffectsView = $Effects
@onready var _cell_cursor: CellCursor = $CellCursor
@onready var _camera: RtsCamera = $Camera
@onready var _atmosphere: Atmosphere = $Atmosphere
@onready var _cell_info_label: CellInfoLabel = $UI/CellInfoLabel
@onready var _build_info_label: Label = $UI/BuildInfoLabel
@onready var _minimap: Minimap = $UI/Minimap
@onready var _selection_panel: SelectionPanel = $UI/SelectionPanel
@onready var _objective_panel: ObjectivePanel = $UI/ObjectivePanel
@onready var _briefing_panel: BriefingPanel = $UI/BriefingPanel
@onready var _pause_menu: PauseMenu = $UI/PauseMenu
@onready var _building_panel: BuildingPanel = $UI/BuildingPanel
@onready var _building_marker: BuildingMarker = $World/BuildingMarker
@onready var _battle_sound: BattleSound = $World/BattleSound
@onready var _build_panel: BuildPanel = $UI/BuildPanel
@onready var _alert_feed: AlertFeed = $UI/AlertFeed
@onready var _radio_panel: RadioPanel = $UI/RadioPanel
@onready var _tutorial_panel: TutorialPanel = $UI/TutorialPanel
@onready var _air_panel: SupportPanel = $UI/AirSupportPanel
@onready var _strafe_panel: SupportPanel = $UI/StrafePanel
@onready var _artillery_panel: SupportPanel = $UI/ArtilleryPanel
@onready var _status_panel: StatusPanel = $UI/StatusPanel
@onready var _end_screen: EndScreen = $UI/EndScreen
@onready var _stress_test: StressTest = $StressTest
@onready var _stress_label: Label = $UI/StressTestLabel


func _ready() -> void:
	GameSettings.load_from_disk()
	var reader: SimulationReader = null
	if saved_game.is_empty():
		simulation = ScenarioLoader.create_simulation(scenario, terrain_catalog)
	else:
		reader = SimulationReader.new(saved_game["simulation"])
		simulation = reader.create_simulation(scenario, terrain_catalog)
	_mission = MissionRunner.new(scenario, simulation)
	_report = BattleReport.new(simulation)
	_show_world()
	_connect_simulation()
	var profile: AiProfile = scenario.create_enemy_profile()
	if profile != null:
		_enemy = AiPlayer.new(simulation, Entity.Team.ENEMY, profile, scenario)
		# Elk nieuw gevecht verloopt anders; een opgeslagen spel houdt zijn eigen getal.
		_enemy.army.dice = randi()
	_camera.setup(simulation.map.size, scenario.get_start_cell())
	_atmosphere.setup(scenario.get_mood(), _camera)
	_add_ground_mist()
	_selection_input.setup(selection, simulation)
	_command_input.setup(selection, simulation)
	_building_placer.setup(simulation)
	_build_panel.setup(
		faction.limited_to(scenario.get_available_products()).without(scenario.get_later_products())
	)
	_build_panel.visible = scenario.can_build()
	if simulation.artillery.has_ship:
		_artillery_panel.rename(
			"Schip (H)", "Klik daarna op de kaart: het schip voor de kust beschiet die plek"
		)
	_build_panel.refresh(simulation, PLAYER)
	_minimap.setup(simulation, _camera)
	_guide = TutorialGuide.new(scenario.create_tutorial(), simulation, selection, _camera)
	add_child(_saver)
	_saver.setup(scenario, simulation, _enemy, _mission, _guide, selection, _camera)
	_saver.report = _report
	if reader != null:
		_saver.restore(saved_game, reader)
		saved_game = {}
	_pause_menu.setup(_saver, scenario, _mission)
	_objective_panel.setup(_mission.objectives)
	_tutorial_panel.setup(_guide)
	_battle_sound.setup(simulation)
	_stress_test.setup(simulation, _stress_label, scenario is TestScenario)
	_connect_input()
	UiSound.play_loop(UiSound.AMBIENCE, GameSettings.MUSIC_BUS)
	if reader == null and not scenario.get_briefing().is_empty():
		_briefing_panel.open(scenario, _mission.objectives)


func _process(delta: float) -> void:
	var longest: float = Simulation.TICK_SECONDS * MAX_TICKS_PER_FRAME
	_tick_time = minf(_tick_time + delta, longest)
	while _tick_time >= Simulation.TICK_SECONDS:
		_tick_time -= Simulation.TICK_SECONDS
		simulation.tick()
		# De prestatietest geeft zelf bevelen aan beide legers.
		if not _is_over and not _stress_test.is_running:
			if _enemy != null:
				_enemy.tick()
			_mission.tick()
			_report.tick()
		_saver.is_blocked = _is_over or _stress_test.is_running
		_saver.advance(Simulation.TICK_SECONDS)
	var weight: float = _tick_time / Simulation.TICK_SECONDS
	_object_layer.update(weight)
	_object_layer.show_captures(simulation.captures.points)
	_object_layer.show_bridge_work(simulation.bridges)
	_show_base_life()
	_effects.update(weight)
	_object_layer.light_up(_effects.get_planes())
	_track_marks.update(simulation.units)
	_crops.update(simulation.units)
	_build_panel.refresh(simulation, PLAYER)
	_selection_panel.refresh()
	_order_path.update(selection.get_units())
	_building_panel.refresh()
	_refresh_support()
	_minimap.is_advancing = _command_input.is_advancing
	_guide.update()
	_update_status()


func _refresh_support() -> void:
	var state: TeamState = simulation.teams[PLAYER]
	var has_air: bool = simulation.air.is_available(PLAYER)
	var cooldown: float = simulation.air.get_cooldown(PLAYER)
	_strafe_panel.refresh(has_air, state.air_wait, cooldown)
	# Alleen op de bovenste knop, want de twee delen één wachttijd.
	var planes: int = state.count_aircraft()
	_air_panel.set_note("" if planes == 0 else "Toestellen: %d, wachttijd %d s" % [planes, cooldown])
	if _air_panel.refresh(has_air, state.air_wait, cooldown):
		_alert_feed.announce("Luchtsteun gereed")
	var has_guns: bool = simulation.artillery.is_available(PLAYER)
	if _artillery_panel.refresh(has_guns, state.artillery_wait, ArtillerySupport.COOLDOWN):
		var has_ship: bool = simulation.artillery.has_ship
		_alert_feed.announce("Scheepsgeschut gereed" if has_ship else "Houwitsers gereed")
	# De zichtbare knoppen staan zonder gat op elkaar.
	var row: int = 0
	for panel: SupportPanel in [_artillery_panel, _strafe_panel, _air_panel]:
		if panel.visible:
			panel.move_to_row(row)
			row += 1


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if event.is_action_pressed("ui_cancel") or (
		PauseMenu.is_pause_key(event) and not _stress_test.is_enabled
	):
		_pause_menu.open()
	elif key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F3:
		_build_info_label.visible = not _build_info_label.visible
		_cell_info_label.visible = _build_info_label.visible
	elif key != null and key.pressed and key.physical_keycode == KEY_SPACE:
		if _last_alert != Vector2.INF:
			_camera.center_on(_last_alert)


## Licht brandt alleen met genoeg stroom, en gelast wordt er alleen tijdens productie.
func _show_base_life() -> void:
	_show_aircraft()
	for state: TeamState in simulation.teams.values():
		for building: Building in state.buildings:
			var is_busy: bool = false
			if building.type.produces != ProductType.Category.NONE:
				var queue: ProductionQueue = simulation.production.get_queue(
					building.team, building.type.produces
				)
				is_busy = queue.get_current() != null and not queue.is_ready
			_object_layer.show_building_life(building, not state.has_low_power(), is_busy)


## Wie een aanval uitvoert, staat zolang niet op zijn plek.
func _show_aircraft() -> void:
	for plane: Building in simulation.teams[PLAYER].get_aircraft():
		_object_layer.show_aircraft(plane, not plane.is_flying())


func _show_world() -> void:
	Season.change_to(scenario.get_season())
	_object_layer.setup(simulation.map)
	_terrain_layer.show_map(simulation.map, scenario.get_paint(), scenario.has_calm_water())
	_ground_details.setup(simulation.map)
	_ground_props.setup(simulation.map)
	var obstacles: Array[Obstacle] = scenario.create_scenery() + simulation.map.obstacles
	for obstacle: Obstacle in obstacles:
		_object_layer.add_obstacle(obstacle)
	add_child(_crops)
	_crops.setup(simulation.map, scenario.get_paint(), _object_layer)
	_outskirts.setup(simulation.map, _terrain_layer.material, scenario.get_mood())
	_outskirts.add_scenery(obstacles, _object_layer)
	for bridge: Rect2i in simulation.blown_bridges:
		_object_layer.break_bridge(bridge)
	for point: SupplyPoint in simulation.supply_points:
		_object_layer.add_supply_point(point)
	for state: TeamState in simulation.teams.values():
		for building: Building in state.buildings:
			_object_layer.add_building(building, false)
	for unit: Unit in simulation.units:
		_object_layer.add_unit(unit)
	for craft: LandingCraft in simulation.landing.crafts:
		_object_layer.add_landing_craft(craft)
	for train: Train in simulation.trains.trains:
		_object_layer.add_train(train)


func _add_ground_mist() -> void:
	var mood: Mood = scenario.get_mood()
	if mood.ground_mist <= 0.0:
		return
	var mist: GroundMist = GroundMist.new()
	mist.name = "GroundMist"
	add_child(mist)
	mist.setup(simulation.map.size, mood, _object_layer)
	_effects.light_flashed.connect(mist.add_light)


func _connect_simulation() -> void:
	_effects.setup(simulation, _object_layer, _object_layer.ground)
	_track_marks.dust_raised.connect(_effects.add_dust)
	simulation.unit_added.connect(_on_unit_added)
	simulation.unit_died.connect(_on_unit_died)
	simulation.unit_boarded.connect(_on_unit_boarded)
	simulation.unit_disembarked.connect(_object_layer.add_unit)
	simulation.garrisons.unit_entered.connect(_on_garrison_changed)
	simulation.garrisons.unit_left.connect(_on_garrison_changed)
	simulation.combat.ambush.ambush_revealed.connect(_on_ambush_revealed)
	simulation.building_added.connect(_on_building_added)
	simulation.building_destroyed.connect(_on_building_destroyed)
	simulation.building_sold.connect(_on_building_sold)
	simulation.aircraft_lost.connect(_forget_building)
	simulation.attack_detected.connect(_on_attack_detected)
	simulation.obstacle_destroyed.connect(_on_obstacle_destroyed)
	simulation.bridge_blown.connect(_on_bridge_blown)
	simulation.bridge_restored.connect(_on_bridge_restored)
	simulation.captures.captured.connect(_on_captured)
	simulation.combat.shot_fired.connect(
		func(shooter: Entity, _target: Entity) -> void: _object_layer.show_shot(shooter)
	)
	simulation.gun_fired.connect(_object_layer.show_shot)
	_effects.ground_shaken.connect(_camera.shake)
	_effects.ground_shaken.connect(_on_ground_shaken)
	simulation.production.building_ready.connect(_on_building_ready)
	simulation.construction.site_abandoned.connect(_on_site_abandoned)
	simulation.combat.entity_damaged.connect(_on_entity_damaged)
	simulation.team_defeated.connect(_on_team_defeated)
	simulation.landing.craft_added.connect(_object_layer.add_landing_craft)
	simulation.landing.craft_removed.connect(_object_layer.remove_landing_craft)
	simulation.air.raid_announced.connect(_on_raid_announced)
	simulation.trains.train_added.connect(_on_train_added)
	simulation.trains.train_removed.connect(_object_layer.remove_train)
	_mission.objective_reached.connect(_on_objective_reached)
	_mission.message_sent.connect(_radio_panel.say)
	_mission.finished.connect(_finish)


func _connect_input() -> void:
	selection.changed.connect(_on_selection_changed)
	_command_input.command_issued.connect(_on_command_issued)
	_building_placer.placement_chosen.connect(_on_placement_chosen)
	_build_panel.product_chosen.connect(_on_product_chosen)
	_build_panel.product_cancelled.connect(_on_product_cancelled)
	_cell_cursor.hovered_cell_changed.connect(_on_hovered_cell_changed)
	_selection_input.group_focused.connect(_camera.center_on)
	_minimap.order_requested.connect(_command_input.move_to)
	_minimap.advance_requested.connect(_command_input.advance_to)
	_selection_panel.type_chosen.connect(_on_type_chosen)
	_selection_panel.advance_requested.connect(_command_input.start_advance)
	_selection_panel.unload_requested.connect(_command_input.unload)
	_selection_panel.stop_requested.connect(_command_input.stop_units)
	_selection_panel.can_work_on_bridges = simulation.bridges.is_enabled
	_selection_panel.bridge_requested.connect(_command_input.start_bridge)
	_selection_panel.hold_requested.connect(_command_input.stop_units.bind(true))
	_air_panel.support_requested.connect(_command_input.start_strike)
	_strafe_panel.support_requested.connect(_command_input.start_strafing)
	_artillery_panel.support_requested.connect(_command_input.start_artillery)
	_building_panel.repair_requested.connect(_on_repair_requested)
	_building_panel.sell_requested.connect(_on_sell_requested)
	for panel: MenuPanel in [_end_screen, _pause_menu]:
		panel.connect("restart_requested", GameSession.restart.bind(get_tree()))
		panel.connect("menu_requested", _on_menu_requested)
	_end_screen.next_requested.connect(_start_next_mission)
	_end_screen.verdict_given.connect(BattleArchive.judge)
	_pause_menu.briefing_requested.connect(
		func() -> void: _briefing_panel.open(scenario, _mission.objectives, true)
	)
	_briefing_panel.closed.connect(_pause_menu.open)


## Wie midden in een gevecht weggaat, kan later verder.
func _on_menu_requested() -> void:
	_saver.save_automatically()
	GameSession.open_menu(get_tree())


func _update_status() -> void:
	var status: MissionStatus = null if _is_over else _mission.get_status()
	_status_panel.show_status(status)
	var is_warning: bool = status != null and status.is_warning
	if is_warning and not _had_warning:
		_alert_feed.warn(status.title)
		UiSound.play(UiSound.ALERT)
	_had_warning = is_warning


func _start_next_mission() -> void:
	GameSession.start(get_tree(), Campaign.get_next(scenario.get_key()), scenario.difficulty)


func _on_objective_reached(_objective: Objective) -> void:
	_objective_panel.refresh()
	UiSound.play(UiSound.OBJECTIVE)


func _on_selection_changed() -> void:
	_object_layer.show_selection(selection.get_units())
	_selection_panel.show_units(selection.get_units())
	_building_panel.show_building(selection.building)
	_building_marker.show_building(selection.building, simulation.teams[PLAYER])
	_command_input.stop_advance()
	if not selection.is_empty() or selection.building != null:
		UiSound.play(UiSound.SELECT)


func _on_type_chosen(type: UnitType) -> void:
	selection.replace(
		selection.get_units().filter(func(unit: Unit) -> bool: return unit.type == type)
	)


func _on_command_issued(command: Command) -> void:
	simulation.execute(command)
	_guide.report_command(command)
	UiSound.play(UiSound.ORDER)
	if command is MoveCommand:
		_order_marker.show_at((command as MoveCommand).goal, OrderMarker.MOVE_COLOR)
	elif command is AttackMoveCommand:
		_order_marker.show_at((command as AttackMoveCommand).goal, OrderMarker.ATTACK_COLOR)
	elif command is AirStrikeCommand:
		_order_marker.show_at((command as AirStrikeCommand).goal, OrderMarker.ATTACK_COLOR)
	elif command is ArtilleryCommand:
		_order_marker.show_at((command as ArtilleryCommand).goal, OrderMarker.ATTACK_COLOR)
	elif command is BoardCommand:
		var transport: Unit = (command as BoardCommand).transport
		_order_marker.show_at(transport.get_cell(), OrderMarker.MOVE_COLOR)
	elif command is BridgeCommand:
		var area: Rect2i = (command as BridgeCommand).area
		_order_marker.show_at(area.get_center(), OrderMarker.MOVE_COLOR)
	elif command is EnterCommand:
		var house: Obstacle = (command as EnterCommand).house
		_order_marker.show_at(Vector2i(house.position.round()), OrderMarker.MOVE_COLOR)
	elif command is RallyCommand:
		_building_marker.queue_redraw()
	elif command is AttackCommand:
		var target: Entity = (command as AttackCommand).target
		_order_marker.show_at(Vector2i(target.position.round()), OrderMarker.ATTACK_COLOR)
	elif command is HarvestCommand:
		var order: HarvestCommand = command as HarvestCommand
		var place: Vector2i = order.source.cell if order.source != null else order.depot.cell
		_order_marker.show_at(place, OrderMarker.MOVE_COLOR)


## Een gebouw dat klaar is, wordt geplaatst in plaats van opnieuw gebouwd.
func _on_product_chosen(type: ProductType) -> void:
	if type is BuildingType and simulation.production.get_ready_building(PLAYER) == type:
		_building_placer.start(type as BuildingType)
		return
	var credits: int = simulation.teams[PLAYER].credits
	simulation.execute(ProductionCommand.new(PLAYER, type))
	var is_accepted: bool = simulation.teams[PLAYER].credits < credits
	UiSound.play(UiSound.CLICK if is_accepted else UiSound.DENIED)


func _on_product_cancelled(type: ProductType) -> void:
	_building_placer.stop()
	simulation.execute(ProductionCommand.new(PLAYER, type, true))


func _on_placement_chosen(cell: Vector2i) -> void:
	simulation.execute(PlaceBuildingCommand.new(PLAYER, cell))


func _on_unit_added(unit: Unit) -> void:
	_object_layer.add_unit(unit)
	if unit.team == PLAYER and not _stress_test.is_running:
		UiSound.play(UiSound.VEHICLE_READY if unit.type.is_vehicle() else UiSound.UNIT_READY)


func _on_building_added(building: Building) -> void:
	_object_layer.add_building(building, true)
	_crops.clear(building.get_area())
	_effects.clear_wrecks(building.get_area())
	if building.team == PLAYER:
		UiSound.play(UiSound.PLACE)


## Op het spoor kan geen wrak blijven liggen.
func _on_train_added(train: Train) -> void:
	_object_layer.add_train(train)
	_effects.clear_wrecks(Rect2i(0, train.row, simulation.map.size.x, 1))


## Een zware klap slaat het graan eromheen plat.
func _on_ground_shaken(at: Vector2, strength: float) -> void:
	_crops.trample(IsoMath.screen_to_cell(at), 0.4 + strength)


func _on_building_ready(team: Entity.Team, _type: BuildingType) -> void:
	if team == PLAYER:
		UiSound.play(UiSound.BUILDING_READY)


## Annuleert de speler het gebouw zelf, dan hoeft hij niets te horen.
func _on_site_abandoned(site: ConstructionSite) -> void:
	if site.team == PLAYER and simulation.production.get_ready_building(PLAYER) == site.type:
		UiSound.play(UiSound.DENIED)
		_alert_feed.warn("Bouwplek komt niet vrij")


func _on_unit_died(unit: Unit) -> void:
	selection.remove(unit)
	_track_marks.remove(unit)
	_crops.remove(unit)
	_effects.add_wreck(unit, _object_layer.remove_unit(unit))


func _on_unit_boarded(unit: Unit) -> void:
	selection.deselect(unit)
	_track_marks.remove(unit)
	_crops.remove(unit)
	for sprite: Sprite2D in _object_layer.remove_unit(unit):
		sprite.queue_free()


## De knop om naar buiten te gaan, komt en gaat met wie er binnen zit.
func _on_garrison_changed(unit: Unit) -> void:
	_track_marks.remove(unit)
	_crops.remove(unit)
	if selection.has(unit):
		_selection_panel.show_units(selection.get_units())


func _on_ambush_revealed(at: Vector2, is_spotted: bool) -> void:
	_last_alert = at
	_alert_feed.warn("Hinderlaag ontdekt!" if is_spotted else "Hinderlaag!")
	_minimap.ping(at)
	UiSound.play(UiSound.ALERT)


## De spatiebalk springt naar de plek waar de bommen gaan vallen.
func _on_raid_announced(team: Entity.Team, at: Vector2, _seconds: float) -> void:
	if team == PLAYER:
		return
	_last_alert = at
	_minimap.ping(at)
	UiSound.play(UiSound.SIREN)


## De spatiebalk springt naar de plek waar de aanval vandaan komt.
func _on_attack_detected(from: Vector2) -> void:
	_last_alert = from
	_minimap.ping(from)


func _on_repair_requested(building: Building) -> void:
	simulation.execute(RepairCommand.new(building))
	UiSound.play(UiSound.CLICK)


func _on_sell_requested(building: Building) -> void:
	simulation.execute(SellCommand.new(building))


func _on_building_sold(building: Building) -> void:
	if building.team == PLAYER:
		UiSound.play(UiSound.SELL)
	_forget_building(building)


func _forget_building(building: Building) -> void:
	if selection.building == building:
		selection.choose_building(null)
	_object_layer.remove_building(building)


func _on_building_destroyed(building: Building) -> void:
	_effects.add_building_explosion(building)
	_object_layer.add_building_wreck(building)
	_forget_building(building)


func _on_obstacle_destroyed(obstacle: Obstacle) -> void:
	_effects.add_obstacle_destruction(obstacle)
	_object_layer.remove_obstacle(obstacle)


func _on_bridge_blown(area: Rect2i) -> void:
	_effects.add_bridge_explosion(area)
	_effects.clear_wrecks(area)
	_object_layer.break_bridge(area)
	_minimap.refresh_terrain()
	_minimap.ping(Vector2(area.get_center()))


func _on_bridge_restored(area: Rect2i) -> void:
	_object_layer.restore_bridge(area)
	_minimap.refresh_terrain()
	_minimap.ping(Vector2(area.get_center()))
	_alert_feed.announce("Brug hersteld")


## Ook een verlies is te horen, want het gebeurt vaak buiten beeld.
func _on_captured(point: CapturePoint, previous: Entity.Team) -> void:
	var message: String = CAPTURE_NEWS[point.get_service()]
	if point.holder == PLAYER:
		_alert_feed.announce(message)
		UiSound.play(UiSound.OBJECTIVE)
		return
	_alert_feed.warn("%s %s" % [
		point.house.get_display_name(),
		"verloren" if previous == PLAYER else "bezet door de vijand",
	])
	_last_alert = point.house.position
	_minimap.ping(point.house.position)
	if previous == PLAYER:
		UiSound.play(UiSound.ALERT)


func _on_entity_damaged(victim: Entity) -> void:
	if victim is Obstacle:
		_object_layer.show_obstacle_damage(victim as Obstacle)
		if victim.team != PLAYER:
			return
		victim = (victim as Obstacle).occupants[0]
	var message: String = _alarm.report(
		victim, simulation.get_seconds(), _camera.can_see(victim.position)
	)
	if not message.is_empty():
		_alert_feed.warn(message)
		_last_alert = victim.position
		_minimap.ping(victim.position)
		UiSound.play(UiSound.ALERT)


func _on_team_defeated(team: Entity.Team) -> void:
	_mission.update_objectives()
	_finish(team != PLAYER)


func _finish(has_won: bool) -> void:
	if _is_over:
		return
	_is_over = true
	_saver.is_blocked = true
	_report.close()
	var is_counted: bool = not scenario.get_key().is_empty()
	if is_counted:
		BattleArchive.add(_saver.create_header(), has_won, _report)
	var result: MissionResult = null
	if has_won:
		Campaign.complete(scenario.get_key())
		result = MissionResult.save(scenario, _mission.objectives, _saver.play_seconds)
	_tutorial_panel.hide()
	var has_next: bool = has_won and Campaign.get_next(scenario.get_key()) != null
	_end_screen.show_result(
		has_won, _saver.play_seconds, scenario.get_epilogue(has_won), has_next, result
	)
	_end_screen.add_report(_report, is_counted)
	UiSound.play(UiSound.VICTORY if has_won else UiSound.DEFEAT)


func _on_hovered_cell_changed(cell: Vector2i) -> void:
	_cell_info_label.show_cell(simulation.map, cell)
	if simulation.map.is_in_bounds(cell):
		_cell_highlight.show_cell(cell)
	else:
		_cell_highlight.hide()
