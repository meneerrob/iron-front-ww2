class_name EffectsView
extends Node
## Vertaalt gebeurtenissen uit de simulatie naar zichtbare effecten.

## Een klap die de camera laat trillen. Strength 1 is een groot gebouw.
signal ground_shaken(at: Vector2, strength: float)
## Een lichtflits, zodat ook de mist kan oplichten.
signal light_flashed(at: Vector2, radius: float, seconds: float, strength: float)

const WINDOW_HEIGHT: float = 42.0
## Afstand tussen twee schietende ramen, in cellen.
const WINDOW_SPACING: float = 0.45
const EXPLOSION: Texture2D = preload("res://assets/sprites/explosion.png")
const BLAST: Texture2D = preload("res://assets/sprites/blast.png")
const EARTH: Texture2D = preload("res://assets/sprites/earth_burst.png")
const SMOKE: Texture2D = preload("res://assets/sprites/smoke.png")
const DUST: Texture2D = preload("res://assets/sprites/dust.png")
const EXPLOSION_FRAMES: int = 24
## Zoveel ligt de grond in de sheets onder het midden, zie tools/art/effects.py.
const EXPLOSION_GROUND: float = 64.0
const BLAST_GROUND: float = 118.0
const SMOKE_FRAMES: int = 16
const DUST_FRAMES: int = 12
## Schaal van de sheets bij grootte 1.
const EXPLOSION_SCALE: float = 0.72
const SMOKE_SCALE: float = 0.62
const DUST_SCALE: float = 0.75
const BLAST_FRAMES: int = 40
const BLAST_SCALE: float = 0.8
const EARTH_FRAMES: int = 20
const EARTH_SCALE: float = 0.62
## Vanaf deze schade is een schot zwaar genoeg voor een lichtflits.
const HEAVY_SHOT: float = 20.0
## Zoveel voertuigwrakken blijven liggen; daarna verdwijnt steeds het oudste.
const MOST_WRECKS: int = 40
## Seconden tussen twee keer kijken welke wrakken in de weg liggen.
const WRECK_INTERVAL: float = 0.5
## Zo dichtbij rijdt een voertuig over een wrak heen, in cellen.
const WRECK_REACH: float = 0.7

var _layer: Node2D
var _ground: Node2D
var _projectiles: Array[ProjectileView] = []
var _planes: Array[AirStrikeView] = []
var _landings: Array[PlaneLandingView] = []
var _flights: Dictionary[Building, FlightView] = {}
var _simulation: Simulation
var _wrecks: Array[Wreck] = []
var _wreck_wait: float = 0.0


## Layer is de laag die op diepte sorteert, ground ligt daaronder.
func setup(simulation: Simulation, layer: Node2D, ground: Node2D) -> void:
	_simulation = simulation
	_layer = layer
	_ground = ground
	simulation.combat.shot_fired.connect(_on_shot_fired)
	simulation.combat.projectile_launched.connect(_on_projectile_launched)
	simulation.combat.projectile_hit.connect(_on_projectile_hit)
	simulation.combat.flank_hit.connect(_on_flank_hit)
	simulation.combat.shell_landed.connect(_on_shell_landed)
	simulation.barrage_added.connect(_on_barrage_added)
	simulation.gun_fired.connect(_on_gun_fired)
	simulation.air.strike_added.connect(_on_strike_added)
	simulation.air.flak_fired.connect(_on_flak_fired)
	simulation.air.strike_downed.connect(_on_strike_downed)
	simulation.air.strike_crashed.connect(_on_strike_crashed)
	simulation.air.landing_added.connect(_on_landing_added)
	simulation.healing.unit_treated.connect(_on_unit_treated)
	simulation.captures.unit_served.connect(_on_unit_treated)
	for strike: AirStrike in simulation.air.strikes:
		_on_strike_added(strike)
	for landing: PlaneLanding in simulation.air.landings:
		_on_landing_added(landing)
	for barrage: Barrage in simulation.barrages:
		_on_barrage_added(barrage)


