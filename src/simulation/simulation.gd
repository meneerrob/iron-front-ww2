# gdlint: disable=max-public-methods
class_name Simulation
extends RefCounted
## Alle spellogica, op een vaste tik en los van de weergave.

signal unit_added(unit: Unit)
signal unit_died(unit: Unit)
## Een soldaat stapt in een voertuig of komt er weer uit.
signal unit_boarded(unit: Unit)
signal unit_disembarked(unit: Unit)
signal building_added(building: Building)
signal building_destroyed(building: Building)
signal building_sold(building: Building)
## Een vliegtuig is in de lucht neergehaald en komt niet terug op zijn plek.
signal aircraft_lost(building: Building)
## De radar ziet een aanval aankomen vanaf deze plek.
signal attack_detected(from: Vector2)
signal obstacle_destroyed(obstacle: Obstacle)
signal barrage_added(barrage: Barrage)
## Een houwitser schiet over de kaart. De inslagen komen als Barrage.
signal gun_fired(gun: Building)
## Een brug is opgeblazen. Area zijn de cellen boven het water.
signal bridge_blown(area: Rect2i)
signal bridge_restored(area: Rect2i)
## Een partij heeft geen gebouwen meer over, afgezien van geschut.
signal team_defeated(team: Entity.Team)

const TICK_SECONDS: float = 0.05
const ARTILLERY: WeaponType = preload("res://data/weapons/artillery.tres")

var map: MapData
var units: Array[Unit] = []
var supply_points: Array[SupplyPoint] = []
var teams: Dictionary[Entity.Team, TeamState] = {
	Entity.Team.PLAYER: TeamState.new(),
	Entity.Team.ENEMY: TeamState.new(),
}
var combat: CombatSystem
var production: ProductionSystem
var harvest: HarvestSystem
var repair: RepairSystem = RepairSystem.new()
var movement: MovementSystem
var landing: LandingSystem
var trains: TrainSystem
var construction: SiteSystem
var transport: TransportSystem
var garrisons: GarrisonSystem
var healing: HealSystem
var air: AirSupport
var artillery: ArtillerySupport
var blown_bridges: Array[Rect2i] = []
var bridges: BridgeSystem
var captures: CaptureSystem
var orders: OrderQueue
var marches: MarchSystem = MarchSystem.new()
var last_order_id: int = 0
## Plekken die een partij een tijd in handen moet houden.
var zones: Array[ZoneHold] = []
var barrages: Array[Barrage] = []

var _grid: UnitGrid = UnitGrid.new()


func _init(map_data: MapData) -> void:
	map = map_data
	movement = MovementSystem.new(map, _grid)
	combat = CombatSystem.new(movement, map)
	movement.obstacle_crushed.connect(_crush)
	production = ProductionSystem.new(teams, _spawn_unit)
	harvest = HarvestSystem.new(movement, map, _grid, teams, supply_points)
	landing = LandingSystem.new(_unload_unit)
	trains = TrainSystem.new(map, _unload_from_train, _step_aside)
	construction = SiteSystem.new(map, _grid, movement, _is_site_allowed, _build_on)
	transport = TransportSystem.new(movement, _take_aboard, _set_down)
	garrisons = GarrisonSystem.new(movement, map, _place_near)
	healing = HealSystem.new(movement, teams)
	orders = OrderQueue.new(_start_order, map, _grid)
	air = AirSupport.new(teams, _leave_runway, _lose_aircraft)
	artillery = ArtillerySupport.new(teams, bombard)
	bridges = BridgeSystem.new(map, movement, blown_bridges)
	bridges.job_finished.connect(_finish_bridge_job)
	captures = CaptureSystem.new(teams)


## Geeft false als de cel niet vrij is.
func add_unit(unit: Unit) -> bool:
	var cell: Vector2i = unit.get_cell()
	if not map.is_walkable(cell, unit.is_on_foot()) or _grid.get_unit(cell) != null:
		return false
	_grid.reserve(cell, unit)
	units.append(unit)
	unit_added.emit(unit)
	return true


