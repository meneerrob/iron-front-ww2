class_name SettingsPanel
extends MenuPanel
## Volume en schermvullend. Wijzigingen gelden meteen.

signal closed

const SLIDERS: Dictionary[String, String] = {
	"effects_volume": "Gevecht",
	"interface_volume": "Meldingen en knoppen",
	"music_volume": "Muziek en omgeving",
}

var _fullscreen: Button


func _ready() -> void:
	add_title("INSTELLINGEN")
	for key: String in SLIDERS:
		_add_slider(key, SLIDERS[key])
	_fullscreen = add_button("", _toggle_fullscreen)
	_show_fullscreen()
	add_button("Terug", _close)
	place_in_center()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _toggle_fullscreen() -> void:
	GameSettings.set_value("is_fullscreen", not GameSettings.get_value("is_fullscreen"))
	_show_fullscreen()


func _show_fullscreen() -> void:
	var state: String = "aan" if GameSettings.get_value("is_fullscreen") else "uit"
	_fullscreen.text = "Schermvullend: %s" % state


func _add_slider(key: String, text: String) -> void:
	column.add_child(UiStyle.create_label(text, 24))
	var slider: HSlider = HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size.y = 30.0
	slider.value = GameSettings.get_value(key)
	slider.value_changed.connect(
		func(value: float) -> void: GameSettings.set_value(key, value)
	)
	# Laat na het slepen horen hoe hard het is.
	slider.drag_ended.connect(func(_is_changed: bool) -> void: UiSound.play(UiSound.UNIT_READY))
	column.add_child(slider)


func _close() -> void:
	GameSettings.save_to_disk()
	hide()
	closed.emit()
