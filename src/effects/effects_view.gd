class_name EffectsView
extends Node
## Vertaalt gebeurtenissen uit de simulatie naar zichtbare effecten.

const EXPLOSION: Texture2D = preload("res://assets/placeholder/explosion.png")
const SMOKE: Texture2D = preload("res://assets/placeholder/smoke.png")
const EXPLOSION_FRAMES: int = 16
const SMOKE_FRAMES: int = 8

var _layer: Node2D
var _projectiles: Array[ProjectileView] = []


## Layer is de laag die op diepte sorteert.
func setup(simulation: Simulation, layer: Node2D) -> void:
	_layer = layer
	simulation.combat.shot_fired.connect(_on_shot_fired)
	simulation.combat.projectile_launched.connect(_on_projectile_launched)
	simulation.combat.projectile_hit.connect(_on_projectile_hit)


func update(weight: float) -> void:
	for view: ProjectileView in _projectiles:
		view.refresh(weight)


func add_wreck(unit: Unit, sprites: Array[Sprite2D]) -> void:
	var wreck: Wreck = Wreck.new()
	wreck.setup(unit, sprites)
	wreck.smoke_left.connect(_add_smoke.bind(1.3))
	_layer.add_child(wreck)
	if unit.type.is_vehicle():
		_add_explosion(IsoMath.cell_to_screen(unit.position), 1.25)


## Een reeks ontploffingen verspreid over het gebouw.
func add_building_explosion(building: Building) -> void:
	var cells: Array[Vector2i] = MapData.cells_in(building.get_area())
	cells.shuffle()
	for i: int in range(cells.size()):
		var at: Vector2 = IsoMath.cell_to_screen(cells[i])
		var tween: Tween = create_tween()
		tween.tween_interval(i * 0.07)
		tween.tween_callback(_add_explosion.bind(at, randf_range(0.9, 1.5)))
		tween.tween_callback(_add_smoke.bind(at + Vector2(0.0, -20.0), 2.2))


func _on_shot_fired(shooter: Entity, target: Entity) -> void:
	var tracer: Tracer = Tracer.new()
	var from: Vector2 = _get_muzzle(shooter, target)
	if shooter.get_weapon().projectile_speed > 0.0:
		tracer.setup(from, from, 11.0)
	else:
		tracer.setup(from, IsoMath.cell_to_screen(target.position) + Vector2(0.0, -18.0), 4.0)
	_layer.add_child(tracer)


func _on_projectile_launched(projectile: Projectile) -> void:
	var view: ProjectileView = ProjectileView.new()
	view.setup(projectile)
	view.smoke_left.connect(_add_smoke.bind(0.5))
	_projectiles.append(view)
	_layer.add_child(view)


func _on_projectile_hit(projectile: Projectile) -> void:
	_add_explosion(IsoMath.cell_to_screen(projectile.position), 0.55)
	for view: ProjectileView in _projectiles:
		if view.projectile == projectile:
			_projectiles.erase(view)
			view.queue_free()
			return


func _get_muzzle(shooter: Entity, target: Entity) -> Vector2:
	var direction: Vector2 = IsoMath.cell_to_screen(target.position - shooter.position).normalized()
	var muzzle: Vector2 = shooter.get_muzzle()
	var ground: Vector2 = IsoMath.cell_to_screen(shooter.position) + direction * muzzle.x
	return ground - Vector2(0.0, muzzle.y)


func _add_explosion(at: Vector2, size: float) -> void:
	var effect: SheetEffect = SheetEffect.new()
	effect.setup(EXPLOSION, EXPLOSION_FRAMES, 0.75)
	# Iets naar voren sorteren, zodat de explosie over het doel valt.
	effect.position = at + Vector2(0.0, 24.0)
	effect.offset.y = (-24.0 - 18.0) / size
	effect.scale = Vector2.ONE * size
	_layer.add_child(effect)


func _add_smoke(at: Vector2, size: float) -> void:
	var effect: SheetEffect = SheetEffect.new()
	effect.setup(SMOKE, SMOKE_FRAMES, 0.9 if size < 1.0 else 1.8)
	effect.z_index = 1
	effect.position = at
	effect.scale = Vector2.ONE * size
	_layer.add_child(effect)
	var drift: Vector2 = at + Vector2(10.0, -30.0) * size
	effect.create_tween().tween_property(effect, "position", drift, 1.8)