## Zet units uit een opgeslagen spel terug, ook als ze midden in een stap zijn.
func restore_units(restored: Array[Unit]) -> void:
	for unit: Unit in restored:
		units.append(unit)
		# Wie in een huis zit, staat niet op het raster.
		if unit.shelter == null:
			_grid.reserve(unit.movement.cell, unit)
	# Daarna pas de volgende cel: twee units kunnen van plaats aan het wisselen zijn.
	for unit: Unit in restored:
		if unit.movement.is_stepping:
			_grid.reserve(unit.movement.next_cell, unit)


## Zet een gebouw neer zonder te kijken naar kosten of afstand tot de basis.
func add_building(building: Building) -> bool:
	if not _grid.is_free(building.get_area()):
		return false
	if not map.occupy(building.get_area(), building):
		return false
	teams[building.team].add_building(building)
	building_added.emit(building)
	return true


func add_supply_point(point: SupplyPoint) -> bool:
	if not map.occupy(point.get_area(), point):
		return false
	supply_points.append(point)
	return true


## Een nieuw bevel vervangt wat er nog in de wacht stond, tenzij het zelf moet wachten.
func execute(command: Command) -> void:
	if command.is_queued and OrderQueue.can_queue(command):
		last_order_id += 1
		orders.add(command, last_order_id)
		return
	for unit: Unit in command.units:
		unit.orders.clear()
		unit.is_holding = false
	if command is MoveCommand:
		_move(command as MoveCommand)
	elif command is AttackMoveCommand:
		_attack_move(command as AttackMoveCommand)
	elif command is AttackCommand:
		var attack: AttackCommand = command as AttackCommand
		for unit: Unit in attack.units:
			_attack(unit, attack.target)
	elif command is StopCommand:
		for unit: Unit in command.units:
			_stop(unit, (command as StopCommand).is_holding)
	elif command is BoardCommand:
		_board(command as BoardCommand)
	elif command is EnterCommand:
		_enter(command as EnterCommand)
	elif command is UnloadCommand:
		_unload(command as UnloadCommand)
	elif command is BridgeCommand:
		_work_on_bridge(command as BridgeCommand)
	elif command is AirStrikeCommand:
		var strike: AirStrikeCommand = command as AirStrikeCommand
		air.call_strike(strike.team, strike.goal, strike.is_strafing)
	elif command is ArtilleryCommand:
		var fire: ArtilleryCommand = command as ArtilleryCommand
		artillery.call_fire(fire.team, fire.goal)
	elif command is HarvestCommand:
		_harvest(command as HarvestCommand)
	elif command is ProductionCommand:
		var order: ProductionCommand = command as ProductionCommand
		if order.is_cancel:
			production.cancel(order.team, order.type)
		else:
			production.enqueue(order.team, order.type)
	elif command is PlaceBuildingCommand:
		_place_building(command as PlaceBuildingCommand)
	else:
		_manage_base(command)


func tick() -> void:
	for point: SupplyPoint in supply_points:
		point.grow(TICK_SECONDS)
	repair.tick(teams, TICK_SECONDS)
	production.tick(TICK_SECONDS)
	landing.tick(TICK_SECONDS)
	trains.tick(units, TICK_SECONDS)
	harvest.tick(units, TICK_SECONDS)
	transport.tick(units, combat.tick_count)
	garrisons.tick(units, combat.tick_count)
	construction.tick(units, TICK_SECONDS)
	orders.tick(units, combat.tick_count)
	marches.tick(units, combat.tick_count)
	movement.tick(units, TICK_SECONDS)
	healing.tick(units, combat.tick_count, TICK_SECONDS)
	captures.tick(units, combat.tick_count, TICK_SECONDS)
	bridges.tick(units, combat.tick_count, TICK_SECONDS)
	var entities: Array[Entity] = []
	entities.append_array(units)
	for state: TeamState in teams.values():
		entities.append_array(state.buildings)
	entities.append_array(_get_held_houses())
	combat.tick(entities, units, TICK_SECONDS)
	_advance_barrages()
	air.tick(combat, units, TICK_SECONDS)
	_break_bridges()
	artillery.tick(TICK_SECONDS)
	_remove_ruined_obstacles()
	_remove_dead_units()
	_remove_dead_buildings()
	for zone: ZoneHold in zones:
		zone.tick(units, teams, TICK_SECONDS)


