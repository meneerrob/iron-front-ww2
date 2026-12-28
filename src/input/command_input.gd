class_name CommandInput
extends Node2D
## Vertaalt de rechtermuisknop naar een bevel voor de selectie, afhankelijk van
## wat er onder de muis ligt. Na Q is dat een bevel om op te rukken: units vechten dan onderweg
## met alles wat ze tegenkomen. De linkermuisknop kiest gewoon weer troepen. Met F kiest hij
## het doel van een luchtaanval, met G dat van de boordwapens en met H dat van de houwitsers of
## het schip. Met B wijst hij een brug aan voor engineers. Met Shift komt een bevel achter de vorige bevelen aan. X laat units stoppen en
## met C houden ze hun positie.

signal command_issued(command: Command)

enum Support { NONE, AIR, GUNS, ARTILLERY, BRIDGE }

const STRIKE_COLOR: Color = Color(1.0, 0.45, 0.25)
const REPAIR_COLOR: Color = Color(0.55, 1.0, 0.45)
const LANE_WIDTH: float = 3.2
## Eigen muisaanwijzer bij het oprukken, op een vorm die verder nergens gebruikt wordt.
const ADVANCE_CURSOR: Texture2D = preload("res://assets/ui/cursor_advance.png")
const ADVANCE_SHAPE: Input.CursorShape = Input.CURSOR_MOVE
const ADVANCE_HOTSPOT: Vector2 = Vector2(2, 2)
const FLAK_COLOR: Color = Color(1.0, 0.16, 0.12)

var is_advancing: bool = false
## De steun waar de speler nu een plek voor kiest.
var support: Support = Support.NONE

## Er is met Shift al een plek gekozen; bij loslaten van Shift stopt het oprukken.
var _is_chaining: bool = false
var _selection: Selection
var _simulation: Simulation


func setup(selection: Selection, simulation: Simulation) -> void:
	_selection = selection
	_simulation = simulation
	Input.set_custom_mouse_cursor(ADVANCE_CURSOR, ADVANCE_SHAPE, ADVANCE_HOTSPOT)


## Of de speler een doel voor steun aanwijst.
func is_targeting() -> bool:
	return support != Support.NONE


## Toont waar de bommen of granaten vallen.
func _process(_delta: float) -> void:
	if is_targeting():
		queue_redraw()


func _draw() -> void:
	var goal: Vector2i = _cell_at(get_viewport().get_mouse_position())
	if support == Support.AIR or support == Support.GUNS:
		_draw_flak(goal)
		for strike: AirStrike in _simulation.air.plan_squadron(
			Entity.Team.PLAYER, goal, support == Support.GUNS
		):
			_draw_strike(strike)
		if support == Support.AIR and _simulation.map.has_bridge_at(goal):
			_draw_note(goal, "Dit vernielt de brug")
	elif support == Support.BRIDGE:
		_draw_bridge(goal)
	elif support == Support.ARTILLERY:
		var ring: PackedVector2Array = _get_ring(goal, ArtillerySupport.RADIUS + 0.5)
		draw_colored_polygon(ring.slice(0, 64), Color(STRIKE_COLOR, 0.16))
		draw_polyline(ring, Color(STRIKE_COLOR, 0.85), 4.0, true)


func _draw_strike(preview: AirStrike) -> void:
	if preview.is_strafing:
		_draw_lane(preview)
		return
	for i: int in range(AirStrike.BOMBS):
		draw_set_transform(
			IsoMath.cell_to_screen(preview.get_impact(i)), 0.0, Vector2(1.0, 0.5)
		)
		draw_circle(Vector2.ZERO, 74.0, Color(STRIKE_COLOR, 0.14))
		draw_arc(Vector2.ZERO, 74.0, 0.0, TAU, 36, Color(STRIKE_COLOR, 0.75), 3.0, true)


## Korte tekst boven het doel.
func _draw_note(cell: Vector2i, text: String) -> void:
	var at: Vector2 = IsoMath.cell_to_screen(cell) + Vector2(-200.0, -130.0)
	var font: Font = ThemeDB.fallback_font
	draw_set_transform(Vector2.ZERO)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 400.0, 34, 10, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 400.0, 34, STRIKE_COLOR)