func update(weight: float) -> void:
	for view: ProjectileView in _projectiles:
		view.refresh(weight)
	for plane: AirStrikeView in _planes.duplicate():
		plane.refresh(weight * Simulation.TICK_SECONDS)
		if plane.strike.is_finished():
			_planes.erase(plane)
			plane.remove()
	_show_flights(weight * Simulation.TICK_SECONDS)
	for view: PlaneLandingView in _landings:
		var was_flying: bool = view.z_index > 0
		view.refresh(weight * Simulation.TICK_SECONDS)
		if was_flying and view.z_index == 0:
			for i: int in range(3):
				_after(i * 0.12, add_dust.bind(view.position))


func get_planes() -> Array[AirStrikeView]:
	return _planes


## Wie vertrekt krijgt een eigen beeld, tot het toestel terug is of verloren ging.
func _show_flights(extra: float) -> void:
	var runway: Rect2i = _simulation.air.runway
	var is_open: bool = runway.has_area()
	for plane: Building in _simulation.teams[Entity.Team.PLAYER].get_aircraft():
		if is_open and plane.is_flying() and not _flights.has(plane):
			clear_wrecks(runway)
			var view: FlightView = FlightView.new()
			view.setup(plane, runway, _ground)
			_layer.add_child(view)
			_flights[plane] = view
	for plane: Building in _flights.keys():
		_flights[plane].refresh(extra)
		if not plane.is_flying() or plane.combat.is_dead():
			_flights[plane].remove()
			_flights.erase(plane)


func _process(delta: float) -> void:
	_wreck_wait -= delta
	if _wreck_wait <= 0.0 and _simulation != null:
		_wreck_wait = WRECK_INTERVAL
		_tidy_wrecks()


## Wat onder een nieuw gebouw, een trein of een ingestorte brug ligt, verdwijnt.
func clear_wrecks(area: Rect2i) -> void:
	for wreck: Wreck in _wrecks:
		if area.has_point(Vector2i(wreck.cell.round())):
			wreck.vanish()


## Wegen en voorraden blijven zo berijdbaar om te zien: wie over een oud wrak rijdt, ruimt
## het op.
func _tidy_wrecks() -> void:
	var vehicles: Array[Wreck] = _wrecks.filter(
		func(wreck: Wreck) -> bool: return wreck.is_vehicle() and not wreck.is_vanishing()
	)
	for i: int in range(vehicles.size()):
		if i < vehicles.size() - MOST_WRECKS or _is_in_the_way(vehicles[i]):
			vehicles[i].vanish()


func _forget_wreck(wreck: Wreck) -> void:
	_wrecks.erase(wreck)


func _is_in_the_way(wreck: Wreck) -> bool:
	return wreck.is_settled() and _simulation.units.any(
		func(unit: Unit) -> bool:
			return (
				unit.type.is_vehicle()
				and unit.position.distance_squared_to(wreck.cell) < WRECK_REACH * WRECK_REACH
			)
	)


func add_wreck(unit: Unit, sprites: Array[Sprite2D]) -> void:
	var wreck: Wreck = Wreck.new()
	wreck.setup(unit, sprites)
	wreck.smoke_left.connect(_add_smoke.bind(1.3))
	_layer.add_child(wreck)
	_wrecks.append(wreck)
	wreck.tree_exiting.connect(_forget_wreck.bind(wreck))
	if unit.type.is_vehicle():
		var at: Vector2 = IsoMath.cell_to_screen(unit.position)
		_add_blast(at, 0.62)
		_add_debris(at, 9, 250.0)
		_add_crater(at, 1.0)
		ground_shaken.emit(at, 0.35)


## Eerst een grote klap, daarna kleinere ontploffingen verspreid over het gebied.
## Munitie en brandstof gaan het hardst de lucht in.
func add_building_explosion(building: Building) -> void:
	var path: String = building.type.resource_path
	var is_munition: bool = path.contains("ammunition") or path.contains("fuel")
	if building.type.is_bystander and not is_munition:
		_add_collapse(building.get_area(), 0.8)
		return
	_add_collapse(building.get_area(), 1.5 if is_munition else 1.0)
	if is_munition:
		_add_shell_bursts(building.position)


## Losse granaten en vaten die na de klap nog afgaan.
func _add_shell_bursts(cell: Vector2) -> void:
	for i: int in range(7):
		var at: Vector2 = IsoMath.cell_to_screen(cell) + _get_scatter(130.0)
		_after(0.35 + i * 0.22, _add_blast.bind(at, randf_range(0.4, 0.8)))
		_after(0.35 + i * 0.22, _add_debris.bind(at, 5, 340.0))