## Verstreken speltijd.
func get_seconds() -> float:
	return combat.tick_count * TICK_SECONDS


## Begint een beschieting van buiten de kaart.
func bombard(team: Entity.Team, center: Vector2, radius: float, count: int, seconds: float) -> void:
	var number: int = combat.tick_count * 31 + barrages.size()
	add_barrage(Barrage.create(team, center, radius, count, seconds, number))


## Blaast een brug op. Wie er nog op staat, overleeft het niet.
func blow_bridge(area: Rect2i) -> void:
	for unit: Unit in units:
		if area.has_point(unit.movement.cell) or area.has_point(unit.get_cell()):
			unit.combat.health = 0.0
	map.remove_bridge(area)
	blown_bridges.append(area)
	bridges.forget(area, units)
	bridge_blown.emit(area)


func restore_bridge(area: Rect2i) -> void:
	map.restore_bridge(area)
	blown_bridges.erase(area)
	bridge_restored.emit(area)


func _finish_bridge_job(area: Rect2i, is_repair: bool) -> void:
	if is_repair:
		restore_bridge(area)
	else:
		blow_bridge(area)


func _work_on_bridge(command: BridgeCommand) -> void:
	for unit: Unit in command.units:
		if BridgeSystem.can_work(unit):
			_forget_transport(unit)
			bridges.order(unit, command.area)


## Bommen van eigen vliegtuigen die op een brug gericht zijn, slaan hem weg.
func _break_bridges() -> void:
	for strike: AirStrike in air.strikes:
		var cell: Vector2i = Vector2i(strike.aim.round())
		if strike.has_bombed() and map.has_bridge_at(cell):
			blow_bridge(map.get_bridge_area(cell))


func add_barrage(barrage: Barrage) -> void:
	barrages.append(barrage)
	barrage_added.emit(barrage)


## Laat een groep op de kaart verschijnen en oprukken. Wie in een voertuig past, rijdt mee.
## Geeft wie er op de kaart staat.
func spawn_group(
	team: Entity.Team, types: Array[UnitType], entry: Vector2i, goal: Vector2i
) -> Array[Unit]:
	var group: Array[Unit] = []
	var cells: Array[Vector2i] = find_free_cells(entry, types.size())
	var facing: Vector2 = Vector2(entry).direction_to(goal)
	for i: int in range(cells.size()):
		var unit: Unit = Unit.new(types[i], cells[i], facing, team)
		if add_unit(unit):
			group.append(unit)
	_fill_transports(group)
	if not group.is_empty():
		execute(AttackMoveCommand.new(group, goal))
	return group


## Zet soldaten meteen in de voertuigen van hun groep.
func _fill_transports(group: Array[Unit]) -> void:
	for vehicle: Unit in group.duplicate():
		for unit: Unit in group.duplicate():
			if vehicle.passengers.size() >= vehicle.type.seats:
				break
			if unit.type.weapon != null and TransportSystem.can_board(unit, vehicle):
				transport.take_aboard(unit, vehicle)
				group.erase(unit)


func get_team_units(team: Entity.Team) -> Array[Unit]:
	return units.filter(func(unit: Unit) -> bool: return unit.team == team)


