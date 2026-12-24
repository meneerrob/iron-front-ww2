class_name ObjectLayer
extends Node2D
## Bevat alles wat op diepte sorteert: obstakels, gebouwen, voorraden en units.

const APRON: Texture2D = preload("res://assets/sprites/apron.png")

## Laag onder alle objecten, voor schaduwen en platte elementen.
@export var ground: Node2D

var _unit_views: Dictionary[Unit, UnitView] = {}
var _obstacle_views: Dictionary[Obstacle, ObstacleView] = {}
var _building_views: Dictionary[Building, BuildingView] = {}
var _craft_views: Dictionary[LandingCraft, LandingCraftView] = {}
var _supply_views: Array[SupplyPointView] = []


func _init() -> void:
	y_sort_enabled = true


func add_obstacle(obstacle: Obstacle) -> void:
	var type: ObstacleType = obstacle.type
	if obstacle.combat.is_dead():
		_add_rubble(obstacle)
		return
	if type.is_flat:
		var sprite: Sprite2D = Art.create_sheet_sprite(type.texture, 1, type.anchor)
		sprite.hframes = 1
		sprite.position = StripSprites.get_corner(obstacle.cell)
		ground.add_child(sprite)
		return
	var view: ObstacleView = ObstacleView.new()
	if type.shadow_texture != null:
		view.shadow = _add_shadow(type.shadow_texture, type.shadow_anchor, obstacle.cell)
	view.setup(obstacle)
	add_child(view)
	if type.rotor_texture != null:
		view.rotor_shadow = _add_rotor(type, view)
	_obstacle_views[obstacle] = view


## Laat na schade of verwoesting zien hoe een obstakel eraan toe is.
func show_obstacle_damage(obstacle: Obstacle) -> void:
	if _obstacle_views.has(obstacle):
		_obstacle_views[obstacle].show_damage()


func remove_obstacle(obstacle: Obstacle) -> void:
	if not _obstacle_views.has(obstacle):
		return
	_obstacle_views[obstacle].remove()
	_obstacle_views.erase(obstacle)
	_add_rubble(obstacle)


func add_supply_point(point: SupplyPoint) -> void:
	_add_shadow(SupplyPointView.SHADOW, SupplyPointView.SHADOW_ANCHOR, point.cell)
	var view: SupplyPointView = SupplyPointView.new()
	view.setup(point)
	add_child(view)
	_supply_views.append(view)


func add_building(building: Building, is_animated: bool) -> void:
	var view: BuildingView = BuildingView.new()
	view.setup(building)
	view.apron = _add_apron(building.get_area())
	view.shadow = _add_shadow(building.type.shadow_texture, building.type.shadow_anchor, building.cell)
	add_child(view)
	_building_views[building] = view
	if is_animated:
		view.play_construction()


func remove_building(building: Building) -> void:
	_building_views[building].shadow.queue_free()
	_building_views[building].fade_apron()
	_building_views[building].queue_free()
	_building_views.erase(building)


func add_landing_craft(craft: LandingCraft) -> void:
	var view: LandingCraftView = LandingCraftView.new()
	view.setup(craft)
	add_child(view)
	_craft_views[craft] = view


func remove_landing_craft(craft: LandingCraft) -> void:
	_craft_views[craft].queue_free()
	_craft_views.erase(craft)


func add_unit(unit: Unit) -> void:
	var view: UnitView = UnitView.new()
	view.setup(unit)
	add_child(view)
	_unit_views[unit] = view


## Haalt een unit weg en geeft zijn sprites terug, voor het wrak.
func remove_unit(unit: Unit) -> Array[Sprite2D]:
	var view: UnitView = _unit_views[unit]
	_unit_views.erase(unit)
	view.queue_free()
	return view.release_sprites()


## Weight is hoever we tussen de vorige en de huidige simulatietik zitten.
func update(weight: float) -> void:
	for view: UnitView in _unit_views.values():
		view.refresh(weight)
	for view: BuildingView in _building_views.values():
		view.refresh()
	for view: SupplyPointView in _supply_views:
		view.refresh()
	for view: LandingCraftView in _craft_views.values():
		view.refresh(weight)


## Terugslag en mondingsvuur horen bij de schutter.
func show_shot(shooter: Entity) -> void:
	if _unit_views.has(shooter as Unit):
		_unit_views[shooter as Unit].kick()
	elif _building_views.has(shooter as Building):
		_building_views[shooter as Building].kick()


func show_selection(selected: Array[Unit]) -> void:
	for unit: Unit in _unit_views:
		_unit_views[unit].is_selected = selected.has(unit)


func _add_rotor(type: ObstacleType, view: Node2D) -> Node2D:
	var shadow_parent: Node2D = Node2D.new()
	shadow_parent.position = view.position
	ground.add_child(shadow_parent)
	var rotor: Rotor = Rotor.new()
	rotor.setup(type, shadow_parent)
	view.add_child(rotor)
	return shadow_parent


func _add_rubble(obstacle: Obstacle) -> void:
	var type: ObstacleType = obstacle.type
	if type.rubble_texture == null:
		return
	var sprite: Sprite2D = Art.create_sheet_sprite(type.rubble_texture, 1, type.rubble_anchor)
	sprite.hframes = 1
	sprite.position = StripSprites.get_corner(obstacle.cell)
	ground.add_child(sprite)


## Vertrapte aarde rond een gebouw, zodat het niet los op het gras staat.
func _add_apron(area: Rect2i) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = APRON
	var center: Vector2 = Vector2(area.position) + Vector2(area.size - Vector2i.ONE) * 0.5
	sprite.position = IsoMath.cell_to_screen(center)
	# De afbeelding is een ruit van twee cellen, met een zachte rand erbuiten.
	var cells: Vector2 = Vector2(area.size) + Vector2.ONE * 1.5
	var size: Vector2 = Vector2(cells.x + cells.y, cells.x + cells.y) * IsoMath.HALF_TILE
	sprite.scale = size / sprite.texture.get_size()
	ground.add_child(sprite)
	ground.move_child(sprite, 0)
	return sprite


func _add_shadow(texture: Texture2D, anchor: Vector2, cell: Vector2i) -> Sprite2D:
	var shadow: Sprite2D = StripSprites.create_shadow(texture, anchor, cell)
	ground.add_child(shadow)
	return shadow
