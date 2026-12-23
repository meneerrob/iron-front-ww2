class_name SettingsPanel
extends MenuPanel
## Volume en schermvullend. Wijzigingen gelden meteen.

signal closed

const SLIDERS: Dictionary[String, String] = {
	"effects_volume": "Gevecht",
	"interface_volume": "Meldingen en knoppen",
	"music_volume": "Muziek en omgeving",
}


func _ready() -> void:
	add_title("INSTELLINGEN")
	for key: String in SLIDERS:
		_add_slider(key, SLIDERS[key])
	var toggle: CheckButton = CheckButton.new()
	toggle.text = "Schermvullend"
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.add_theme_font_size_override("font_size", 24)
	toggle.button_pressed = GameSettings.get_value("is_fullscreen")
	toggle.toggled.connect(
		func(is_on: bool) -> void: GameSettings.set_value("is_fullscreen", is_on)
	)
	column.add_child(toggle)
	add_button("Terug", _close)
	place_in_center()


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
