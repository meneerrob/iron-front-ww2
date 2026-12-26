extends SceneTree
## Maakt de verkenningsfoto's voor de briefings: opnames uit het spel zelf, in
## zwart-wit met korrel, vlekken en een witte rand.
## Gebruik: godot --path . --resolution 1920x1080 --script res://tools/art/recon_photos.gd

const PHOTO: Vector2i = Vector2i(480, 340)
const BORDER: int = 18
const ZOOM: float = 1.0
## Per missie: naam van het bestand, scenario en twee plekken op de kaart.
var _shots: Array[Array] = [
	["first_strike", FirstStrikeScenario, Vector2(56, 81), Vector2(35, 49)],
	["beach", BeachScenario, Vector2(25, 28), Vector2(48, 30)],
	["bridgehead", BridgeheadScenario, Vector2(131, 14), Vector2(116, 76)],
	["sainte_marguerite", VillageScenario, Vector2(62, 72), Vector2(46, 73)],
	["last_stand", LastStandScenario, Vector2(57, 51), Vector2(84, 51)],
	["forest", ForestScenario, Vector2(119, 14), Vector2(72, 26)],
	["station", StationScenario, Vector2(140, 39), Vector2(101, 44)],
	["airfield", AirfieldScenario, Vector2(166, 47), Vector2(111, 16)],
	["castle", CastleScenario, Vector2(199, 50), Vector2(125, 58)],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for shot: Array in _shots:
		var main: Node = (load(GameSession.GAME_SCENE) as PackedScene).instantiate()
		main.scenario = (shot[1] as GDScript).new()
		root.add_child(main)
		paused = false
		(main.get_node("UI") as CanvasLayer).hide()
		(main.get_node("World/CellHighlight") as Node2D).modulate.a = 0.0
		(main.get_node("Atmosphere") as CanvasLayer).hide()
		for band: Node in main.find_children("*", "MistBand", true, false):
			(band as MistBand).hide()
		for i: int in range(2):
			var camera: RtsCamera = main.get_node("Camera")
			camera.restore(IsoMath.cell_to_screen(shot[2 + i]), ZOOM)
			await create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			var picture: Image = _develop(root.get_texture().get_image(), hash(shot[0]) + i)
			picture.save_jpg("res://assets/sprites/photo_%s_%d.jpg" % [shot[0], i + 1], 0.88)
		main.queue_free()
		await process_frame
	quit()


## Knipt het midden uit het beeld en drukt het af op fotopapier.
func _develop(image: Image, photo_seed: int) -> Image:
	image.convert(Image.FORMAT_RGB8)
	var size: Vector2i = PHOTO * 2
	image = image.get_region(Rect2i((image.get_size() - size) / 2, size))
	image.resize(PHOTO.x, PHOTO.y, Image.INTERPOLATE_LANCZOS)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = photo_seed
	var full: Vector2i = PHOTO + Vector2i.ONE * BORDER * 2
	var print: Image = Image.create_empty(full.x, full.y, false, Image.FORMAT_RGB8)
	print.fill(Color(0.88, 0.85, 0.77))
	for y: int in range(PHOTO.y):
		for x: int in range(PHOTO.x):
			var light: float = image.get_pixel(x, y).get_luminance()
			light = smoothstep(0.02, 0.62, light) * 0.86 + 0.07 + random.randfn(0.0, 0.035)
			var edge: Vector2 = Vector2(x, y) / Vector2(PHOTO) - Vector2.ONE * 0.5
			light *= 1.0 - 0.8 * edge.length_squared()
			print.set_pixel(x + BORDER, y + BORDER, Color(light, light * 0.95, light * 0.84))
	return print
