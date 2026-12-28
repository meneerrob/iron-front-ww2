extends SceneTree
## Speelt een vast scenario in de echte game en controleert de uitkomst.
## Draait in GitHub Actions op een virtueel scherm.

const VisualScenario := preload("res://tests/visual/visual_scenario.gd")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


## Zonder argumenten alles; anders alleen de genoemde delen, zoals -- menu orders castle.
func _run() -> void:
	Campaign.path = "user://test_campaign.json"
	MissionRecords.path = "user://test_records.json"
	BattleArchive.path = "user://test_reports.json"
	for path: String in [Campaign.path, MissionRecords.path, BattleArchive.path]:
		DirAccess.remove_absolute(path)
	var chosen: PackedStringArray = OS.get_cmdline_user_args()
	if chosen.is_empty() or chosen.has("menu"):
		await _menu()
	var game: VisualScenario = VisualScenario.new(self)
	var parts: Dictionary[String, Array] = {
		"test_map": [TestScenario, _test_map], "base": [BaseScenario, _base],
		"first_strike": [FirstStrikeScenario, _mission], "skirmish": [SkirmishScenario, _skirmish],
		"orders": [SkirmishRiverScenario, _orders], "beach": [BeachScenario, _beach],
		"bridgehead": [BridgeheadScenario, _bridgehead], "village": [VillageScenario, _village],
		"last_stand": [LastStandScenario, _last_stand], "forest": [ForestScenario, _forest],
		"station": [StationScenario, _station], "airfield": [AirfieldScenario, _airfield],
		"castle": [CastleScenario, _castle], "garrisons": [VillageScenario, _garrisons],
		"artillery": [SkirmishScenario, _artillery], "flanks": [TestScenario, _flanks],
		"engineers": [ForestScenario, _engineers], "full_menu": [CastleScenario, _full_menu],
		"harbour": [SkirmishHarbourScenario, _harbour],
	}
	for part: String in parts:
		if chosen.is_empty() or chosen.has(part):
			await game.start((parts[part][0] as GDScript).new())
			await (parts[part][1] as Callable).call(game)
	if _failures == 0:
		print("BEELD GESLAAGD")
	quit(0 if _failures == 0 else 1)


func _test_map(game: VisualScenario) -> void:
	# Het menu ligt anders over de vijand heen waar het scenario op klikt.
	for panel: String in ["BuildPanel", "Minimap", "SelectionPanel"]:
		(game.main.get_node("UI/" + panel) as Control).modulate.a = 0.0
		(game.main.get_node("UI/" + panel) as Control).position.y += 5000.0
	await _selection(game)
	await _movement(game)
	await _combat(game)
	await _stress(game)


func _base(game: VisualScenario) -> void:
	await _base_building(game)
	await _build_over_units(game)
	await _base_management(game)
	await _victory(game)


func _skirmish(game: VisualScenario) -> void:
	await _countryside(game)
	await _saving(game)


func _menu() -> void:
	var menu: Control = (load(GameSession.MENU_SCENE) as PackedScene).instantiate()
	root.add_child(menu)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var screen: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var buttons: Array[Node] = menu.find_children("*", "Button", true, false)
	_expect(buttons.size() == 6, "startmenu heeft zes knoppen: %d" % buttons.size())
	for button: Node in buttons:
		var area: Rect2 = (button as Button).get_global_rect()
		_expect(screen.encloses(area), "knop in beeld: %s" % (button as Button).text)
	await _press(menu, "Campagne")
	var campaign: CampaignPanel = menu.find_children("*", "CampaignPanel", true, false)[0]
	await process_frame
	_expect(_is_on_screen(campaign), "campagne past in beeld: %s" % campaign.get_global_rect())
	var missions: Array[Node] = campaign.find_children("*", "Button", true, false)
	_expect(not (missions[0] as Button).disabled, "eerste missie is vrij")
	_expect((missions[1] as Button).disabled, "tweede missie nog niet")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/screenshots/00-campagne.jpg", 0.85)
	await _press(campaign, "Terug")
	Campaign.complete("beach")
	Campaign.complete("bridgehead")
	Campaign.complete("village")
	MissionRecords.add("beach", Difficulty.Level.HARD, 1312.0, 2)
	MissionRecords.add("bridgehead", Difficulty.Level.NORMAL, 2405.0, 1)
	MissionRecords.add("skirmish_river", Difficulty.Level.EASY, 1500.0, 0)
	await _press(menu, "Campagne")
	campaign = menu.find_children("*", "CampaignPanel", true, false)[-1]
	await process_frame
	_expect(_is_on_screen(campaign), "medailles passen in beeld: %s" % campaign.get_global_rect())
	await _save_menu("00-medailles")
	await _press(campaign, "Terug")
	await _press(menu, "Vrij gevecht")
	var maps: MapPanel = menu.find_children("*", "MapPanel", true, false)[0]
	await process_frame
	_expect(_is_on_screen(maps), "kaartkeuze past in beeld: %s" % maps.get_global_rect())
	await _save_menu("00-kaartkeuze")
	await _press(maps, "Drie bruggen")
	var panel: DifficultyPanel = menu.find_children("*", "DifficultyPanel", true, false)[0]
	await process_frame
	_expect(_is_on_screen(panel), "moeilijkheid past in beeld: %s" % panel.get_global_rect())
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/screenshots/00-moeilijkheid.jpg", 0.85)
	await _press(panel, "Terug")
	menu.queue_free()
	await process_frame
	for path: String in [Campaign.path, MissionRecords.path]:
		DirAccess.remove_absolute(path)