func add_obstacle_destruction(obstacle: Obstacle) -> void:
	var at: Vector2 = IsoMath.cell_to_screen(obstacle.position)
	if obstacle.type.is_forest:
		for i: int in range(obstacle.type.footprint.x * 2):
			_after(0.75 + i * 0.05, add_dust.bind(at + _get_scatter(70.0)))
	elif obstacle.type.is_explosive:
		_add_collapse(obstacle.get_area(), 1.3 if obstacle.type.blast == null else 1.8)
		_add_shell_bursts(obstacle.position)
	elif obstacle.type.rubble_texture != null:
		_add_collapse(obstacle.get_area(), 0.75)
	else:
		_add_debris(at, 6, 170.0)
		add_dust(at)


func add_bridge_explosion(area: Rect2i) -> void:
	_add_collapse(area, 1.0, false)


## Op het water blijven geen kraters achter.
func _add_collapse(area: Rect2i, size: float, leaves_marks: bool = true) -> void:
	var center: Vector2 = Vector2(area.position) + Vector2(area.size - Vector2i.ONE) * 0.5
	var middle: Vector2 = IsoMath.cell_to_screen(center)
	_add_blast(middle, size, leaves_marks)
	_add_debris(middle, 22, 380.0 * size)
	ground_shaken.emit(middle, size)
	var cells: Array[Vector2i] = MapData.cells_in(area)
	cells.shuffle()
	for i: int in range(cells.size()):
		var at: Vector2 = IsoMath.cell_to_screen(cells[i])
		var wait: float = 0.1 + i * 0.08
		_after(wait, _add_explosion.bind(at, randf_range(0.7, 1.2)))
		_after(wait + 0.1, _add_smoke.bind(at + Vector2(0.0, -20.0), 2.4))
		if leaves_marks:
			_after(wait, _add_crater.bind(at, randf_range(0.8, 1.2)))
		_after(wait + 0.2, add_dust.bind(at + _get_scatter(40.0)))


func _after(seconds: float, action: Callable) -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(action)


func _get_scatter(radius: float) -> Vector2:
	return Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)) * radius


## Opstuivend stof achter een voertuig.
func add_dust(at: Vector2) -> void:
	var effect: SheetEffect = SheetEffect.new()
	effect.setup(DUST, DUST_FRAMES, 0.8)
	effect.position = at + Vector2(randf_range(-6.0, 6.0), 0.0)
	effect.offset.y = -12.0
	effect.scale = Vector2.ONE * DUST_SCALE * randf_range(0.8, 1.2)
	_layer.add_child(effect)


func _on_shot_fired(shooter: Entity, target: Entity) -> void:
	var tracer: Tracer = Tracer.new()
	var from: Vector2 = _get_muzzle(shooter, target)
	if shooter.get_weapon().projectile_speed > 0.0:
		tracer.setup(from, from, 17.0)
	else:
		tracer.setup(from, _get_hit_point(shooter, target), 8.0)
	_layer.add_child(tracer)
	if shooter.get_weapon().is_heavy_shell():
		_add_howitzer_shot(from, shooter.position)
		return
	# Een scherpschutter richt veel schade aan, maar heeft gewoon een geweer.
	if shooter.get_weapon().damage >= HEAVY_SHOT and not shooter.get_weapon().picks_infantry:
		_add_flash(from, 90.0, 0.14, 0.7)
		if not shooter.get_weapon().is_indirect:
			_add_smoke(from, 0.7)


func _on_barrage_added(barrage: Barrage) -> void:
	barrage.shell_announced.connect(_on_shell_announced)


## Vuurflits en rook aan de loop van een houwitser.
func _on_gun_fired(gun: Building) -> void:
	var direction: Vector2 = Vector2.from_angle(gun.combat.turret_angle)
	var from: Vector2 = IsoMath.cell_to_screen(gun.position + direction * gun.type.muzzle.x)
	from.y -= gun.type.muzzle.y
	_add_howitzer_shot(from, gun.position)


func _add_howitzer_shot(from: Vector2, cell: Vector2) -> void:
	_add_flash(from, 260.0, 0.3, 0.95)
	for i: int in range(4):
		_after(i * 0.07, _add_smoke.bind(from + _get_scatter(16.0), 1.8))
	add_dust(IsoMath.cell_to_screen(cell))
	ground_shaken.emit(from, 0.3)