## Cellen waar nu niemand staat of naartoe loopt, het dichtst bij center.
func find_free_cells(
	center: Vector2i, count: int, on_foot: bool = false
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = Formation.find_free_cells(
		center, count + units.size(), map, _grid, [], on_foot
	)
	var empty: Array[Vector2i] = cells.filter(
		func(cell: Vector2i) -> bool: return _grid.get_unit(cell) == null
	)
	return empty.slice(0, count)


## Eigen units houden een gebouw niet tegen: die gaan aan de kant. Vijanden wel.
func can_place(team: Entity.Team, type: BuildingType, cell: Vector2i) -> bool:
	var area: Rect2i = Rect2i(cell, type.get_size())
	return (
		map.is_area_walkable(area)
		and not air.runway.intersects(area)
		and _is_free_of_enemies(area, team)
		and is_near_base(team, type, cell)
	)


## Geschut telt niet mee als basis, anders kruipt een partij ermee over de kaart.
func is_near_base(team: Entity.Team, type: BuildingType, cell: Vector2i) -> bool:
	var area: Rect2i = Rect2i(cell, type.get_size())
	return teams[team].buildings.any(
		func(building: Building) -> bool:
			if not building.type.is_base():
				return false
			return building.get_area().grow(type.build_radius).intersects(area)
	)


## Of een partij op deze cel kan bouwen, los van de afstand tot de basis.
func is_cell_buildable(cell: Vector2i, team: Entity.Team = Entity.Team.PLAYER) -> bool:
	return (
		map.is_walkable(cell)
		and map.get_terrain(cell).buildable
		and not air.runway.has_point(cell)
		and _is_free_of_enemies(Rect2i(cell, Vector2i.ONE), team)
	)


## Of er helemaal niemand in dit gebied staat.
func is_free_of_units(area: Rect2i) -> bool:
	return _grid.is_free(area)


func is_everyone_idle() -> bool:
	return units.all(func(unit: Unit) -> bool: return unit.movement.is_idle())


func _is_free_of_enemies(area: Rect2i, team: Entity.Team) -> bool:
	return MapData.cells_in(area).all(
		func(cell: Vector2i) -> bool:
			var unit: Unit = _grid.get_unit(cell)
			return unit == null or unit.team == team
	)


func _move(command: MoveCommand) -> void:
	last_order_id += 1
	var targets: Dictionary[Unit, Vector2i] = Formation.assign(
		command.units, command.goal, map, _grid
	)
	for unit: Unit in targets:
		_start_moving(unit, targets[unit], last_order_id, false)


static func can_advance(unit: Unit) -> bool:
	return unit.type.weapon != null or unit.type.is_helper()


## Ongewapende units blijven achter, behalve hospikken en engineers: die lopen mee.
func _attack_move(command: AttackMoveCommand) -> void:
	last_order_id += 1
	var group: Array[Unit] = command.units.filter(can_advance)
	var targets: Dictionary[Unit, Vector2i] = Formation.assign(group, command.goal, map, _grid)
	var pace: float = MarchSystem.get_pace(group)
	for unit: Unit in targets:
		_start_moving(unit, targets[unit], last_order_id, true)
		if command.keeps_together:
			unit.movement.pace = pace
			unit.movement.march_id = last_order_id


## Een vrachtwagen wacht daarna op een nieuw bevel.
func _stop(unit: Unit, is_holding: bool) -> void:
	unit.combat.clear_target()
	unit.combat.stop_assault()
	harvest.pause(unit)
	_forget_transport(unit)
	movement.halt(unit)
	unit.is_holding = is_holding


## Voert het volgende bevel uit de wachtrij van één unit uit.
func _start_order(unit: Unit, order: QueuedOrder) -> void:
	unit.is_holding = false
	match order.kind:
		QueuedOrder.Kind.MOVE, QueuedOrder.Kind.ADVANCE:
			_start_moving(unit, order.cell, order.order_id, order.kind == QueuedOrder.Kind.ADVANCE)
			unit.movement.pace = order.pace
			unit.movement.march_id = order.march_id
		QueuedOrder.Kind.ATTACK:
			_attack(unit, order.target)
		QueuedOrder.Kind.ENTER:
			_enter(EnterCommand.new([unit], order.target as Obstacle))
		QueuedOrder.Kind.UNLOAD:
			_unload(UnloadCommand.new([unit]))


func _start_moving(unit: Unit, cell: Vector2i, order_id: int, is_advancing: bool) -> void:
	if unit.shelter != null and not garrisons.leave(unit, cell):
		return
	_forget_transport(unit)
	unit.movement.pace = 0.0
	unit.movement.march_id = 0
	unit.movement.march_left = -1
	unit.movement.march_step = UnitMovement.MarchStep.STEADY
	if not is_advancing:
		unit.combat.clear_target()
		unit.combat.stop_assault()
		harvest.pause(unit)
	elif unit.type.weapon != null:
		unit.combat.start_assault(cell)
	movement.set_target(unit, cell, order_id)


func _forget_transport(unit: Unit) -> void:
	unit.boarding = null
	unit.entering = null
	unit.is_unloading = false
	unit.bridge = Rect2i()
	unit.is_at_bridge = false


## Wie niet kan instappen, blijft waar hij is.
func _board(command: BoardCommand) -> void:
	for unit: Unit in command.units:
		if unit.shelter != null and not garrisons.leave(unit, command.transport.position):
			continue
		if TransportSystem.can_board(unit, command.transport):
			_forget_transport(unit)
			transport.order_boarding(unit, command.transport)


## Vanuit een huis blijft een soldaat binnen als het doel in bereik is.
func _attack(unit: Unit, target: Entity) -> void:
	unit.is_unloading = false
	if unit.shelter != null and unit.type.weapon != null:
		var distance: float = target.distance_from(unit.get_fire_point(target))
		if distance > unit.get_attack_range() and not garrisons.leave(unit, target.position):
			return
	combat.order_attack(unit, target)


## Wie er niet meer bij past of niet naar binnen kan, gaat naast het huis staan.
func _enter(command: EnterCommand) -> void:
	var house: Obstacle = command.house
	var inside: Array[Unit] = garrisons.choose(command.units, house, units)
	var others: Array[Unit] = []
	for unit: Unit in command.units:
		if unit.shelter == house:
			continue
		if not inside.has(unit):
			others.append(unit)
		elif unit.shelter == null or garrisons.leave(unit, house.position):
			_forget_transport(unit)
			harvest.pause(unit)
			garrisons.order_entering(unit, house)
	if not others.is_empty():
		_move(MoveCommand.new(others, Vector2i(house.position.round())))


func _get_held_houses() -> Array[Entity]:
	var houses: Array[Entity] = []
	for unit: Unit in units:
		if unit.shelter != null and not houses.has(unit.shelter):
			houses.append(unit.shelter)
	return houses


## Ook voor wie in een huis zit: die komt naar buiten.
func _unload(command: UnloadCommand) -> void:
	for unit: Unit in command.units:
		if unit.shelter != null:
			garrisons.leave(unit, unit.position + unit.facing * 10.0)
			continue
		if not unit.passengers.is_empty():
			unit.is_unloading = true
			unit.combat.stop_assault()
			movement.halt(unit)


func _take_aboard(unit: Unit) -> void:
	units.erase(unit)
	movement.remove(unit)
	unit_boarded.emit(unit)


## Zet een passagier zo dicht mogelijk bij deze cel neer.
func _set_down(unit: Unit, near: Vector2i) -> bool:
	if not _place_near(unit, near, 4.0):
		return false
	units.append(unit)
	unit_disembarked.emit(unit)
	return true


## Geeft een unit weer een eigen cel op de kaart.
func _place_near(unit: Unit, near: Vector2i, most: float) -> bool:
	var cells: Array[Vector2i] = find_free_cells(near, 1, true)
	if cells.is_empty() or Vector2(cells[0]).distance_to(near) > most:
		return false
	unit.position = cells[0]
	unit.previous_position = unit.position
	unit.movement = UnitMovement.new(cells[0])
	if cells[0] != near:
		unit.facing = Vector2(cells[0] - near)
	_grid.reserve(cells[0], unit)
	return true


## Units die niets kunnen ophalen, lopen gewoon naar de plek toe.
func _harvest(command: HarvestCommand) -> void:
	var others: Array[Unit] = []
	for unit: Unit in command.units:
		if unit.harvest == null:
			others.append(unit)
		elif command.source != null:
			harvest.start(unit, command.source)
		else:
			harvest.return_to_depot(unit, command.depot)
	if not others.is_empty() and command.source != null:
		_move(MoveCommand.new(others, command.source.cell))


func _place_building(command: PlaceBuildingCommand) -> void:
	var type: BuildingType = production.get_ready_building(command.team)
	if type == null or not can_place(command.team, type, command.cell):
		return
	var site: ConstructionSite = ConstructionSite.create(command.team, type, command.cell)
	construction.cancel(command.team)
	if _grid.is_free(site.get_area()):
		_build_on(site)
	else:
		construction.add(site)


## Een vijand die er intussen overheen loopt, houdt het bouwen alleen op.
func _is_site_allowed(site: ConstructionSite) -> bool:
	return (
		production.get_ready_building(site.team) == site.type
		and map.is_area_walkable(site.get_area())
		and is_near_base(site.team, site.type, site.cell)
	)


func _build_on(site: ConstructionSite) -> void:
	var building: Building = Building.new(site.type, site.cell, site.team)
	if not add_building(building):
		return
	production.get_queue(site.team, ProductType.Category.BUILDING).finish_current()
	if site.type.free_unit != null:
		_add_unit_at(site.team, site.type.free_unit, building)


func _manage_base(command: Command) -> void:
	if command is RepairCommand:
		var target: Building = (command as RepairCommand).building
		target.is_repairing = not target.is_repairing and RepairSystem.can_repair(target)
	elif command is SellCommand:
		_sell((command as SellCommand).building)
	elif command is RallyCommand:
		var rally: RallyCommand = command as RallyCommand
		teams[rally.team].rally_points[rally.category] = rally.goal


func _sell(building: Building) -> void:
	var state: TeamState = teams[building.team]
	if building.combat.is_dead() or not state.buildings.has(building):
		return
	if not building.type.can_be_sold:
		return
	var had_base: bool = state.has_base()
	state.credits += RepairSystem.get_sell_value(building)
	_remove_building(building, state)
	building_sold.emit(building)
	if had_base and not state.has_base():
		team_defeated.emit(building.team)


## Het toestel dat het laatst is neergezet, was in de lucht.
func _lose_aircraft(team: Entity.Team) -> void:
	var planes: Array[Building] = teams[team].get_aircraft()
	var flying: Array[Building] = planes.filter(
		func(plane: Building) -> bool: return plane.is_flying()
	)
	var building: Building = planes[-1] if flying.is_empty() else flying[-1]
	_remove_building(building, teams[team])
	aircraft_lost.emit(building)


## Zonder conditie laten ook aanvallers en vrachtwagens het gebouw los.
func _remove_building(building: Building, state: TeamState) -> void:
	building.combat.health = 0.0
	building.combat.clear_target()
	state.remove_building(building)
	map.vacate(building.get_area())


func _spawn_unit(team: Entity.Team, type: UnitType) -> bool:
	var state: TeamState = teams[team]
	if not _add_unit_at(team, type, state.get_producer(type.category)):
		return false
	# Vrachtwagens gaan meteen aan het werk.
	if state.rally_points.has(type.category) and type.cargo_capacity == 0:
		execute(AttackMoveCommand.new([units[-1]], state.rally_points[type.category]))
	return true


## Zet een unit van een landingsboot af en laat hem het strand op lopen.
func _unload_unit(type: UnitType, exit: Vector2i, rally: Vector2i) -> bool:
	var cells: Array[Vector2i] = find_free_cells(exit, 1)
	if cells.is_empty():
		return false
	if not add_unit(Unit.new(type, cells[0], Vector2.RIGHT, Entity.Team.PLAYER)):
		return false
	execute(AttackMoveCommand.new([units[-1]], rally))
	return true


func _unload_from_train(
	team: Entity.Team, type: UnitType, exit: Vector2i, rally: Vector2i
) -> bool:
	var cells: Array[Vector2i] = find_free_cells(exit, 1)
	if cells.is_empty() or not add_unit(Unit.new(type, cells[0], Vector2.DOWN, team)):
		return false
	execute(AttackMoveCommand.new([units[-1]], rally))
	return true


func _step_aside(unit: Unit) -> void:
	var cells: Array[Vector2i] = find_free_cells(unit.get_cell(), 1, unit.is_on_foot())
	if not cells.is_empty():
		_move(MoveCommand.new([unit], cells[0]))


## Wie op een landingsbaan staat, gaat naar de dichtstbijzijnde kant.
func _leave_runway(unit: Unit, runway: Rect2i) -> void:
	var cell: Vector2i = unit.get_cell()
	var is_upper: bool = cell.y < runway.get_center().y
	var side: Vector2i = Vector2i(cell.x, runway.position.y - 2 if is_upper else runway.end.y + 1)
	for free: Vector2i in find_free_cells(side, 8, unit.is_on_foot()):
		if not runway.has_point(free):
			_move(MoveCommand.new([unit], free))
			return


## Een voertuig rijdt een hek plat. Het wordt aan het eind van de tik opgeruimd.
func _crush(obstacle: Obstacle) -> void:
	obstacle.combat.health = 0.0
	combat.ruined.append(obstacle)


## Nieuwe units verschijnen bij de voorste hoek van het gebouw, naast het erf.
func _add_unit_at(team: Entity.Team, type: UnitType, building: Building) -> bool:
	var exit: Vector2i = building.cell + building.type.footprint
	var cells: Array[Vector2i] = find_free_cells(exit, 1)
	if cells.is_empty():
		return false
	return add_unit(Unit.new(type, cells[0], Vector2(1.0, 1.0), team))


func _advance_barrages() -> void:
	for barrage: Barrage in barrages:
		for place: Vector2 in barrage.advance(TICK_SECONDS):
			combat.strike(place, ARTILLERY, barrage.team)
	barrages = barrages.filter(func(barrage: Barrage) -> bool: return not barrage.is_finished())


## Het puin van een huis is begaanbaar. Een ontploffing kan het volgende gebouw meenemen; de
## lijst groeit dan nog.
func _remove_ruined_obstacles() -> void:
	var index: int = 0
	while index < combat.ruined.size():
		var obstacle: Obstacle = combat.ruined[index]
		index += 1
		map.vacate(obstacle.get_area())
		garrisons.collapse(obstacle)
		obstacle_destroyed.emit(obstacle)
		if obstacle.type.blast != null:
			combat.blast(obstacle.position, obstacle.type.blast)
	combat.ruined.clear()


## Past de lijst zelf aan, omdat anderen ernaar verwijzen.
func _remove_dead_units() -> void:
	for i: int in range(units.size() - 1, -1, -1):
		var unit: Unit = units[i]
		if unit.combat.is_dead():
			units.remove_at(i)
			# Verbreekt verwijzingen over en weer, anders blijft de unit in het geheugen.
			unit.combat.clear_target()
			unit.boarding = null
			unit.entering = null
			unit.patient = null
			unit.orders.clear()
			movement.remove(unit)
			transport.bail_out(unit)
			garrisons.forget(unit)
			unit_died.emit(unit)


func _remove_dead_buildings() -> void:
	for team: Entity.Team in teams:
		var state: TeamState = teams[team]
		var had_base: bool = state.has_base()
		for building: Building in state.buildings.duplicate():
			if building.combat.is_dead():
				_remove_building(building, state)
				building_destroyed.emit(building)
		if had_base and not state.has_base():
			team_defeated.emit(team)
