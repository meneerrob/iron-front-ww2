class_name ObjectLayer
extends Node2D
## Bevat alles wat op diepte sorteert: obstakels, gebouwen, voorraden en units.

const APRON: Texture2D = preload("res://assets/sprites/apron.png")
const BRIDGE: Texture2D = preload("res://assets/sprites/bridge.png")
const BROKEN_BRIDGE: Texture2D = preload("res://assets/sprites/bridge_broken.png")

const FOREST_SHADOW: float = 0.62
## Buiten de kaart is alles iets donkerder, net als de grond.
const BACKDROP_LIGHT: float = 0.75

## Platgelopen sneeuw rond een gebouw.
const WINTER_APRON: Color = Color(1.3, 1.35, 1.5, 0.45)

## Laag onder alle objecten, voor schaduwen en platte elementen.
@export var ground: Node2D

var _unit_views: Dictionary[Unit, UnitView] = {}
var _obstacle_views: Dictionary[Obstacle, ObstacleView] = {}
var _building_views: Dictionary[Building, BuildingView] = {}
var _craft_views: Dictionary[LandingCraft, LandingCraftView] = {}
var _train_views: Dictionary[Train, TrainView] = {}
var _garrison_views: Dictionary[Obstacle, GarrisonView] = {}
## De bruggen die langs x lopen, per achterste cel.
var _bridges: Dictionary[Vector2i, Sprite2D] = {}
var _capture_views: Dictionary[CapturePoint, CaptureView] = {}
var _bridge_work_views: Dictionary[Rect2i, BridgeWorkView] = {}
var _supply_views: Array[SupplyPointView] = []
## Bomen die nu (half) doorzichtig zijn.
var _faded: Dictionary[Obstacle, bool] = {}
var _map: MapData
var _dressing: BaseDressing = BaseDressing.new()


func setup(map: MapData) -> void:
	_map = map
	add_child(_dressing)
	_dressing.setup(map, ground)


func _init() -> void:
	y_sort_enabled = true


func add_obstacle(obstacle: Obstacle) -> void:
	var type: ObstacleType = obstacle.type
	if obstacle.combat.is_dead():
		_add_rubble(obstacle)
		return
	if type.is_flat:
		var flat: Sprite2D = _add_flat(obstacle)
		if type.texture == BRIDGE:
			_bridges[obstacle.cell] = flat
		return
	var view: ObstacleView = ObstacleView.new()
	if type.shadow_texture != null and not _is_deep_in_forest(obstacle):
		view.shadow = _add_shadow(
			type.get_shadow_at(obstacle.cell), type.shadow_anchor, obstacle.cell
		)
		# In een bos vallen veel schaduwen over elkaar heen.
		view.shadow.modulate.a = FOREST_SHADOW if type.is_forest else 1.0
	view.setup(obstacle)
	add_child(view)
	if type.rotor_texture != null:
		view.rotor_shadow = _add_rotor(type, view)
	_obstacle_views[obstacle] = view


## Landschap buiten de kaart: niemand komt er en er gebeurt niets mee.
func add_backdrop(obstacle: Obstacle, visibility: float) -> void:
	var type: ObstacleType = obstacle.type
	if type.is_flat:
		_add_flat(obstacle).modulate.a = visibility
		return
	if type.shadow_texture != null:
		var shadow: Sprite2D = _add_shadow(
			type.get_shadow_at(obstacle.cell), type.shadow_anchor, obstacle.cell
		)
		shadow.modulate.a = visibility * (FOREST_SHADOW if type.is_forest else 1.0)
	var view: ObstacleView = ObstacleView.new()
	view.setup(obstacle)
	view.modulate = Color(BACKDROP_LIGHT, BACKDROP_LIGHT, BACKDROP_LIGHT, visibility)
	add_child(view)


## Laat na schade of verwoesting zien hoe een obstakel eraan toe is.
func show_obstacle_damage(obstacle: Obstacle) -> void:
	if _obstacle_views.has(obstacle):
		_obstacle_views[obstacle].show_damage()