func _on_strike_added(strike: AirStrike) -> void:
	var view: AirStrikeView = AirStrikeView.new()
	view.setup(strike, _ground)
	_layer.add_child(view)
	_planes.append(view)
	# De plekken waar straks bommen vallen, zijn te zien vanaf de sirene, of zodra de eigen
	# toestellen opstijgen.
	if not strike.is_raid() and (strike.is_strafing or strike.elapsed >= 0.0):
		return
	for i: int in range(strike.dropped, AirStrike.BOMBS):
		_on_shell_announced(strike.get_impact(i), strike.get_impact_time(i) - strike.elapsed, 1.0)


func _on_landing_added(landing: PlaneLanding) -> void:
	var view: PlaneLandingView = PlaneLandingView.new()
	view.setup(landing, _ground)
	clear_wrecks(_simulation.air.runway)
	_layer.add_child(view)
	_landings.append(view)


## Lichtspoor omhoog en een zwart wolkje vlak bij het vliegtuig.
func _on_flak_fired(gun: Building, strike: AirStrike) -> void:
	var plane: AirStrikeView = _find_plane(strike)
	if plane == null:
		return
	var direction: Vector2 = Vector2.from_angle(gun.combat.turret_angle)
	var from: Vector2 = IsoMath.cell_to_screen(gun.position + direction * gun.type.muzzle.x)
	from.y -= gun.type.muzzle.y
	var at: Vector2 = plane.get_plane_position() + _get_scatter(85.0)
	var tracer: Tracer = Tracer.new()
	tracer.setup(from, at, 7.0)
	tracer.z_index = 3
	_layer.add_child(tracer)
	_add_flash(from, 60.0, 0.1, 0.6)
	_add_flak_burst(at)


func _add_flak_burst(at: Vector2) -> void:
	var burst: SheetEffect = SheetEffect.new()
	burst.setup(SMOKE, SMOKE_FRAMES, 1.1)
	burst.position = at
	burst.scale = Vector2.ONE * 0.6
	burst.modulate = Color(0.3, 0.29, 0.28)
	burst.z_index = 4
	_layer.add_child(burst)


func _on_strike_downed(strike: AirStrike) -> void:
	var plane: AirStrikeView = _find_plane(strike)
	if plane == null:
		return
	var hit: SheetEffect = SheetEffect.new()
	hit.setup(EXPLOSION, EXPLOSION_FRAMES, 0.7)
	hit.position = plane.get_plane_position()
	hit.scale = Vector2.ONE * 0.7
	hit.z_index = 4
	_layer.add_child(hit)
	for i: int in range(9):
		_after(i * 0.11, _leave_smoke_trail.bind(weakref(plane)))


func _leave_smoke_trail(reference: WeakRef) -> void:
	var plane: AirStrikeView = reference.get_ref()
	if plane != null and _planes.has(plane):
		_add_flak_burst(plane.get_plane_position())


func _on_strike_crashed(strike: AirStrike) -> void:
	var at: Vector2 = IsoMath.cell_to_screen(strike.get_position())
	_add_blast(at, 0.7)
	_add_debris(at, 10, 260.0)
	_add_crater(at, 1.1)
	ground_shaken.emit(at, 0.5)


func _find_plane(strike: AirStrike) -> AirStrikeView:
	for plane: AirStrikeView in _planes:
		if plane.strike == strike:
			return plane
	return null


func _on_unit_treated(patient: Unit) -> void:
	if patient.type.is_vehicle():
		var wrench: RepairMark = RepairMark.new()
		var top: float = patient.type.body_rect.position.y
		wrench.position = IsoMath.cell_to_screen(patient.position) + Vector2(randf_range(-10.0, 10.0), top)
		wrench.z_index = 1
		_layer.add_child(wrench)
		return
	var mark: HealMark = HealMark.new()
	mark.position = IsoMath.cell_to_screen(patient.position) + Vector2(randf_range(-8.0, 8.0), -46.0)
	mark.z_index = 1
	_layer.add_child(mark)


## Een donkere stip op de grond groeit tot de granaat inslaat.
func _on_shell_announced(at: Vector2, seconds: float, glow: float = 0.0) -> void:
	var mark: ShellMark = ShellMark.new()
	mark.setup(IsoMath.cell_to_screen(at), seconds, glow)
	_layer.add_child(mark)


