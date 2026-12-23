extends RefCounted
## Hulpfuncties om de echte game met nagebootste invoer te besturen.

const OUTPUT_DIR: String = "res://build/screenshots"

var tree: SceneTree
var main: Node


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree


func start() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	main = (load(path) as PackedScene).instantiate()
	tree.root.add_child(main)
	await wait(0.5)


func wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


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
