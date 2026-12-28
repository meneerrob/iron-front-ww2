extends RefCounted
## Hulpfuncties om de echte game met nagebootste invoer te besturen.

const OUTPUT_DIR: String = "res://build/screenshots"

var tree: SceneTree
var main: Node


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree


func start(scenario: Scenario, saved_game: Dictionary = {}) -> void:
	if main != null:
		main.queue_free()
		await tree.process_frame
	main = (load(GameSession.GAME_SCENE) as PackedScene).instantiate()
	main.scenario = scenario
	main.saved_game = saved_game
	tree.root.add_child(main)
	await wait(0.5)


## Tekent tijdens het wachten niets, want zonder videokaart kost dat bijna alle tijd. Met
## --fixed-fps 60 loopt het spel dan veel sneller dan echt.
func wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	await tree.create_timer(seconds).timeout
	RenderingServer.render_loop_enabled = true
	for i: int in range(3):
		await tree.process_frame


## Plek in beeld van een positie in celruimte.
func view_of(cell: Vector2) -> Vector2:
	return tree.root.get_canvas_transform() * IsoMath.cell_to_screen(cell)


func click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, shift: bool = false) -> void:
	_button(at, button, true, shift, false)
	_button(at, button, false, shift, false)
	await tree.process_frame


func double_click(at: Vector2) -> void:
	await click(at)
	_button(at, MOUSE_BUTTON_LEFT, true, false, true)
	_button(at, MOUSE_BUTTON_LEFT, false, false, false)
	await tree.process_frame


func drag_start(from: Vector2, to: Vector2) -> void:
	_button(from, MOUSE_BUTTON_LEFT, true, false, false)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = to
	motion.relative = to - from
	tree.root.push_input(motion, true)
	await tree.process_frame


func drag_end(at: Vector2) -> void:
	_button(at, MOUSE_BUTTON_LEFT, false, false, false)
	await tree.process_frame


func key(code: Key, ctrl: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		event.ctrl_pressed = ctrl
		tree.root.push_input(event, true)
	await tree.process_frame


## Bouwt via het menu en plaatst met het midden op deze cel.
func build(file_name: String, center: Vector2) -> void:
	await click(button_of(file_name))
	for i: int in range(80):
		await wait(0.5)
		if main.simulation.production.get_ready_building(Entity.Team.PLAYER) != null:
			break
	await click(button_of(file_name))
	await click(view_of(center))
	await wait(0.3)


## Midden van de knop van een product in het bouwmenu.
func button_of(file_name: String) -> Vector2:
	for button: Node in main.find_children("*", "ProductButton", true, false):
		var product: ProductType = (button as ProductButton).type
		if product.resource_path.get_file().get_basename() == file_name:
			return (button as ProductButton).get_global_rect().get_center()
	return Vector2.ZERO


func screenshot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = tree.root.get_texture().get_image()
	image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	image.save_jpg("%s/%s.jpg" % [OUTPUT_DIR, file_name], 0.85)


func _button(at: Vector2, index: MouseButton, pressed: bool, shift: bool, double: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = index
	event.pressed = pressed
	event.shift_pressed = shift
	event.double_click = double
	tree.root.push_input(event, true)