func _on_shell_landed(at: Vector2, weapon: WeaponType) -> void:
	var place: Vector2 = IsoMath.cell_to_screen(at)
	if weapon == AirSupport.STRAFE:
		_add_bullets(place)
		return
	if weapon == AirSupport.BOMB or weapon == AirSupport.RAID_BOMB:
		_add_blast(place, 0.85 if weapon == AirSupport.BOMB else 0.7)
	_add_shell_impact(place)


## Inslag van een zware granaat.
func _add_shell_impact(place: Vector2) -> void:
	_add_explosion(place, 0.9)
	_add_earth(place, 1.7)
	_add_ring(place, 110.0)
	_add_scorch(place, 0.85)
	_add_debris(place, 8, 280.0)
	_add_crater(place, randf_range(0.9, 1.25))
	ground_shaken.emit(place, 0.45)


## Opspattende grond waar de kogels van een vliegtuig inslaan.
func _add_bullets(place: Vector2) -> void:
	_add_earth(place + _get_scatter(14.0), 0.62)
	_add_flash(place, 45.0, 0.08, 0.35)
	if randf() < 0.3:
		_add_debris(place, 2, 150.0)
		_add_crater(place, randf_range(0.2, 0.3))


func _on_projectile_launched(projectile: Projectile) -> void:
	var view: ProjectileView = ProjectileView.new()
	view.setup(projectile)
	view.smoke_left.connect(_add_smoke.bind(0.5))
	_projectiles.append(view)
	_layer.add_child(view)


func _on_projectile_hit(projectile: Projectile) -> void:
	var at: Vector2 = IsoMath.cell_to_screen(projectile.position)
	if projectile.weapon.is_heavy_shell():
		_add_shell_impact(at)
	elif projectile.weapon.is_indirect:
		_add_earth(at, 1.15)
		_add_ring(at, 60.0)
		_add_debris(at, 4, 200.0)
	else:
		_add_explosion(at, 0.68)
		_add_debris(at, 4, 190.0)
		_add_scorch(at, 0.4)
	var leaves_crater: bool = projectile.weapon.splash_radius > 0.0 or randf() < 0.35
	if leaves_crater and not projectile.weapon.is_heavy_shell():
		_add_crater(IsoMath.cell_to_screen(projectile.position), randf_range(0.4, 0.6))
	for view: ProjectileView in _projectiles:
		if view.projectile == projectile:
			_projectiles.erase(view)
			view.queue_free()
			return


## Extra brokstukken en pijltjes laten zien dat omtrekken loont.
func _on_flank_hit(victim: Entity, face: FlankArmor.Face) -> void:
	var at: Vector2 = IsoMath.cell_to_screen(victim.position)
	var is_rear: bool = face == FlankArmor.Face.REAR
	_add_flash(at, 170.0 if is_rear else 130.0, 0.2, 0.8)
	_add_debris(at, 7 if is_rear else 4, 240.0)
	var mark: FlankMark = FlankMark.new()
	mark.setup(at + Vector2(randf_range(-8.0, 8.0), -62.0), face)
	_layer.add_child(mark)


## Kogels op een huis slaan in op de muur, ter hoogte van de ramen.
func _get_hit_point(shooter: Entity, target: Entity) -> Vector2:
	if target is Obstacle:
		var wall: Vector2 = target.get_closest_point(shooter.position)
		return IsoMath.cell_to_screen(wall) + Vector2(randf_range(-24.0, 24.0), -WINDOW_HEIGHT)
	return IsoMath.cell_to_screen(target.position) + Vector2(0.0, -20.0)


## Een raam in de muur aan de kant van het doel; iedereen in het huis heeft een eigen raam.
func _get_window(soldier: Unit, target: Entity) -> Vector2:
	var area: Rect2 = Rect2(soldier.shelter.get_area())
	area.position -= Vector2(0.5, 0.5)
	var wall: Vector2 = soldier.get_fire_point(target)
	var is_along_x: bool = is_equal_approx(wall.y, area.position.y) or is_equal_approx(wall.y, area.end.y)
	var step: float = (soldier.shelter.occupants.find(soldier) - 1.5) * WINDOW_SPACING
	wall += Vector2(step, 0.0) if is_along_x else Vector2(0.0, step)
	return IsoMath.cell_to_screen(wall.clamp(area.position, area.end)) - Vector2(0.0, WINDOW_HEIGHT)