func _draw_bridge(cell: Vector2i) -> void:
	var area: Rect2i = _simulation.bridges.find_bridge(cell)
	if not area.has_area():
		_draw_note(cell, "Wijs een brug aan")
		return
	var is_blown: bool = _simulation.bridges.is_blown(area)
	var from: Vector2 = Vector2(area.position) - Vector2(0.5, 0.5)
	var to: Vector2 = from + Vector2(area.size)
	var outline: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [from, Vector2(to.x, from.y), to, Vector2(from.x, to.y), from]:
		outline.append(IsoMath.cell_to_screen(corner))
	var color: Color = REPAIR_COLOR if is_blown else STRIKE_COLOR
	draw_colored_polygon(outline.slice(0, 4), Color(color, 0.2))
	draw_polyline(outline, color, 4.0, true)
	_draw_note(cell, "Brug herstellen" if is_blown else "Brug opblazen")


## De strook grond die de boordwapens raken.
func _draw_lane(preview: AirStrike) -> void:
	var from: Vector2 = preview.get_impact(0)
	var to: Vector2 = preview.get_impact(preview.get_count() - 1)
	var along: Vector2 = preview.heading
	var middle: Vector2 = along.orthogonal() * (preview.target - from).dot(along.orthogonal())
	var side: Vector2 = along.orthogonal() * LANE_WIDTH * 0.5
	from += middle
	to = from + along * (to - from).dot(along)
	var lane: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in [from - side, to - side, to + side, from + side, from - side]:
		lane.append(IsoMath.cell_to_screen(corner))
	draw_colored_polygon(lane.slice(0, 4), Color(STRIKE_COLOR, 0.2))
	draw_polyline(lane, Color(STRIKE_COLOR, 0.85), 4.0, true)


## Bereik van de luchtafweer; vol gekleurd als het doel erin ligt.
func _draw_flak(target: Vector2) -> void:
	for gun: Building in _simulation.air.get_flak(Entity.Team.PLAYER):
		var radius: float = gun.type.air_defense_range
		var is_inside: bool = gun.position.distance_to(target) <= radius
		var ring: PackedVector2Array = _get_ring(gun.position, radius)
		draw_colored_polygon(ring.slice(0, 64), Color(FLAK_COLOR, 0.2 if is_inside else 0.07))
		draw_polyline(ring, Color(FLAK_COLOR, 0.85), 4.0, true)


## Cirkel op de grond; het laatste punt sluit hem.
func _get_ring(center: Vector2, radius: float) -> PackedVector2Array:
	var ring: PackedVector2Array = PackedVector2Array()
	for i: int in range(65):
		ring.append(IsoMath.cell_to_screen(center + Vector2.from_angle(TAU * i / 64.0) * radius))
	return ring


func start_strike() -> void:
	if _simulation.air.is_ready(Entity.Team.PLAYER):
		_start_targeting(Support.AIR)


func start_strafing() -> void:
	if _simulation.air.is_ready(Entity.Team.PLAYER):
		_start_targeting(Support.GUNS)


func start_artillery() -> void:
	if _simulation.artillery.is_ready(Entity.Team.PLAYER):
		_start_targeting(Support.ARTILLERY)


func start_bridge() -> void:
	if _simulation.bridges.is_enabled and not _get_engineers().is_empty():
		_start_targeting(Support.BRIDGE)


func _get_engineers() -> Array[Unit]:
	return _selection.get_units().filter(BridgeSystem.can_work)


func _start_targeting(chosen: Support) -> void:
	stop_advance()
	support = chosen
	queue_redraw()
	_show_cursor(true)


func stop_targeting() -> void:
	support = Support.NONE
	queue_redraw()
	_show_cursor(false)


## Alleen voertuigen met plaatsen en soldaten in een huis; de anderen gaan door met wat ze deden.
func unload(is_queued: bool = false) -> void:
	var transports: Array[Unit] = _selection.get_units().filter(
		func(unit: Unit) -> bool: return unit.type.seats > 0 or unit.shelter != null
	)
	if not transports.is_empty():
		_issue(UnloadCommand.new(transports), is_queued)


func stop_units(is_holding: bool = false) -> void:
	stop_advance()
	if not _selection.is_empty():
		_issue(StopCommand.new(_selection.get_units(), is_holding), false)


func move_to(cell: Vector2i, is_queued: bool = false) -> void:
	if not _selection.is_empty():
		_issue(MoveCommand.new(_selection.get_units(), cell), is_queued)


func _issue(command: Command, is_queued: bool) -> void:
	command.is_queued = is_queued
	command_issued.emit(command)


func start_advance() -> void:
	stop_targeting()
	is_advancing = _selection.get_units().any(
		func(unit: Unit) -> bool: return unit.type.weapon != null
	)
	_show_cursor(false)


func stop_advance() -> void:
	is_advancing = false
	_is_chaining = false
	_show_cursor(false)