func _save_menu(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://build/screenshots/%s.jpg" % file_name, 0.85)


## Stoppen, positie houden, bevelen achter elkaar, groepen, pauze en waarschuwingen.
func _orders(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	var selection: Selection = game.main.selection
	var camera: Camera2D = game.main.get_node("Camera")
	await game.key(KEY_E)
	var units: Array[Unit] = selection.get_units()
	_expect(units.size() == 10, "E kiest alle troepen: %d" % units.size())
	await game.key(KEY_1, true)
	await game.key(KEY_C)
	_expect(units.all(func(unit: Unit) -> bool: return unit.is_holding), "C houdt positie")
	var info: SelectionPanel = ui.get_node("SelectionPanel")
	_expect(_is_on_screen(info), "knoppen passen: %s" % info.get_global_rect())
	await game.screenshot("80-positie-houden")

	var place: Vector2 = units[0].position
	await game.click(game.view_of(place + Vector2(2, -3)), MOUSE_BUTTON_RIGHT)
	await game.click(game.view_of(place + Vector2(-1, -8)), MOUSE_BUTTON_RIGHT, true)
	await game.key(KEY_Q)
	await game.click(game.view_of(place + Vector2(-8, 1)), MOUSE_BUTTON_RIGHT, true)
	_expect(units[0].orders.size() == 2, "Shift zet bevelen achter elkaar: %d" % units[0].orders.size())
	await game.wait(0.5)
	await game.screenshot("81-bevelen-achter-elkaar")
	await game.key(KEY_X)
	_expect(units[0].orders.is_empty() and units[0].movement.path.is_empty(), "X stopt alles")

	camera.position = IsoMath.cell_to_screen(Vector2(80, 30))
	await game.wait(0.5)
	simulation.combat.entity_damaged.emit(units[0])
	var feed: AlertFeed = ui.get_node("AlertFeed")
	feed.announce("Houwitsers gereed")
	await game.wait(0.2)
	_expect(feed.get_messages().has(AttackAlarm.TROOPS), "troepen buiten beeld melden zich")
	await game.screenshot("82-waarschuwing")
	selection.replace([])
	await game.key(KEY_1)
	await game.key(KEY_1)
	await game.wait(0.3)
	var cell: Vector2 = IsoMath.screen_to_cell(camera.position)
	_expect(cell.distance_to(units[0].position) < 8.0, "twee keer 1 gaat naar de groep: %s" % cell)

	var before: int = simulation.units.size()
	await game.key(KEY_P)
	var pause: PauseMenu = ui.get_node("PauseMenu")
	_expect(pause.visible and paused, "P pauzeert")
	_expect(simulation.units.size() == before, "en start geen prestatietest")
	await _press(pause, PauseMenu.RESTART)
	_expect(paused and pause.visible, "opnieuw beginnen vraagt eerst om bevestiging")
	await game.screenshot("83-bevestigen")
	await game.key(KEY_P)
	_expect(not pause.visible and not paused, "P gaat weer verder")


func _mission(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var briefing: BriefingPanel = ui.get_node("BriefingPanel")
	_expect(briefing.visible and paused, "briefing zet het spel stil")
	_expect(_is_on_screen(briefing), "briefing past in beeld: %s" % briefing.get_global_rect())
	await game.screenshot("16-briefing")
	await _press(briefing, "Begin de missie")
	_expect(not briefing.visible and not paused, "missie is begonnen")
	await game.screenshot("17-missie")

	var map: Minimap = ui.get_node("Minimap")
	var camera: Camera2D = game.main.get_node("Camera")
	await game.click(map.global_position + map.to_minimap(Vector2(80, 18)))
	var cell: Vector2 = IsoMath.screen_to_cell(camera.position)
	_expect(cell.distance_to(Vector2(80, 18)) < 3.0, "minimap verplaatst de camera: %s" % cell)
	await game.wait(0.3)
	await game.screenshot("18-missie-vijand")
	for place: Array in [["dorp", 33, 52], ["brug", 57, 80], ["boerderij", 12, 64], ["molen", 30, 32]]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.4)
		await game.screenshot("18-missie-%s" % place[0])

	await game.key(KEY_ESCAPE)
	var pause: PauseMenu = ui.get_node("PauseMenu")
	_expect(pause.visible and paused, "Escape pauzeert")
	_expect(_is_on_screen(pause), "pauzemenu past in beeld: %s" % pause.get_global_rect())
	await game.screenshot("19-pauze")
	await _press(pause, "Briefing teruglezen")
	_expect(briefing.visible and paused and not pause.visible, "briefing is terug te lezen")
	await game.screenshot("19-briefing-teruglezen")
	await game.key(KEY_ESCAPE)
	_expect(pause.visible and paused and not briefing.visible, "Escape sluit alleen de briefing")
	await _press(pause, "Instellingen")
	var settings: SettingsPanel = ui.find_children("*", "SettingsPanel", false, false)[0]
	_expect(not pause.visible and _is_on_screen(settings), "instellingen openen")
	await game.key(KEY_ESCAPE)
	_expect(pause.visible and paused, "Escape gaat terug naar het pauzemenu")
	await game.key(KEY_ESCAPE)
	_expect(not pause.visible and not paused, "Escape gaat weer verder")

	var selection: Selection = game.main.selection
	selection.replace(game.main.simulation.get_team_units(Entity.Team.PLAYER))
	await process_frame
	var info: SelectionPanel = ui.get_node("SelectionPanel")
	_expect(info.visible and _is_on_screen(info), "selectie in beeld: %s" % info.get_global_rect())
	await game.screenshot("20-selectie")


func _beach(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	var briefing: BriefingPanel = ui.get_node("BriefingPanel")
	_expect(_is_on_screen(briefing), "briefing past in beeld: %s" % briefing.get_global_rect())
	await game.screenshot("24-strand-briefing")
	await _press(briefing, "Begin de missie")
	_expect(not (ui.get_node("BuildPanel") as Control).visible, "geen bouwmenu op het strand")
	await game.wait(4.5)
	var radio: RadioPanel = ui.get_node("RadioPanel")
	var tutorial: TutorialPanel = ui.get_node("TutorialPanel")
	_expect(radio.visible and _is_on_screen(radio), "radio: %s" % radio.get_global_rect())
	_expect(tutorial.visible and _is_on_screen(tutorial), "uitleg: %s" % tutorial.get_global_rect())
	var goals: Control = ui.get_node("ObjectivePanel")
	_expect(not goals.get_global_rect().intersects(radio.get_global_rect()), "radio naast de doelen")
	_expect(
		not goals.get_global_rect().intersects(tutorial.get_global_rect()), "uitleg onder de doelen"
	)
	await game.screenshot("25-landing")
	await game.wait(4.0)
	await game.screenshot("26-uitstappen")
	await game.wait(9.0)
	var units: Array[Unit] = simulation.get_team_units(Entity.Team.PLAYER)
	_expect(units.size() > 10, "troepen zijn geland: %d" % units.size())
	game.main.selection.replace(units)
	await process_frame
	var info: Control = ui.get_node("SelectionPanel")
	_expect(
		not info.get_global_rect().intersects(tutorial.get_global_rect()), "uitleg naast de selectie"
	)
	await game.screenshot("27-geland")
	var camera: Camera2D = game.main.get_node("Camera")
	for place: Array in [
		["bunker", 28, 30], ["saint-clair", 50, 31], ["hoeve", 40, 13], ["strand-zuid", 18, 60],
		["mortieren", 73, 11], ["commandopost", 90, 31], ["parachutisten", 83, 73],
	]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.4)
		await game.screenshot("28-%s" % place[0])
	var ship: SupportPanel = ui.get_node("ArtilleryPanel")
	_expect(ship.visible and _is_on_screen(ship), "knop van het schip: %s" % ship.get_global_rect())
	camera.position = IsoMath.cell_to_screen(Vector2(27, 27))
	await game.wait(0.4)
	await game.key(KEY_H)
	await game.wait(0.2)
	await game.screenshot("28-schip-kiezen")
	await game.click(game.view_of(Vector2(27, 27)))
	_expect(not simulation.artillery.is_ready(Entity.Team.PLAYER), "het schip schiet")
	await game.wait(3.6)
	await game.screenshot("28-schip")
	await game.key(KEY_ESCAPE)
	var pause: PauseMenu = ui.get_node("PauseMenu")
	await _press(pause, "Radioberichten")
	var radio_log: RadioLogPanel = ui.find_children("*", "RadioLogPanel", false, false)[0]
	await process_frame
	_expect(_is_on_screen(radio_log), "radioberichten passen: %s" % radio_log.get_global_rect())
	await game.screenshot("28-radioberichten")
	await game.key(KEY_ESCAPE)
	await game.key(KEY_ESCAPE)
	_expect(not pause.visible and not paused, "en weer verder")
	await _press(tutorial, "Overslaan")
	_expect(not tutorial.visible, "uitleg is overgeslagen")
	for unit: Unit in simulation.get_team_units(Entity.Team.ENEMY):
		unit.combat.health = 0.0
	for building: Building in simulation.teams[Entity.Team.ENEMY].buildings:
		building.combat.health = 0.0
	await game.wait(1.0)
	var end: EndScreen = ui.get_node("EndScreen")
	_expect(end.visible and _is_on_screen(end), "missie gewonnen: %s" % end.get_global_rect())
	var texts: Array = end.find_children("*", "Button", true, false).map(
		func(button: Node) -> String: return (button as Button).text
	)
	_expect(texts.has("Volgende missie"), "volgende missie is te kiezen")
	_expect(Campaign.is_unlocked(1), "tweede missie is vrijgespeeld")
	await game.screenshot("29-strand-gewonnen")
	await _press(end, BattleArchive.VERDICTS[BattleArchive.Verdict.RELAXED])
	_expect(BattleArchive.read()[-1]["verdict"] == "relaxed", "oordeel is bewaard")
	await _press(end, "Gevechtsverslag")
	var report: ReportPanel = ui.find_children("*", "ReportPanel", false, false)[0]
	await process_frame
	_expect(_is_on_screen(report), "verslag past in beeld: %s" % report.get_global_rect())
	await game.screenshot("29-verslag")
	await _press(report, "Terug")
	_expect(end.visible, "terug naar de uitslag")


func _bridgehead(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var briefing: BriefingPanel = ui.get_node("BriefingPanel")
	_expect(_is_on_screen(briefing), "briefing past in beeld: %s" % briefing.get_global_rect())
	await game.screenshot("30-bruggenhoofd-briefing")
	await _press(briefing, "Begin de missie")
	await game.wait(3.0)
	_expect(game.button_of("mg_post") != Vector2.ZERO, "mitrailleurpost in het menu")
	_expect(game.button_of("m4_sherman") == Vector2.ZERO, "geen Sherman in het menu")
	await game.screenshot("31-bruggenhoofd")
	var camera: Camera2D = game.main.get_node("Camera")
	for place: Array in [
		["brug", 77, 31], ["zuidbrug", 78, 57], ["vijand", 132, 15], ["hoeve", 58, 64], ["brandstof", 116, 77],
	]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.4)
		await game.screenshot("32-%s" % place[0])
	var simulation: Simulation = game.main.simulation
	for building: Building in simulation.teams[Entity.Team.ENEMY].buildings:
		if building.type == BridgeheadScenario.FUEL_DUMP:
			building.combat.health = 0.0
	await game.wait(0.8)
	await game.screenshot("32-brandstof-ontploft")
	await game.wait(5.0)
	await game.screenshot("32-brandstof-weg")
	_expect(game.main.get("_mission").objectives[4].is_done, "extra doel brandstof is gehaald")
	await _southern_bridge(game)


## Na de post bij de zuidelijke brug bezet de versterking de huizen daar.
func _southern_bridge(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var enemies: Array[Entity] = []
	enemies.assign(simulation.get_team_units(Entity.Team.ENEMY))
	enemies.append_array(simulation.teams[Entity.Team.ENEMY].buildings)
	for entity: Entity in enemies:
		if BridgeheadScenario.SOUTH_POST.has_point(Vector2i(entity.position)):
			entity.combat.health = 0.0
	simulation.add_unit(
		Unit.new(BridgeheadScenario.RIFLEMAN, Vector2i(79, 58), Vector2.RIGHT, Entity.Team.PLAYER)
	)
	var find: Callable = func() -> Unit:
		for unit: Unit in simulation.get_team_units(Entity.Team.PLAYER):
			if unit.type == BridgeheadScenario.HALFTRACK:
				return unit
		return null
	await game.wait(3.0)
	_expect(find.call() != null, "de versterking is onderweg")
	var halftrack: Unit = find.call()
	var camera: Camera2D = game.main.get_node("Camera")
	camera.position = IsoMath.cell_to_screen(Vector2(80, 56))
	_skip_until(game, func() -> bool: return halftrack.position.x > 72.0)
	await game.wait(0.6)
	await game.screenshot("33-halftrack-op-de-brug")
	_skip_until(game, func() -> bool: return halftrack.is_unloading)
	await game.wait(1.6)
	await game.screenshot("33-uitstappen")
	_skip_until(
		game, func() -> bool:
			return simulation.get_team_units(Entity.Team.PLAYER).filter(
				func(unit: Unit) -> bool: return unit.shelter != null
			).size() == 8
	)
	await game.wait(2.0)
	await game.screenshot("33-huizen-bezet")
	for i: int in range(20 * 12):
		simulation.tick()
	await game.wait(9.0)
	await game.screenshot("33-uitleg-huizen")
	_expect(game.button_of("m3_halftrack") != Vector2.ZERO, "halftrack in het menu")


## Speelt zonder beeld door, hooguit twee minuten speltijd.
func _skip_until(game: VisualScenario, is_done: Callable) -> void:
	for i: int in range(20 * 120):
		if is_done.call():
			return
		game.main.simulation.tick()
		game.main.get("_mission").tick()
	_expect(false, "wachten duurde te lang")


func _village(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var briefing: BriefingPanel = ui.get_node("BriefingPanel")
	_expect(_is_on_screen(briefing), "briefing past in beeld: %s" % briefing.get_global_rect())
	await game.screenshot("33-dorp-briefing")
	await _press(briefing, "Begin de missie")
	await game.wait(2.0)
	await game.screenshot("34-dorp-basis")
	var camera: Camera2D = game.main.get_node("Camera")
	for place: Array in [
		["plein", 63, 73], ["west", 46, 73], ["noord", 63, 58], ["kruispunt", 62, 15], ["verzet", 130, 41],
	]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.4)
		await game.screenshot("35-dorp-%s" % place[0])


## Een huis bezetten met de muis, erin blijven, vechten en er weer uit.
## Engineering Centre, M12 en Hummel: bouwen, rijden, richten en schieten.
## De vrije rechthoek die het dichtst bij het midden van de kaart ligt.
func _find_open_field(map: MapData, size: Vector2i) -> Vector2i:
	var middle: Vector2i = (map.size - size) / 2
	var best: Vector2i = Vector2i.ZERO
	for start: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size - size)):
		if start.distance_to(middle) >= best.distance_to(middle):
			continue
		if MapData.cells_in(Rect2i(start, size)).all(map.is_walkable):
			best = start
	return best


## Drie Panzers krijgen elk een raket: van voren, van opzij en van achteren.
func _flanks(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var camera: Camera2D = game.main.get_node("Camera")
	for unit: Unit in simulation.units:
		unit.combat.health = 0.0
	await game.wait(0.3)
	var field: Vector2i = _find_open_field(simulation.map, Vector2i(9, 12))
	var tanks: Array[Unit] = []
	for i: int in range(3):
		var cell: Vector2i = field + Vector2i(i * 4, 7 - i * 3)
		var facing: Vector2 = [Vector2.DOWN, Vector2.RIGHT, Vector2.UP][i]
		var tank: Unit = Unit.new(TestScenario.PANZER, Vector2(cell), facing, Entity.Team.ENEMY)
		tank.combat.reload_left = 999.0
		var soldier: Unit = Unit.new(
			TestScenario.BAZOOKA, Vector2(cell + Vector2i(0, 4)), Vector2.UP, Entity.Team.PLAYER
		)
		if simulation.add_unit(tank) and simulation.add_unit(soldier):
			simulation.execute(AttackCommand.new([soldier] as Array[Unit], tank))
			tanks.append(tank)
	_expect(tanks.size() == 3, "drie tanks staan klaar")
	var faces: Array[FlankArmor.Face] = []
	simulation.combat.flank_hit.connect(
		func(_victim: Entity, face: FlankArmor.Face) -> void: faces.append(face)
	)
	camera.position = IsoMath.cell_to_screen(tanks[1].position)
	(camera as RtsCamera).restore(camera.position, 1.3)
	for i: int in range(100):
		if tanks.all(func(tank: Unit) -> bool: return tank.combat.health < tank.type.max_health):
			break
		await game.wait(0.05)
	await game.wait(0.3)
	await game.screenshot("100-zwakke-kant")
	_expect(faces.has(FlankArmor.Face.FLANK), "treffer van opzij")
	_expect(faces.has(FlankArmor.Face.REAR), "treffer van achteren")
	var front: float = tanks[0].combat.health
	_expect(front > tanks[1].combat.health, "van opzij doet meer schade")
	_expect(tanks[1].combat.health > tanks[2].combat.health, "van achteren nog meer")


func _artillery(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var player: Entity.Team = Entity.Team.PLAYER
	var camera: Camera2D = game.main.get_node("Camera")
	for unit: Unit in simulation.get_team_units(Entity.Team.ENEMY):
		unit.combat.health = 0.0
	simulation.teams[player].credits = 9000
	var near: Vector2i = simulation.teams[player].buildings[0].cell
	var centre: Building = null
	for file_name: String in [
		"engineering_centre", "barracks", "war_factory", "ammunition_depot", "power_plant", "power_plant",
	]:
		var added: Building = _add_near(simulation, file_name, near)
		_expect(added != null, "%s past" % file_name)
		centre = added if centre == null else centre
	camera.position = IsoMath.cell_to_screen(centre.position)
	await game.wait(0.6)
	await game.screenshot("95-engineering-centre")
	await game.click(game.button_of("m12_gmc"))
	await game.wait(0.3)
	var queue: ProductionQueue = simulation.production.get_queue(player, ProductType.Category.VEHICLE)
	_expect(queue.get_current() == load("res://data/units/m12_gmc.tres"), "M12 besteld via het menu")
	await game.screenshot("96-m12-in-aanbouw")

	var field: Vector2 = Vector2(simulation.map.size) * 0.5
	var guns: Array[Unit] = []
	for i: int in range(2):
		for side: int in range(2):
			var type: UnitType = load("res://data/units/%s.tres" % ["m12_gmc", "hummel"][side])
			var cell: Vector2i = Formation.find_nearest_walkable(
				Vector2i(field) + Vector2i(side * 11, i * 4), simulation.map, false
			)
			var team: Entity.Team = [player, Entity.Team.ENEMY][side]
			var gun: Unit = Unit.new(type, Vector2(cell), Vector2.DOWN, team)
			gun.combat.reload_left = 5.0
			if simulation.add_unit(gun):
				guns.append(gun)
	_expect(guns.size() == 4, "vier houwitsers staan klaar")
	for gun: Unit in guns:
		gun.combat.health = 100000.0
	camera.position = IsoMath.cell_to_screen(guns[0].position)
	await game.wait(0.3)
	(camera as RtsCamera).restore(camera.position, 1.3)
	await game.screenshot("97-loop-omlaag")
	simulation.execute(MoveCommand.new([guns[0]] as Array[Unit], guns[0].get_cell() + Vector2i(-2, 2)))
	await game.wait(1.0)
	await game.screenshot("97-m12-rijdt")
	var shots: Array[Unit] = []
	simulation.combat.shot_fired.connect(
		func(shooter: Entity, _target: Entity) -> void: shots.append(shooter as Unit)
	)
	for i: int in range(200):
		if not shots.is_empty() and shots[0].type.gun_poses > 0:
			break
		await game.wait(0.05)
	_expect(not shots.is_empty(), "een houwitser schiet")
	if shots.is_empty():
		return
	camera.position = IsoMath.cell_to_screen(shots[0].position)
	await game.wait(0.05)
	await game.screenshot("98-schot")
	await game.wait(0.6)
	await game.screenshot("98-loop-omhoog")
	var landed: Array[Vector2] = []
	simulation.combat.projectile_hit.connect(
		func(projectile: Projectile) -> void: landed.append(projectile.position)
	)
	for i: int in range(100):
		if not landed.is_empty():
			break
		await game.wait(0.05)
	_expect(not landed.is_empty(), "de granaat komt neer")
	camera.position = IsoMath.cell_to_screen(landed[0])
	await game.wait(0.15)
	await game.screenshot("99-inslag")
	for gun: Unit in guns:
		gun.combat.health = 0.0
	camera.position = IsoMath.cell_to_screen(guns[1].position)
	await game.wait(3.0)
	await game.screenshot("99-wrakken")


## Zet een eigen gebouw op de eerste vrije plek rond een cel, of geeft null.
## Een engineer bestellen in missie 5 en met de muis naar een kapotte tank sturen. Ernaast
## repareert een pionier een Panzer.
func _engineers(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var player: Entity.Team = Entity.Team.PLAYER
	var camera: Camera2D = game.main.get_node("Camera")
	await _press(game.main.get_node("UI/BriefingPanel"), "Begin de missie")
	await game.wait(0.5)
	simulation.teams[player].credits = 9000
	var near: Vector2i = simulation.teams[player].buildings[0].cell
	for file_name: String in ["barracks", "war_factory", "ammunition_depot", "power_plant", "power_plant"]:
		_expect(_add_near(simulation, file_name, near) != null, "%s past" % file_name)
	await game.wait(0.3)
	_expect(game.button_of("engineering_centre") != Vector2.ZERO, "gebouw in het menu")
	_expect(game.button_of("m12_gmc") == Vector2.ZERO, "geen M12 in missie 5")
	_expect(_add_near(simulation, "engineering_centre", near) != null, "engineering_centre past")
	await game.wait(0.3)
	await game.click(game.button_of("engineer"))
	await game.wait(0.3)
	var queue: ProductionQueue = simulation.production.get_queue(player, ProductType.Category.INFANTRY)
	_expect(queue.get_current() == load("res://data/units/engineer.tres"), "engineer besteld via het menu")
	await game.screenshot("101-engineer-in-opleiding")

	var field: Vector2i = near + Vector2i(24, 4)
	var pairs: Array[Unit] = []
	for side: int in range(2):
		for file_name: String in [["m4_sherman", "engineer"], ["panzer_iv", "german_engineer"]][side]:
			var type: UnitType = load("res://data/units/%s.tres" % file_name)
			var cell: Vector2i = simulation.find_free_cells(field + Vector2i(side * 7, 0), 1)[0]
			if type.repair_rate > 0.0:
				cell = simulation.find_free_cells(cell + Vector2i(0, 5), 1)[0]
			var unit: Unit = Unit.new(type, Vector2(cell), Vector2.DOWN, [player, Entity.Team.ENEMY][side])
			unit.combat.reload_left = 999.0
			_expect(simulation.add_unit(unit), "%s past" % file_name)
			pairs.append(unit)
	pairs[0].combat.health = 60.0
	pairs[2].combat.health = 60.0
	for tank: Unit in [pairs[0], pairs[2]]:
		simulation.execute(StopCommand.new([tank] as Array[Unit], true))
	(camera as RtsCamera).restore(IsoMath.cell_to_screen(Vector2(field) + Vector2(3.5, 2.0)), 1.3)
	game.main.selection.replace([pairs[1]] as Array[Unit])
	await game.wait(0.2)
	await game.click(game.view_of(pairs[0].position) + Vector2(0, -14), MOUSE_BUTTON_RIGHT)
	await game.wait(5.0)
	_expect(pairs[1].patient == pairs[0], "engineer werkt aan de Sherman")
	_expect(pairs[3].patient == pairs[2], "pionier werkt aan de Panzer")
	_expect(pairs[0].combat.health > 70.0, "conditie stijgt: %.0f" % pairs[0].combat.health)
	await game.screenshot("102-engineers-aan-het-werk")
	await game.wait(0.35)
	await game.screenshot("102-engineers-tweede-houding")


## Havenstad: rondkijken, het hospitaal veroveren, een brug opblazen en herstellen, soldaten in
## een loopgraaf en een gashouder die ontploft.
func _harbour(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	for place: Array in [
		["haven", 60, 100], ["stad", 50, 58], ["fabrieken", 112, 60], ["sluis", 80, 92],
	]:
		_look_at(game, Vector2(place[1], place[2]), 0.75)
		await game.wait(0.4)
		await game.screenshot("110-havenstad-%s" % place[0])

	var point: CapturePoint = simulation.captures.points.filter(
		func(other: CapturePoint) -> bool:
			return other.get_service() == ObstacleType.Service.HOSPITAL
	)[0]
	var door: Vector2i = point.house.cell + point.house.type.footprint - Vector2i(1, -1)
	var riflemen: Array[Unit] = _place(simulation, "rifle_infantry", door, 3)
	riflemen[0].combat.health = 10.0
	_look_at(game, door, 1.1)
	await game.wait(4.0)
	await game.screenshot("111-hospitaal-veroveren")
	await game.wait(6.0)
	_expect(point.holder == Entity.Team.PLAYER, "het hospitaal is van de speler")
	_expect(riflemen[0].combat.health > 10.0, "en geneest wie ernaast staat")
	await game.screenshot("112-hospitaal-veroverd")

	# De wacht bij de brug mag de engineers niet neerschieten.
	for enemy: Entity in simulation.units + simulation.teams[Entity.Team.ENEMY].buildings:
		enemy.combat.reload_left = 9999.0
	var bridge: Rect2i = simulation.map.get_bridge_area(Vector2i(75, 44))
	var bank: Vector2i = Vector2i(bridge.position.x - 2, bridge.position.y + 1)
	var engineers: Array[Unit] = _place(simulation, "engineer", bank, 2)
	game.main.selection.replace(engineers)
	_look_at(game, bridge.get_center(), 1.1)
	await game.wait(0.3)
	await game.key(KEY_B)
	await game.click(game.view_of(bridge.get_center()))
	await game.wait(3.0)
	_expect(engineers[0].bridge == bridge, "B stuurt engineers naar de brug")
	await game.screenshot("113-springlading")
	await game.wait(6.0)
	_expect(simulation.bridges.is_blown(bridge), "de brug is opgeblazen")
	await game.screenshot("114-brug-weg")
	await game.click(game.view_of(bridge.get_center()), MOUSE_BUTTON_RIGHT)
	await game.wait(16.0)
	_expect(not simulation.bridges.is_blown(bridge), "rechtsklik herstelt hem")
	await game.screenshot("115-brug-hersteld")

	var trenches: Array[Vector2i] = MapData.cells_in(Rect2i(Vector2i.ZERO, simulation.map.size)).filter(
		simulation.map.is_trench
	)
	_expect(not trenches.is_empty(), "er zijn loopgraven")
	_place(simulation, "rifle_infantry", trenches[trenches.size() / 2], 5)
	_look_at(game, trenches[trenches.size() / 2], 1.3)
	await game.wait(0.5)
	await game.screenshot("116-loopgraaf")

	var holder: Obstacle = simulation.map.obstacles.filter(
		func(other: Obstacle) -> bool: return other.type.blast != null
	)[0]
	_look_at(game, holder.position, 0.9)
	await game.wait(0.3)
	holder.combat.health = 0.0
	simulation.combat.ruined.append(holder)
	await game.wait(0.35)
	await game.screenshot("117-ontploffing")
	await game.wait(3.0)
	await game.screenshot("118-na-de-ontploffing")


func _look_at(game: VisualScenario, cell: Vector2, zoom: float) -> void:
	(game.main.get_node("Camera") as RtsCamera).restore(IsoMath.cell_to_screen(cell), zoom)


func _place(simulation: Simulation, file_name: String, near: Vector2i, count: int) -> Array[Unit]:
	var units: Array[Unit] = []
	for cell: Vector2i in simulation.find_free_cells(near, count):
		var unit: Unit = Unit.new(
			load("res://data/units/%s.tres" % file_name), Vector2(cell), Vector2.DOWN,
			Entity.Team.PLAYER
		)
		_expect(simulation.add_unit(unit), "%s past" % file_name)
		units.append(unit)
	return units


func _add_near(simulation: Simulation, file_name: String, near: Vector2i) -> Building:
	var type: BuildingType = load("res://data/buildings/%s.tres" % file_name)
	for reach: int in range(4, 16):
		for y: int in range(-reach, reach + 1):
			for x: int in [-reach, reach]:
				var building: Building = Building.new(type, near + Vector2i(x, y), Entity.Team.PLAYER)
				if simulation.add_building(building):
					return building
	return null


func _garrisons(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	var selection: Selection = game.main.selection
	var camera: Camera2D = game.main.get_node("Camera")
	await _press(ui.get_node("BriefingPanel"), "Begin de missie")
	await game.wait(0.5)
	var held: Array[Obstacle] = simulation.map.obstacles.filter(
		func(other: Obstacle) -> bool: return other.team == Entity.Team.ENEMY
	)
	_expect(not held.is_empty(), "de vijand zit al in huizen")
	camera.position = IsoMath.cell_to_screen(held[0].position)
	await game.wait(0.5)
	await game.screenshot("90-vijand-in-huis")
	var enemies: Array[Entity] = []
	enemies.append_array(simulation.get_team_units(Entity.Team.ENEMY))
	enemies.append_array(simulation.teams[Entity.Team.ENEMY].buildings)
	for enemy: Entity in enemies:
		enemy.combat.health = 0.0
	await game.wait(0.5)
	_expect(held[0].team == Entity.Team.NEUTRAL, "zonder soldaten is het huis van niemand")

	var house: Obstacle = held[0]
	var squad: Array[Unit] = []
	for i: int in range(5):
		squad.append(simulation.spawn_group(
			Entity.Team.PLAYER, [TestScenario.RIFLEMAN] as Array[UnitType],
			house.get_area().end + Vector2i(1, i - 2), house.get_area().end + Vector2i(1, i - 2)
		)[0])
	await game.wait(0.3)
	selection.replace(squad)
	var wall: Vector2 = game.view_of(house.position) - Vector2(0.0, 40.0) * camera.zoom
	await game.click(wall, MOUSE_BUTTON_RIGHT)
	await game.wait(5.0)
	_expect(house.occupants.size() == 4, "rechtsklik stuurt er vier naar binnen: %d" % house.occupants.size())
	await game.screenshot("91-huis-bezet")
	selection.replace([])
	await game.click(wall)
	_expect(selection.get_units().size() == 4, "klik op het huis kiest wie er binnen zit")
	await game.wait(0.2)
	var info: SelectionPanel = ui.get_node("SelectionPanel")
	_expect(_is_on_screen(info), "knop naar buiten past: %s" % info.get_global_rect())
	await game.screenshot("92-huis-gekozen")
	simulation.spawn_group(
		Entity.Team.ENEMY, [BaseScenario.PANZER] as Array[UnitType],
		house.get_area().end + Vector2i(4, 0), house.get_area().end + Vector2i(4, 0)
	)
	await game.wait(1.7)
	await game.screenshot("93-huis-onder-vuur")
	for unit: Unit in simulation.get_team_units(Entity.Team.ENEMY):
		unit.combat.health = 0.0
	await game.key(KEY_U)
	await game.wait(0.3)
	_expect(house.occupants.is_empty(), "U stuurt iedereen naar buiten")
	await game.screenshot("94-huis-verlaten")


func _last_stand(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	var briefing: BriefingPanel = ui.get_node("BriefingPanel")
	_expect(_is_on_screen(briefing), "briefing past in beeld: %s" % briefing.get_global_rect())
	await _press(briefing, "Begin de missie")
	await game.wait(3.0)
	var status: StatusPanel = ui.get_node("StatusPanel")
	_expect(status.visible and _is_on_screen(status), "teller: %s" % status.get_global_rect())
	for other: String in ["RadioPanel", "BuildPanel", "ObjectivePanel"]:
		var area: Rect2 = (ui.get_node(other) as Control).get_global_rect()
		_expect(not area.intersects(status.get_global_rect()), "teller naast %s" % other)
	await game.screenshot("36-verdediging")
	for unit: Unit in simulation.get_team_units(Entity.Team.PLAYER):
		unit.combat.health = 0.0
	await game.wait(0.3)
	simulation.spawn_group(
		Entity.Team.ENEMY, [LastStandScenario.PANZER] as Array[UnitType], Vector2i(57, 51),
		Vector2i(57, 52)
	)
	await game.wait(1.5)
	_expect(simulation.zones[0].is_running(), "vijand bezet het plein")
	await game.screenshot("37-plein-bezet")
	simulation.bombard(Entity.Team.ENEMY, Vector2(57, 46), 6.0, 24, 3.0)
	await game.wait(3.2)
	await game.screenshot("38-artillerie")
	var damaged: int = simulation.map.obstacles.filter(
		func(house: Obstacle) -> bool: return house.combat.health < house.get_max_health()
	).size()
	_expect(damaged > 0, "huizen zijn beschadigd: %d" % damaged)
	await game.wait(3.0)
	await game.screenshot("39-na-artillerie")
	var camera: Camera2D = game.main.get_node("Camera")
	camera.position = IsoMath.cell_to_screen(Vector2(LastStandScenario.BRIDGE.get_center()))
	await game.wait(0.4)
	await game.screenshot("39-brug-heel")
	simulation.blow_bridge(LastStandScenario.BRIDGE)
	await game.wait(0.4)
	await game.screenshot("39-brug-ontploft")
	await game.wait(6.0)
	await game.screenshot("39-brug-weg")


func _forest(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	var briefing: BriefingPanel = ui.get_node("BriefingPanel")
	_expect(_is_on_screen(briefing), "briefing past in beeld: %s" % briefing.get_global_rect())
	await game.screenshot("40-bos-briefing")
	await _press(briefing, "Begin de missie")
	await game.wait(2.0)
	_expect(game.button_of("medic") != Vector2.ZERO, "hospik in het menu")
	var menu: Rect2 = (ui.get_node("BuildPanel") as Control).get_global_rect()
	for file_name: String in ["medic", "sniper", "m3_halftrack"]:
		var at: Vector2 = game.button_of(file_name)
		_expect(menu.has_point(at) and at.y < 880.0, "%s boven de minimap: %s" % [file_name, at])
	await game.screenshot("41-bos-basis")
	var player: Entity.Team = Entity.Team.PLAYER
	var transport: Unit = null
	for unit: Unit in simulation.get_team_units(player):
		transport = unit if unit.type.seats > 0 else transport
	var soldiers: Array[Unit] = simulation.get_team_units(player).filter(
		func(unit: Unit) -> bool: return unit.is_on_foot()
	)
	game.main.selection.replace(soldiers)
	await game.click(game.view_of(transport.position) + Vector2(0, -14), MOUSE_BUTTON_RIGHT)
	await game.wait(7.0)
	_expect(transport.passengers.size() == 8, "acht man aan boord: %d" % transport.passengers.size())
	game.main.selection.replace([transport] as Array[Unit])
	await game.wait(0.3)
	await game.screenshot("42-halftrack")
	await game.key(KEY_U)
	await game.wait(3.0)
	_expect(transport.passengers.is_empty(), "U laat iedereen uitstappen")
	var air: SupportPanel = ui.get_node("AirSupportPanel")
	_expect(not air.visible, "nog geen luchtsteun")
	simulation.teams[player].has_air_support = true
	await game.wait(0.3)
	var is_small: bool = air.size.x < 260.0 and air.size.y < 120.0
	_expect(
		air.visible and is_small and _is_on_screen(air), "luchtsteun: %s" % air.get_global_rect()
	)
	var camera: Camera2D = game.main.get_node("Camera")
	camera.position = IsoMath.cell_to_screen(Vector2(40, 90))
	await game.wait(0.5)
	await game.key(KEY_F)
	await game.screenshot("43-doel-kiezen")
	await game.click(game.view_of(Vector2(38, 90)))
	_expect(simulation.air.strikes.size() == 1, "vliegtuig onderweg")
	var mist: GroundMist = game.main.get_node("GroundMist")
	await game.wait(3.0)
	await game.screenshot("44-luchtaanval")
	_expect(mist.get_light_count() <= GroundMist.MAX_LIGHTS, "lichten in de mist")
	await game.wait(4.0)
	await game.screenshot("45-gevelde-bomen")
	var felled: int = simulation.map.obstacles.filter(
		func(tree: Obstacle) -> bool: return tree.combat.is_dead()
	).size()
	_expect(felled > 2, "bomen zijn om: %d" % felled)
	simulation.teams[player].has_air_support = false
	var guns: SupportPanel = ui.get_node("ArtilleryPanel")
	_expect(not guns.visible, "nog geen houwitsers")
	for place: Array in [["zagerij", 64, 73], ["kanonnen", 119, 18], ["toren", 72, 27], ["open-plek", 78, 104]]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.4)
		await game.screenshot("46-bos-%s" % place[0])

	await _attack_the_base(game)


## Eén tank in de basis: iedereen komt eropaf.
func _attack_the_base(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var tank: Unit = Unit.new(
		TestScenario.SHERMAN, Vector2(118, 9), Vector2.RIGHT, Entity.Team.PLAYER
	)
	_expect(simulation.add_unit(tank), "tank staat bij de houwitsers")
	tank.combat.health = 100000.0
	var camera: Camera2D = game.main.get_node("Camera")
	camera.position = IsoMath.cell_to_screen(Vector2(118, 12))
	await game.wait(9.0)
	await game.screenshot("47-basis-verdedigt")
	var defenders: int = simulation.get_team_units(Entity.Team.ENEMY).filter(
		func(unit: Unit) -> bool: return unit.position.distance_to(tank.position) < 14.0
	).size()
	_expect(defenders > 8, "verdedigers in beweging: %d" % defenders)


func _station(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	await game.screenshot("50-station-briefing")
	await _press(ui.get_node("BriefingPanel"), "Begin de missie")
	await game.wait(1.0)
	await game.screenshot("51-station-basis")
	var camera: Camera2D = game.main.get_node("Camera")
	var cargo: Array[UnitType] = [TestScenario.GERMAN, TestScenario.GERMAN]
	_expect(
		simulation.trains.send(
			Entity.Team.ENEMY, PackedStringArray(StationScenario.GERMAN_TRAIN),
			StationScenario.TRAIN_STOP, cargo, StationScenario.SQUARE
		), "trein vertrekt"
	)
	for place: Array in [["seinhuis", 101, 44, 8.5], ["station", 142, 39, 8.0]]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(place[3])
		await game.screenshot("52-%s" % place[0])
	var train: Train = simulation.trains.trains[0]
	_expect(train.position < 154.0, "trein is bij het station: %.1f" % train.position)
	await game.wait(14.0)
	_expect(simulation.trains.trains.is_empty() or train.is_moving(), "trein vertrekt weer")
	await game.screenshot("53-station-leeg")
	camera.position = IsoMath.cell_to_screen(Vector2(StationScenario.VILLAGE_SQUARE))
	await game.wait(0.4)
	await game.screenshot("54-dorp")
	camera.position = IsoMath.cell_to_screen(Vector2(160, 42))
	await game.wait(0.4)
	await game.screenshot("54-munitiewagons")
	for cell: Vector2i in StationScenario.WAGONS:
		simulation.bombard(Entity.Team.PLAYER, Vector2(cell + Vector2i(1, 0)), 1.0, 12, 1.0)
	await game.wait(3.6)
	await game.screenshot("54-munitie-ontploft")
	_expect(StationScenario._are_wagons_gone(simulation), "munitiewagons zijn weg")
	await _call_howitzers(game)


func _airfield(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	await game.screenshot("60-vliegveld-briefing")
	await _press(ui.get_node("BriefingPanel"), "Begin de missie")
	var camera: Camera2D = game.main.get_node("Camera")
	for place: Array in [["vliegveld", 160, 52], ["toren", 163, 65], ["radarpost", 111, 17], ["poort", 131, 58]]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.6)
		await game.screenshot("61-%s" % place[0])
	var player: Entity.Team = Entity.Team.PLAYER
	var near: Vector2i = simulation.teams[player].buildings[0].cell
	for place: Array in [["radar_post", 0], ["anti_air_gun", 5], ["gun_turret", 7], ["mg_post", 9]]:
		var type: BuildingType = load("res://data/buildings/%s.tres" % place[0])
		var cell: Vector2i = near + Vector2i(place[1], 6)
		_expect(simulation.add_building(Building.new(type, cell, player)), "%s past" % place[0])
	camera.position = IsoMath.cell_to_screen(Vector2(near) + Vector2(3, 6))
	await game.wait(0.5)
	await game.screenshot("62-geschut")
	simulation.air.send_raid(Entity.Team.ENEMY, Vector2(near) + Vector2(8, 8), 2, Vector2.LEFT, 5.0)
	await game.wait(1.5)
	await game.screenshot("62-luchtalarm")
	var is_downed: Callable = func() -> bool:
		return simulation.air.strikes.any(func(strike: AirStrike) -> bool: return strike.is_downed())
	# Op een traag scherm loopt het spel langzamer dan de klok.
	for i: int in range(100):
		if is_downed.call():
			break
		await game.wait(0.2)
	_expect(is_downed.call(), "luchtafweer haalt een toestel neer")
	await game.screenshot("63-aanval")
	await game.wait(1.5)
	await game.screenshot("64-na-de-aanval")
	await _truck_orders(game)
	for unit: Unit in simulation.get_team_units(Entity.Team.ENEMY):
		unit.combat.health = 0.0
	AirfieldScenario._send_planes(simulation)
	camera.position = IsoMath.cell_to_screen(Vector2(150, 58))
	for i: int in range(150):
		if simulation.air.landings[0].get_position().x > 140.0:
			break
		await game.wait(0.2)
	await game.screenshot("65-landing")
	for i: int in range(150):
		if simulation.air.landings.all(func(plane: PlaneLanding) -> bool: return plane.is_halted()):
			break
		await game.wait(0.2)
	_expect(simulation.air.landings.back().is_halted(), "de vliegtuigen staan stil")
	camera.position = IsoMath.cell_to_screen(Vector2(175, 58))
	await game.wait(0.5)
	await game.screenshot("66-geland")


## Sneeuw, de eigen Thunderbolts en beide soorten aanval, met de muis en het toetsenbord.
func _castle(game: VisualScenario) -> void:
	var ui: Node = game.main.get_node("UI")
	var simulation: Simulation = game.main.simulation
	await game.screenshot("70-kasteel-briefing")
	await _press(ui.get_node("BriefingPanel"), "Begin de missie")
	var camera: Camera2D = game.main.get_node("Camera")
	for place: Array in [["vliegveld", 34, 52], ["basis", 60, 70], ["montreval", 121, 60], ["luchtafweer", 117, 51], ["ondiepte", 147, 101], ["kasteel", 199, 58]]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.6)
		await game.screenshot("71-%s" % place[0])
	var target: Vector2 = Vector2(108, 40)
	var soldiers: Array[Unit] = []
	for i: int in range(6):
		var soldier: Unit = Unit.new(CastleScenario.GERMAN, target + Vector2(0, i - 3), Vector2.LEFT, Entity.Team.ENEMY)
		if simulation.add_unit(soldier):
			soldiers.append(soldier)
	var planes: Array[Building] = simulation.teams[Entity.Team.PLAYER].get_aircraft()
	for with_guns: bool in [true, false]:
		camera.position = IsoMath.cell_to_screen(target)
		simulation.teams[Entity.Team.PLAYER].air_wait = 0.0
		await game.wait(0.3)
		game.key(KEY_G if with_guns else KEY_F)
		await game.wait(0.3)
		await game.screenshot("72-kiezen-%s" % ("boordwapens" if with_guns else "bommen"))
		game.click(root.get_visible_rect().size * 0.5, MOUSE_BUTTON_LEFT)
		if with_guns:
			camera.position = IsoMath.cell_to_screen(Vector2(40, 56))
			await game.wait(2.5)
			await game.screenshot("73-opstijgen")
			_expect(planes.all(func(plane: Building) -> bool: return plane.is_flying()), "alle toestellen gaan mee")
			camera.position = IsoMath.cell_to_screen(target)
		for i: int in range(100):
			if not simulation.air.strikes.is_empty() and simulation.air.strikes[0].dropped > 3:
				break
			await game.wait(0.1)
		_expect(not simulation.air.strikes.is_empty(), "vliegtuig is onderweg")
		if not simulation.air.strikes.is_empty():
			_expect(simulation.air.strikes[0].is_strafing == with_guns, "goede lading")
		await game.screenshot("73-%s" % ("boordwapens" if with_guns else "bommen"))
		await game.wait(4.0)
		if with_guns:
			# De vlucht terug duurt te lang voor deze test; bij de bommen zijn we er wel bij.
			for plane: Building in planes:
				plane.flight = -1.0
	_expect(soldiers.filter(func(unit: Unit) -> bool: return unit.combat.is_dead()).size() > 2, "soldaten geraakt")
	camera.position = IsoMath.cell_to_screen(Vector2(40, 56))
	for i: int in range(60):
		if planes[0].flight > 27.0 or not planes[0].is_flying():
			break
		await game.wait(0.5)
	await game.screenshot("74-landen")
	_expect(simulation.teams[Entity.Team.PLAYER].get_aircraft().size() == planes.size(), "alle toestellen terug")
	await _full_build_menu(game)


## Los te draaien, want de rest van missie 8 duurt lang.
func _full_menu(game: VisualScenario) -> void:
	await _press(game.main.get_node("UI/BriefingPanel"), "Begin de missie")
	await game.wait(0.5)
	await _full_build_menu(game)


## Met alles gebouwd is het bouwmenu het langst; de onderste rij moet dan te zien blijven.
func _full_build_menu(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var player: Entity.Team = Entity.Team.PLAYER
	var base: Vector2i = simulation.teams[player].buildings[0].cell
	for key: String in ["war_factory", "ammunition_depot", "first_aid_post", "radar_post"]:
		var type: BuildingType = load("res://data/buildings/%s.tres" % key)
		_expect(_build_near(simulation, type, base), "%s past" % key)
	await game.wait(0.5)
	var menu: Rect2 = game.main.get_node("UI/BuildPanel").get_global_rect()
	var minimap: Rect2 = game.main.get_node("UI/Minimap").get_global_rect()
	_expect(menu.end.y <= minimap.position.y + 1.0, "bouwmenu boven de minimap: %s" % menu)
	var centre: BuildingType = load("res://data/buildings/engineering_centre.tres")
	_expect(_build_near(simulation, centre, base), "engineering_centre past")
	await game.wait(0.5)
	menu = game.main.get_node("UI/BuildPanel").get_global_rect()
	_expect(menu.end.y <= minimap.position.y + 1.0, "ook met de M12: %s" % menu)
	await game.screenshot("74-vol-bouwmenu")


func _build_near(simulation: Simulation, type: BuildingType, base: Vector2i) -> bool:
	for down: int in range(3, 40):
		for right: int in range(-down, down + 1):
			var cell: Vector2i = base + Vector2i(right, down)
			var area: Rect2i = Rect2i(cell, type.get_size())
			if simulation.can_place(Entity.Team.PLAYER, type, cell) and simulation.is_free_of_units(area):
				return simulation.add_building(Building.new(type, cell))
	return false


## Stuurt een vrachtwagen weg en zet hem met de muis weer aan het werk. Toont ook of
## de aankondiging van de radar naast het bouwmenu blijft.
func _truck_orders(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var near: Vector2i = simulation.teams[Entity.Team.PLAYER].buildings[0].cell
	var depot: Building = Building.new(load("res://data/buildings/supply_depot.tres"), near + Vector2i(5, 0))
	_expect(simulation.add_building(depot), "depot past")
	var truck: Unit = Unit.new(
		load("res://data/units/supply_truck.tres"), Vector2(near) + Vector2(4, 5), Vector2.RIGHT
	)
	_expect(simulation.add_unit(truck), "vrachtwagen past")
	simulation.execute(MoveCommand.new([truck], near + Vector2i(6, 6)))
	game.main.get_node("Camera").position = IsoMath.cell_to_screen(depot.position)
	game.main.selection.replace([truck] as Array[Unit])
	await game.wait(1.0)
	_expect(truck.harvest.step == HarvestState.Step.PAUSED, "vrachtwagen wacht")
	var status: StatusPanel = game.main.get_node("UI/StatusPanel")
	simulation.zones[1].elapsed = simulation.zones[1].required
	await game.wait(0.3)
	var menu: Control = game.main.get_node("UI/BuildPanel")
	_expect(
		status.visible and not status.get_global_rect().intersects(menu.get_global_rect()),
		"radar naast het bouwmenu: %s" % status.get_global_rect()
	)
	await game.screenshot("61-vrachtwagen-wacht")
	await game.click(game.view_of(Vector2(depot.cell)) + Vector2(0, -20), MOUSE_BUTTON_RIGHT)
	_expect(truck.harvest.step == HarvestState.Step.TO_DEPOT, "klik op het dak zet hem aan het werk")
	simulation.zones[1].elapsed = 0.0


## Bouwt een hulppost en een Command Post en laat de houwitsers schieten.
func _call_howitzers(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var ui: Node = game.main.get_node("UI")
	var player: Entity.Team = Entity.Team.PLAYER
	var panel: SupportPanel = ui.get_node("ArtilleryPanel")
	_expect(not panel.visible, "nog geen houwitsers")
	var near: Vector2i = simulation.teams[player].buildings[0].cell
	for place: Array in [["first_aid_post", 0], ["command_post", 3]]:
		var type: BuildingType = load("res://data/buildings/%s.tres" % place[0])
		var cell: Vector2i = near + Vector2i(place[1], 5)
		_expect(simulation.add_building(Building.new(type, cell, player)), "%s past" % place[0])
	var camera: Camera2D = game.main.get_node("Camera")
	camera.position = IsoMath.cell_to_screen(Vector2(near) + Vector2(3, 4))
	await game.wait(0.5)
	_expect(panel.visible and _is_on_screen(panel), "knop: %s" % panel.get_global_rect())
	_expect(simulation.teams[player].artillery_wait > 140.0, "houwitsers tellen eerst af")
	await game.screenshot("55-command-post")
	simulation.teams[player].artillery_wait = 0.0
	camera.position = IsoMath.cell_to_screen(Vector2(59, 58))
	await game.wait(0.4)
	await game.key(KEY_H)
	await game.wait(0.2)
	await game.screenshot("56-houwitsers-kiezen")
	await game.click(game.view_of(Vector2(59, 58)))
	_expect(simulation.barrages.size() == 1, "houwitsers schieten")
	await game.wait(3.6)
	await game.screenshot("57-houwitsers")


func _press(parent: Node, text: String, is_start: bool = false) -> void:
	for button: Node in parent.find_children("*", "Button", true, false):
		var label: String = (button as Button).text
		if label == text or (is_start and label.begins_with(text)):
			(button as Button).pressed.emit()
	await process_frame


func _is_on_screen(control: Control) -> bool:
	return Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(control.get_global_rect())


func _selection(game: VisualScenario) -> void:
	var selection: Selection = game.main.selection
	await game.screenshot("01-start")

	# De tank op (31, 40): klik op de romp.
	var tank: Vector2 = game.view_of(Vector2(31, 40)) + Vector2(0, -12)
	await game.click(tank)
	_expect(selection.get_units().size() == 1, "klik selecteert één unit")
	await game.key(KEY_2, true)
	await game.screenshot("02-klik")

	await game.double_click(tank)
	_expect(selection.get_units().size() == 6, "dubbelklik selecteert alle tanks in beeld")
	await game.screenshot("03-dubbelklik")

	var from: Vector2 = game.view_of(Vector2(20, 34))
	var to: Vector2 = game.view_of(Vector2(30, 36))
	await game.drag_start(from, to)
	await game.screenshot("04-sleepkader")
	await game.drag_end(to)
	var boxed: int = selection.get_units().size()
	_expect(boxed > 3, "sleepkader selecteert meerdere units: %d" % boxed)
	await game.screenshot("05-na-slepen")

	await game.click(tank, MOUSE_BUTTON_LEFT, true)
	_expect(selection.get_units().size() == boxed + 1, "Shift voegt toe")
	await game.click(tank, MOUSE_BUTTON_LEFT, true)
	_expect(selection.get_units().size() == boxed, "Shift haalt weer weg")

	await game.key(KEY_2)
	_expect(selection.get_units().size() == 1, "cijfertoets roept de groep op")
	await game.click(game.view_of(Vector2(38, 28)))
	_expect(selection.is_empty(), "klik op lege grond maakt leeg")


func _movement(game: VisualScenario) -> void:
	var from: Vector2 = game.view_of(Vector2(20, 34))
	var to: Vector2 = game.view_of(Vector2(30, 36))
	await game.drag_start(from, to)
	await game.drag_end(to)
	var units: Array[Unit] = game.main.selection.get_units()
	var goal: Vector2i = Vector2i(33, 23)
	await game.click(game.view_of(goal), MOUSE_BUTTON_RIGHT)
	await game.wait(2.5)
	await game.screenshot("06-onderweg")
	for i: int in range(90):
		if game.main.simulation.is_everyone_idle():
			break
		await game.wait(0.5)
	_expect(game.main.simulation.is_everyone_idle(), "iedereen is aangekomen")
	var farthest: float = 0.0
	for unit: Unit in units:
		farthest = maxf(farthest, unit.position.distance_to(goal))
	_expect(farthest < 6.0, "groep staat bij het doel, verste op %.1f cellen" % farthest)
	await game.screenshot("07-aangekomen")


func _combat(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	await game.double_click(game.view_of(Vector2(31, 40)) + Vector2(0, -12))
	var enemy: Unit = null
	for unit: Unit in simulation.get_team_units(Entity.Team.ENEMY):
		if unit.get_cell() == Vector2i(47, 30):
			enemy = unit
	await game.click(game.view_of(enemy.position) + Vector2(0, -12), MOUSE_BUTTON_RIGHT)
	var attackers: Array[Unit] = game.main.selection.get_units()
	_expect(attackers[0].combat.target == enemy, "rechtsklik op een vijand geeft een aanvalsbevel")
	for i: int in range(60):
		await game.wait(0.5)
		if i == 14 or i == 20:
			await game.screenshot("08-gevecht-%d" % i)
		if enemy.combat.is_dead():
			break
	_expect(enemy.combat.is_dead(), "doelwit is vernietigd")
	_expect(not simulation.units.has(enemy), "vernietigde unit is van het veld")
	await game.screenshot("09-na-gevecht")


func _stress(game: VisualScenario) -> void:
	await game.key(KEY_P)
	var count: int = game.main.simulation.units.size()
	_expect(count >= 100, "prestatietest heeft 100 units: %d" % count)
	await game.wait(6.0)
	await game.screenshot("10-prestatietest")
	var moving: int = 0
	for unit: Unit in game.main.simulation.units:
		moving += 1 if unit.movement.is_stepping else 0
	_expect(moving > 20, "units zijn onderweg: %d" % moving)


func _base_building(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var state: TeamState = simulation.teams[Entity.Team.PLAYER]
	await game.screenshot("11-basis-start")
	_check_menu(game)
	await game.build("power_plant", Vector2(18, 41))
	_expect(state.buildings.size() == 2, "Field Generator staat")
	await game.build("supply_depot", Vector2(13, 42))
	_expect(state.buildings.size() == 3, "Supply Depot staat")
	await game.build("barracks", Vector2(22, 40))
	_expect(state.buildings.size() == 4, "Barracks staan")
	await game.screenshot("12-basis")
	var soldiers: int = simulation.get_team_units(Entity.Team.PLAYER).size()
	await game.click(game.button_of("rifle_infantry"))
	await game.click(game.button_of("rifle_infantry"))
	var credits: int = state.credits
	var trained: int = 0
	for i: int in range(120):
		await game.wait(0.5)
		trained = simulation.get_team_units(Entity.Team.PLAYER).size() - soldiers
		if state.credits > credits and trained == 2:
			break
	_expect(state.credits > credits, "vrachtwagen levert voorraden af")
	_expect(trained == 2, "twee soldaten getraind: %d" % trained)
	await game.screenshot("13-economie")
	var count: int = state.buildings.size()
	await game.build("mg_post", Vector2(27, 38))
	_expect(state.buildings.size() == count + 1, "mitrailleurpost staat buiten de basis")
	await game.screenshot("13-mitrailleurpost")


## Zet een gebouw neer op een plek vol eigen troepen.
func _build_over_units(game: VisualScenario) -> void:
	var simulation: Simulation = game.main.simulation
	var state: TeamState = simulation.teams[Entity.Team.PLAYER]
	state.credits += 1000
	var type: BuildingType = load("res://data/buildings/power_plant.tres")
	var cell: Vector2i = Vector2i.MIN
	for candidate: Vector2i in MapData.cells_in(Rect2i(8, 30, 25, 25)):
		var area: Rect2i = Rect2i(candidate, type.get_size())
		if simulation.can_place(Entity.Team.PLAYER, type, candidate):
			if simulation.is_free_of_units(area) and simulation.map.is_area_walkable(area.grow(2)):
				cell = candidate
				break
	_expect(cell != Vector2i.MIN, "vrije plek voor de proef")
	for at: Vector2i in MapData.cells_in(Rect2i(cell, type.get_size())):
		var soldier: UnitType = load("res://data/units/rifle_infantry.tres")
		simulation.add_unit(Unit.new(soldier, at, Vector2.RIGHT))
	game.main.get_node("Camera").position = IsoMath.cell_to_screen(cell)
	await game.wait(0.5)
	var count: int = state.buildings.size()
	await game.click(game.button_of("power_plant"))
	for i: int in range(80):
		await game.wait(0.5)
		if simulation.production.get_ready_building(Entity.Team.PLAYER) != null:
			break
	await game.screenshot("14-bouwplek-vol")
	await game.click(game.button_of("power_plant"))
	await game.click(game.view_of(Vector2(cell) + Vector2(type.footprint - Vector2i.ONE) * 0.5))
	_expect(simulation.construction.get_site(Entity.Team.PLAYER) != null, "troepen gaan opzij")
	await game.wait(0.4)
	await game.screenshot("14-bouwplek-wijken")
	await game.wait(6.0)
	_expect(state.buildings.size() == count + 1, "gebouw staat nadat iedereen weg is")
	await game.screenshot("14-bouwplek-klaar")


func _base_management(game: VisualScenario) -> void:
	var state: TeamState = game.main.simulation.teams[Entity.Team.PLAYER]
	var barracks: Building = state.get_producer(ProductType.Category.INFANTRY)
	var panel: BuildingPanel = game.main.get_node("UI/BuildingPanel")
	barracks.combat.health *= 0.5
	await game.click(game.view_of(barracks.position))
	_expect(game.main.selection.building == barracks, "klik kiest een eigen gebouw")
	_expect(panel.visible and _is_on_screen(panel), "gebouwpaneel: %s" % panel.get_global_rect())
	await _press(panel, "Repareren", true)
	_expect(barracks.is_repairing, "knop start de reparatie")
	var goal: Vector2i = Vector2i(barracks.position) + Vector2i(5, 1)
	await game.click(game.view_of(goal), MOUSE_BUTTON_RIGHT)
	var rally: Vector2i = state.rally_points.get(ProductType.Category.INFANTRY, Vector2i.ZERO)
	_expect(rally == goal, "rechtsklik zet het verzamelpunt: %s" % rally)
	await game.wait(0.5)
	await game.screenshot("13-gebouw-gekozen")
	game.main.selection.replace(game.main.simulation.get_team_units(Entity.Team.PLAYER))
	_expect(not panel.visible, "paneel sluit bij het kiezen van units")
	await game.key(KEY_Q)
	var input: CommandInput = game.main.find_children("*", "CommandInput", true, false)[0]
	_expect(input.is_advancing, "Q kiest een plek om op te rukken")
	_expect(Input.get_current_cursor_shape() == CommandInput.ADVANCE_SHAPE, "cursor van het oprukken")
	await game.click(game.view_of(goal), MOUSE_BUTTON_RIGHT)
	_expect(not input.is_advancing, "rechtsklik geeft het bevel")
	_expect(
		game.main.simulation.get_team_units(Entity.Team.PLAYER).any(
			func(unit: Unit) -> bool: return unit.combat.is_assaulting()
		), "troepen rukken op"
	)
	_expect(Input.get_current_cursor_shape() != CommandInput.ADVANCE_SHAPE, "gewone cursor terug")
	await game.key(KEY_Q)
	await game.click(game.view_of(barracks.position))
	var count: int = state.buildings.size()
	await _press(panel, "Verkopen", true)
	_expect(state.buildings.size() == count - 1, "gebouw verkocht")
	_expect(not panel.visible, "paneel sluit na verkoop")


func _countryside(game: VisualScenario) -> void:
	var camera: RtsCamera = game.main.get_node("Camera")
	for place: Array in [
		["start", 22, 19], ["dorp", 48, 28], ["brug", 73, 55], ["akkers", 48, 12], ["zuid", 50, 80],
	]:
		camera.position = IsoMath.cell_to_screen(Vector2(place[1], place[2]))
		await game.wait(0.4)
		await game.screenshot("21-vrij-%s" % place[0])
	var clouds: CanvasItem = game.main.get_node("Atmosphere").get_child(1)
	_expect(not clouds.visible, "geen wolken bij gewone zoom")
	var old_zoom: float = camera.zoom.x
	camera.restore(IsoMath.cell_to_screen(Vector2(45, 42)), camera.min_zoom)
	await game.wait(0.4)
	_expect(clouds.visible, "wolken als je helemaal uitzoomt")
	await game.screenshot("21-vrij-wolken")
	camera.restore(camera.position, old_zoom)


func _saving(game: VisualScenario) -> void:
	SaveGames.folder = "user://test_saves"
	for slot: String in SaveGames.SLOTS:
		DirAccess.remove_absolute(SaveGames.folder.path_join("spel_%s.json" % slot))
	var units: Array[Unit] = game.main.simulation.get_team_units(Entity.Team.PLAYER)
	game.main.simulation.execute(MoveCommand.new(units, Vector2i(26, 26)))
	await game.wait(1.0)
	await game.key(KEY_ESCAPE)
	var pause: PauseMenu = game.main.get_node("UI/PauseMenu")
	_expect(pause.visible and paused, "Escape zet het spel stil")
	_expect(_is_on_screen(pause), "pauzemenu past in beeld: %s" % pause.get_global_rect())
	await _press(pause, "Spel opslaan")
	var panel: SavePanel = game.main.find_children("*", "SavePanel", true, false)[0]
	await _press(panel, "1 ", true)
	await process_frame
	_expect(_is_on_screen(panel), "opslagvenster past in beeld: %s" % panel.get_global_rect())
	await game.screenshot("22-opslaan")
	_expect(SaveGames.is_usable(SaveGames.read_header("1")), "spel staat op schijf")
	var before: Vector2 = units[0].position
	var camera_at: Vector2 = game.main.get_node("Camera").position
	var state: Dictionary = SaveGames.read_state("1")
	_expect(not state.is_empty(), "spel is leesbaar")
	await _press(panel, "Terug")
	await _press(pause, "Verder spelen")
	await game.start(SkirmishScenario.new(), state)
	var unit: Unit = game.main.simulation.units[0]
	_expect(unit.position.distance_to(before) < 4.0, "unit staat waar hij was: %s" % unit.position)
	_expect(not unit.movement.is_idle(), "en loopt verder")
	var moved: float = game.main.get_node("Camera").position.distance_to(camera_at)
	_expect(moved < 1.0, "camera staat op dezelfde plek: %.1f" % moved)
	await game.wait(0.5)
	await game.screenshot("23-geladen")


func _victory(game: VisualScenario) -> void:
	var enemy: TeamState = game.main.simulation.teams[Entity.Team.ENEMY]
	_expect(enemy.buildings.size() > 3, "vijand bouwt zijn basis: %d" % enemy.buildings.size())
	var camera: Camera2D = game.main.get_node("Camera")
	camera.position = IsoMath.cell_to_screen(Vector2(50, 14))
	await game.wait(1.5)
	await game.screenshot("14-vijandelijke-basis")
	for building: Building in enemy.buildings:
		building.combat.health = 0.0
	await game.wait(1.0)
	_expect((game.main.get_node("UI/EndScreen") as Control).visible, "uitslag verschijnt")
	await game.screenshot("15-overwinning")


func _check_menu(game: VisualScenario) -> void:
	var screen: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var panel: Control = game.main.get_node("UI/BuildPanel")
	var area: Rect2 = panel.get_global_rect()
	_expect(screen.encloses(area), "menu past in beeld: %s" % area)
	for node: Node in panel.find_children("*", "ProductButton", true, false):
		var button: ProductButton = node as ProductButton
		if not area.encloses(button.get_global_rect()):
			_expect(false, "knop valt buiten het menu: %s" % button.type.display_name)
		for line: String in button.get_name_lines():
			# Wat nog op slot zit, staat er klein en zonder naam.
			if not button.is_locked() and button.get_text_width(line) > button.size.x - 4:
				_expect(false, "tekst past niet op de knop: %s" % line)


func _expect(condition: bool, message: String) -> void:
	print("  %s %s" % ["ok     " if condition else "GEFAALD", message])
	if not condition:
		_failures += 1