func remove_obstacle(obstacle: Obstacle) -> void:
	if not _obstacle_views.has(obstacle):
		return
	if obstacle.type.is_forest:
		_obstacle_views[obstacle].fall()
		_faded.erase(obstacle)
	else:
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
	# Geparkeerde toestellen staan op beton, niet op kale grond.
	view.apron.visible = not building.type.is_bystander
	view.shadow = _add_shadow(building.type.shadow_texture, building.type.shadow_anchor, building.cell)
	add_child(view)
	_building_views[building] = view
	_dressing.add(building, is_animated)
	if is_animated:
		view.play_construction()


func remove_building(building: Building) -> void:
	_building_views[building].shadow.queue_free()
	_building_views[building].fade_apron()
	_building_views[building].queue_free()
	_building_views.erase(building)
	_dressing.remove(building)


## Een uitgebrand toestel blijft liggen; units kunnen erlangs.
func add_building_wreck(building: Building) -> void:
	if building.type.wreck_texture != null:
		_add_remains(building.type.wreck_texture, building.type.wreck_anchor, building.cell)


func show_building_life(building: Building, has_power: bool, is_busy: bool) -> void:
	if _building_views.has(building):
		_building_views[building].show_life(has_power, is_busy)


## Zoeklichten bij luchtafweer volgen de vliegtuigen in de lucht.
func light_up(planes: Array[AirStrikeView]) -> void:
	for view: BuildingView in _building_views.values():
		view.light_up(planes)


## Een vliegtuig dat een aanval uitvoert, staat zolang niet op zijn plek.
func show_aircraft(building: Building, is_home: bool) -> void:
	if _building_views.has(building):
		_building_views[building].visible = is_home
		_building_views[building].shadow.visible = is_home


func add_landing_craft(craft: LandingCraft) -> void:
	var view: LandingCraftView = LandingCraftView.new()
	view.setup(craft)
	add_child(view)
	_craft_views[craft] = view


func remove_landing_craft(craft: LandingCraft) -> void:
	_craft_views[craft].queue_free()
	_craft_views.erase(craft)


func add_train(train: Train) -> void:
	var view: TrainView = TrainView.new()
	view.setup(train, _map.size.x, ground)
	add_child(view)
	_train_views[train] = view


func remove_train(train: Train) -> void:
	_train_views[train].remove()
	_train_views.erase(train)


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
	for unit: Unit in _unit_views:
		var view: UnitView = _unit_views[unit]
		view.has_cover = view.is_selected and unit.is_on_foot() and _map.gives_cover(unit.get_cell())
		view.is_in_trench = unit.is_on_foot() and _map.is_trench(unit.get_cell())
		view.refresh(weight)
		# Wie in een huis zit, is alleen aan dat huis te zien.
		view.visible = view.visible and unit.shelter == null
	_show_garrisons()
	for view: BuildingView in _building_views.values():
		view.refresh()
	for view: SupplyPointView in _supply_views:
		view.refresh()
	for view: LandingCraftView in _craft_views.values():
		view.refresh(weight)
	for view: TrainView in _train_views.values():
		view.refresh(weight)
	_fade_trees()
	_dressing.update()


## Vlaggenmasten bij gebouwen die te veroveren zijn; met het gebouw verdwijnt ook de mast.
func show_captures(points: Array[CapturePoint]) -> void:
	for point: CapturePoint in _capture_views.keys():
		if not points.has(point):
			_capture_views[point].queue_free()
			_capture_views.erase(point)
	for point: CapturePoint in points:
		if not _capture_views.has(point):
			var view: CaptureView = CaptureView.new()
			view.setup(point)
			add_child(view)
			_capture_views[point] = view
		_capture_views[point].refresh(get_process_delta_time())


## Alleen zolang er een engineer bezig is.
func show_bridge_work(bridges: BridgeSystem) -> void:
	var active: Dictionary[Rect2i, bool] = {}
	for unit: Unit in _unit_views:
		if unit.is_at_bridge:
			active[unit.bridge] = true
	for area: Rect2i in _bridge_work_views.keys():
		if not active.has(area):
			_bridge_work_views[area].queue_free()
			_bridge_work_views.erase(area)
	for area: Rect2i in active:
		if not _bridge_work_views.has(area):
			var view: BridgeWorkView = BridgeWorkView.new()
			view.setup(area)
			add_child(view)
			_bridge_work_views[area] = view
		_bridge_work_views[area].show_progress(bridges.get_share(area), bridges.is_blown(area))