## Rukt op naar deze cel, of valt een vijand op die plek direct aan. In een rij bevelen kan de
## speler meteen de volgende plek aanklikken.
func advance_to(cell: Vector2i, is_queued: bool, enemy: Entity = null) -> void:
	if is_queued:
		_is_chaining = true
	else:
		stop_advance()
	var units: Array[Unit] = _selection.get_units()
	if enemy != null:
		_issue(AttackCommand.new(units, enemy), is_queued)
	else:
		var command: AttackMoveCommand = AttackMoveCommand.new(units, cell)
		command.keeps_together = true
		_issue(command, is_queued)


func _unhandled_input(event: InputEvent) -> void:
	var is_choosing: bool = is_advancing or is_targeting()
	if is_choosing and (_handle_support(event) if is_targeting() else _handle_advance(event)):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		_handle_key(event as InputEventKey)
		return
	if event is InputEventMouseMotion:
		_update_cursor((event as InputEventMouseMotion).position)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_RIGHT:
		return
	if not _selection.is_empty():
		_issue(_create_command(button.position), button.shift_pressed)
	elif _selection.building != null and BuildingPanel.can_rally(_selection.building):
		var category: ProductType.Category = _selection.building.type.produces
		command_issued.emit(
			RallyCommand.new(Entity.Team.PLAYER, category, _cell_at(button.position))
		)


func _handle_key(key: InputEventKey) -> void:
	if not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_Q:
			# Nog een keer Q zet het oprukken weer uit.
			if is_advancing:
				stop_advance()
			else:
				start_advance()
		KEY_F:
			start_strike()
		KEY_G:
			start_strafing()
		KEY_H:
			start_artillery()
		KEY_B:
			start_bridge()
		KEY_U:
			unload(key.shift_pressed)
		KEY_X:
			stop_units()
		KEY_C:
			stop_units(true)


## Geeft true als deze invoer bij het aanwijzen van een doel hoort.
func _handle_support(event: InputEvent) -> bool:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		var chosen: Support = support
		stop_targeting()
		var goal: Vector2i = _cell_at(button.position)
		if _simulation.map.is_in_bounds(goal):
			if chosen == Support.ARTILLERY:
				command_issued.emit(ArtilleryCommand.new(Entity.Team.PLAYER, goal))
			elif chosen == Support.BRIDGE:
				var area: Rect2i = _simulation.bridges.find_bridge(goal)
				if area.has_area():
					command_issued.emit(BridgeCommand.new(_get_engineers(), area))
			else:
				var has_guns: bool = chosen == Support.GUNS
				command_issued.emit(AirStrikeCommand.new(Entity.Team.PLAYER, goal, has_guns))
		return true
	var is_cancelled: bool = event.is_action_pressed("ui_cancel")
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		is_cancelled = true
	if is_cancelled:
		stop_targeting()
	return is_cancelled