func _get_muzzle(shooter: Entity, target: Entity) -> Vector2:
	var soldier: Unit = shooter as Unit
	if soldier != null and soldier.shelter != null:
		return _get_window(soldier, target)
	var direction: Vector2 = (target.position - shooter.position).normalized()
	var muzzle: Vector2 = shooter.get_muzzle()
	var ground: Vector2 = IsoMath.cell_to_screen(shooter.position + direction * muzzle.x)
	return ground - Vector2(0.0, muzzle.y)


## Een schokgolf en een verschroeide plek liggen op de grond, onder alle schaduwen.
func _add_ring(at: Vector2, radius: float) -> void:
	var ring: DustRing = DustRing.new()
	ring.setup(at, radius)
	_ground.add_child(ring)


func _add_scorch(at: Vector2, size: float) -> void:
	var scorch: Scorch = Scorch.new()
	scorch.setup(at, size)
	_ground.add_child(scorch)
	_ground.move_child(scorch, 0)


func _add_crater(at: Vector2, size: float) -> void:
	var crater: Crater = Crater.new()
	crater.setup(at, size)
	_ground.add_child(crater)
	# Onder de schaduwen en de brug.
	_ground.move_child(crater, 0)


func _add_explosion(at: Vector2, size: float) -> void:
	var effect: SheetEffect = SheetEffect.new()
	effect.setup(EXPLOSION, EXPLOSION_FRAMES, 1.0)
	# Iets naar voren sorteren, zodat de explosie over het doel valt.
	effect.position = at + Vector2(0.0, 24.0)
	effect.scale = Vector2.ONE * size * EXPLOSION_SCALE
	effect.flip_h = randf() < 0.5
	effect.offset.y = -24.0 / effect.scale.y - EXPLOSION_GROUND
	_layer.add_child(effect)
	_add_flash(at, 150.0 * size, 0.18, 0.65)


func _add_blast(at: Vector2, size: float, leaves_mark: bool = true) -> void:
	var effect: SheetEffect = SheetEffect.new()
	effect.setup(BLAST, BLAST_FRAMES, 2.4)
	effect.position = at + Vector2(0.0, 40.0)
	effect.scale = Vector2.ONE * size * BLAST_SCALE * randf_range(0.92, 1.08)
	effect.flip_h = randf() < 0.5
	effect.offset.y = -40.0 / effect.scale.y - BLAST_GROUND
	_layer.add_child(effect)
	_add_flash(at, 380.0 * size, 0.35, 1.0)
	_add_ring(at, 170.0 * size)
	if leaves_mark:
		_add_scorch(at, size * 1.3)


func _add_earth(at: Vector2, size: float) -> void:
	var effect: SheetEffect = SheetEffect.new()
	effect.setup(EARTH, EARTH_FRAMES, 0.95)
	effect.position = at + Vector2(0.0, 20.0)
	effect.scale = Vector2.ONE * size * EARTH_SCALE
	effect.flip_h = randf() < 0.5
	effect.offset.y = -20.0 / effect.scale.y - 52.0
	_layer.add_child(effect)
	_add_flash(at, 110.0 * size, 0.2, 0.7)


func _add_debris(at: Vector2, count: int, power: float) -> void:
	for i: int in range(count):
		var piece: Debris = Debris.new()
		piece.setup(at + _get_scatter(20.0), power * randf_range(0.6, 1.0))
		_layer.add_child(piece)


func _add_flash(at: Vector2, radius: float, seconds: float, strength: float) -> void:
	var flash: LightFlash = LightFlash.new()
	flash.setup(radius, seconds, strength)
	flash.position = at
	_layer.add_child(flash)
	light_flashed.emit(at, radius, seconds, strength)


func _add_smoke(at: Vector2, size: float) -> void:
	var effect: SheetEffect = SheetEffect.new()
	effect.setup(SMOKE, SMOKE_FRAMES, 0.9 if size < 1.0 else 1.8)
	effect.z_index = 1
	effect.position = at
	effect.scale = Vector2.ONE * size * SMOKE_SCALE
	_layer.add_child(effect)
	var drift: Vector2 = at + Vector2(10.0, -30.0) * size
	effect.create_tween().tween_property(effect, "position", drift, 1.8)