## Terugslag en mondingsvuur horen bij de schutter.
func show_shot(shooter: Entity) -> void:
	if _unit_views.has(shooter as Unit):
		_unit_views[shooter as Unit].kick()
	elif _building_views.has(shooter as Building):
		_building_views[shooter as Building].kick()


func show_selection(selected: Array[Unit]) -> void:
	for unit: Unit in _unit_views:
		_unit_views[unit].is_selected = selected.has(unit)


## Een huis krijgt zijn vlag zodra er iemand binnen is, en verliest hem met de laatste.
func _show_garrisons() -> void:
	var chosen: Dictionary[Obstacle, bool] = {}
	for unit: Unit in _unit_views:
		if unit.shelter != null:
			chosen[unit.shelter] = chosen.get(unit.shelter, false) or _unit_views[unit].is_selected
	for house: Obstacle in _garrison_views.keys():
		if not chosen.has(house):
			_garrison_views[house].remove()
			_garrison_views.erase(house)
	for house: Obstacle in chosen:
		if not _garrison_views.has(house):
			var view: GarrisonView = GarrisonView.new()
			add_child(view)
			view.setup(house, _map, ground)
			_garrison_views[house] = view
		_garrison_views[house].is_selected = chosen[house]
		_garrison_views[house].refresh(get_process_delta_time())


## Bomen die voor een unit langs vallen, worden doorzichtig.
func _fade_trees() -> void:
	var near: Dictionary[Obstacle, bool] = {}
	for unit: Unit in _unit_views:
		if unit.combat.is_hidden or unit.shelter != null:
			continue
		var cell: Vector2i = unit.get_cell()
		for step: int in range(3):
			for side: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN]:
				var tree: Obstacle = _map.get_occupant(cell + Vector2i.ONE * step + side) as Obstacle
				if tree != null and tree.type.is_forest:
					near[tree] = true
					_faded[tree] = true
	var delta: float = get_process_delta_time()
	for tree: Obstacle in _faded.keys():
		if not _obstacle_views[tree].fade(near.has(tree), delta):
			_faded.erase(tree)


## Midden in het bos is de grond al donker; daar kost een schaduw alleen tijd.
func _is_deep_in_forest(obstacle: Obstacle) -> bool:
	if not obstacle.type.is_forest or _map == null:
		return false
	return MapData.cells_in(obstacle.get_area().grow(1)).all(
		func(cell: Vector2i) -> bool: return not _map.is_in_bounds(cell) or _map.is_forest(cell)
	)


## De kapotte brug heeft dezelfde maat als de hele. Area zijn de cellen boven het water.
func break_bridge(area: Rect2i) -> void:
	_show_bridge(area, BROKEN_BRIDGE)


func restore_bridge(area: Rect2i) -> void:
	_show_bridge(area, BRIDGE)


func _show_bridge(area: Rect2i, texture: Texture2D) -> void:
	for cell: Vector2i in _bridges:
		if area.grow(1).has_point(cell):
			_bridges[cell].texture = texture


func _add_flat(obstacle: Obstacle) -> Sprite2D:
	var sprite: Sprite2D = Art.create_sheet_sprite(
		Season.dress(obstacle.type.texture), 1, obstacle.type.anchor
	)
	sprite.hframes = 1
	sprite.position = StripSprites.get_corner(obstacle.cell)
	ground.add_child(sprite)
	return sprite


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
	_add_remains(type.rubble_texture, type.rubble_anchor, obstacle.cell)


func _add_remains(texture: Texture2D, anchor: Vector2, cell: Vector2i) -> void:
	var sprite: Sprite2D = Art.create_sheet_sprite(Season.dress(texture), 1, anchor)
	sprite.hframes = 1
	sprite.position = StripSprites.get_corner(cell)
	ground.add_child(sprite)


## Vertrapte aarde rond een gebouw, zodat het niet los op het gras staat.
func _add_apron(area: Rect2i) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = APRON
	if Season.is_winter():
		sprite.modulate = WINTER_APRON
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