## Geeft true als deze invoer bij het oprukken hoort.
func _handle_advance(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key != null and not key.pressed and key.physical_keycode == KEY_SHIFT and _is_chaining:
		stop_advance()
		return true
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_RIGHT:
			advance_to(
				_cell_at(button.position), button.shift_pressed, _attackable_at(button.position)
			)
			return true
		if button.button_index == MOUSE_BUTTON_LEFT:
			# De klik zelf gaat door naar SelectionInput.
			stop_advance()
			return false
	if event.is_action_pressed("ui_cancel"):
		stop_advance()
		return true
	return false


func _create_command(view_position: Vector2) -> Command:
	var units: Array[Unit] = _selection.get_units()
	var enemy: Entity = _attackable_at(view_position) if _is_forced() else _enemy_at(view_position)
	if enemy != null:
		return AttackCommand.new(units, enemy)

	var damaged: Unit = _repairable_at(view_position)
	if damaged != null:
		return MoveCommand.new(units, damaged.get_cell())
	var transport: Unit = _transport_at(view_position)
	if transport != null:
		return BoardCommand.new(units, transport)
	var house: Obstacle = _shelter_at(view_position)
	if house != null:
		return EnterCommand.new(units, house)
	var broken: Rect2i = _broken_bridge_at(view_position)
	if broken.has_area():
		return BridgeCommand.new(units, broken)
	var supply: RefCounted = _supply_at(view_position)
	if supply is SupplyPoint:
		return HarvestCommand.new(units, supply as SupplyPoint)
	if supply is Building:
		return HarvestCommand.new(units, null, supply as Building)
	return MoveCommand.new(units, _cell_at(view_position))


## Een opgeblazen brug onder de muis, als er een engineer is gekozen. Anders een leeg vlak.
func _broken_bridge_at(view_position: Vector2) -> Rect2i:
	if not _simulation.bridges.is_enabled or _get_engineers().is_empty():
		return Rect2i()
	var area: Rect2i = _simulation.bridges.find_bridge(_cell_at(view_position))
	return area if _simulation.bridges.is_blown(area) else Rect2i()


## De voorraad of het depot onder de muis, als er een vrachtwagen is gekozen.
func _supply_at(view_position: Vector2) -> RefCounted:
	var has_truck: bool = _selection.get_units().any(
		func(unit: Unit) -> bool: return unit.harvest != null
	)
	return SupplyPicker.pick(_simulation.map, _to_world(view_position)) if has_truck else null


## Een huis waar minstens één gekozen soldaat in kan, of null.
func _shelter_at(view_position: Vector2) -> Obstacle:
	var soldiers: Array[Unit] = _selection.get_units().filter(GarrisonSystem.can_shelter)
	if soldiers.is_empty():
		return null
	var house: Obstacle = HousePicker.pick(_simulation.map, _to_world(view_position))
	if house == null or not GarrisonSystem.is_open_to(house, Entity.Team.PLAYER):
		return null
	return house if GarrisonSystem.has_room(house) else null


## Een kruis laat zien dat rechtsklikken aanvalt, een hand dat units instappen, een huis
## bezetten of dat een vrachtwagen aan het werk gaat.
func _update_cursor(view_position: Vector2) -> void:
	var can_attack: bool = not _selection.is_empty() and (
		_attackable_at(view_position) if _is_forced() else _enemy_at(view_position)
	) != null
	var can_use: bool = (
		_transport_at(view_position) != null or _supply_at(view_position) != null
		or _shelter_at(view_position) != null or _repairable_at(view_position) != null
		or _broken_bridge_at(view_position).has_area()
	)
	if can_use and not can_attack and not is_advancing and not is_targeting():
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
		return
	_show_cursor(can_attack or is_targeting())


## Zolang de speler oprukt, blijft de cursor van het oprukken staan.
func _show_cursor(is_cross: bool) -> void:
	if is_advancing:
		Input.set_default_cursor_shape(ADVANCE_SHAPE)
		return
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if is_cross else Input.CURSOR_ARROW)


## Een beschadigd eigen voertuig, als er alleen engineers zijn gekozen. Anders null.
func _repairable_at(view_position: Vector2) -> Unit:
	var units: Array[Unit] = _selection.get_units()
	if units.is_empty() or units.any(func(unit: Unit) -> bool: return unit.type.repair_rate <= 0.0):
		return null
	return UnitPicker.pick(
		_simulation.get_team_units(Entity.Team.PLAYER).filter(HealSystem.is_damaged),
		_to_world(view_position)
	)


## Een eigen voertuig met plek voor de geselecteerde soldaten, of null.
func _transport_at(view_position: Vector2) -> Unit:
	var units: Array[Unit] = _selection.get_units()
	if not units.any(func(unit: Unit) -> bool: return unit.is_on_foot()):
		return null
	var transports: Array[Unit] = _simulation.get_team_units(Entity.Team.PLAYER).filter(
		func(unit: Unit) -> bool:
			return unit.type.seats > unit.passengers.size() and not units.has(unit)
	)
	return UnitPicker.pick(transports, _to_world(view_position))


func _enemy_at(view_position: Vector2) -> Entity:
	var enemies: Array[Unit] = _simulation.get_team_units(Entity.Team.ENEMY).filter(
		func(unit: Unit) -> bool: return not unit.combat.is_hidden
	)
	var unit: Unit = UnitPicker.pick(enemies, _to_world(view_position))
	if unit != null:
		return unit
	var house: Obstacle = HousePicker.pick(_simulation.map, _to_world(view_position))
	if house != null and house.team == Entity.Team.ENEMY:
		return house
	var building: Building = _simulation.map.get_occupant(_cell_at(view_position)) as Building
	if building == null or building.team != Entity.Team.ENEMY or building.is_protected():
		return null
	return building


## Een vijand, of anders een huis dat kapot kan.
func _attackable_at(view_position: Vector2) -> Entity:
	var enemy: Entity = _enemy_at(view_position)
	if enemy != null:
		return enemy
	var house: Obstacle = _simulation.map.get_occupant(_cell_at(view_position)) as Obstacle
	if house == null or not house.is_destructible() or house.team == Entity.Team.PLAYER:
		return null
	return house


## Met Ctrl of Cmd ingedrukt val je ook huizen aan.
static func _is_forced() -> bool:
	return Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)


func _cell_at(view_position: Vector2) -> Vector2i:
	return IsoMath.screen_to_cell_id(_to_world(view_position))


func _to_world(view_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * view_position
