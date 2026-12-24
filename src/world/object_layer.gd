class_name ObjectLayer
extends Node2D
## Bevat alles wat op diepte sorteert: obstakels, gebouwen, voorraden en units.

## Laag onder alle objecten, voor schaduwen en platte elementen.
@export var ground: Node2D

var _unit_views: Dictionary[Unit, UnitView] = {}
var _building_views: Dictionary[Building, BuildingView] = {}
var _craft_views: Dictionary[LandingCraft, LandingCraftView] = {}
var _supply_views: Array[SupplyPointView] = []


func _init() -> void:
	y_sort_enabled = true


func add_obstacle(obstacle: Obstacle) -> void:
	var type: ObstacleType = obstacle.type
	if type.shadow_texture != null:
		_add_shadow(type.shadow_texture, type.shadow_anchor, obstacle.cell)
	var view: Node2D = Node2D.new()
	view.position = StripSprites.get_corner(obstacle.cell)
	if type.is_flat:
		var sprite: Sprite2D = Art.create_sheet_sprite(type.texture, 1, type.anchor)
		sprite.hframes = 1
		view.add_child(sprite)
		ground.add_child(view)
	else:
		StripSprites.add_to(view, type.texture, type.anchor, type.footprint)
		add_child(view)
		if type.rotor_texture != null:
			_add_rotor(type, view)


func add_supply_point(point: SupplyPoint) -> void:
	_add_shadow(SupplyPointView.SHADOW, SupplyPointView.SHADOW_ANCHOR, point.cell)
	var view: SupplyPointView = SupplyPointView.new()
	view.setup(point)
	add_child(view)
	_supply_views.append(view)


func add_building(building: Building, is_animated: bool) -> void:
	var view: BuildingView = BuildingView.new()
	view.setup(building)
	view.shadow = _add_shadow(building.type.shadow_texture, building.type.shadow_anchor, building.cell)
	add_child(view)
	_building_views[building] = view
	if is_animated:
		view.play_construction()


func remove_building(building: Building) -> void:
	_building_views[building].shadow.queue_free()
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


func show_selection(selected: Array[Unit]) -> void:
	for unit: Unit in _unit_views:
		_unit_views[unit].is_selected = selected.has(unit)


func _add_rotor(type: ObstacleType, view: Node2D) -> void:
	var shadow_parent: Node2D = Node2D.new()
	shadow_parent.position = view.position
	ground.add_child(shadow_parent)
	var rotor: Rotor = Rotor.new()
	rotor.setup(type, shadow_parent)
	view.add_child(rotor)


func _add_shadow(texture: Texture2D, anchor: Vector2, cell: Vector2i) -> Sprite2D:
	var shadow: Sprite2D = StripSprites.create_shadow(texture, anchor, cell)
	ground.add_child(shadow)
	return shadow
