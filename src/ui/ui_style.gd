class_name UiStyle
extends RefCounted
## Kleuren en vormen die alle panelen, menu's en knoppen delen.

const TITLE_FONT: Font = preload("res://assets/fonts/black_ops_one.woff2")
const PANEL: Color = Color(0.105, 0.12, 0.09, 0.95)
const PANEL_DARK: Color = Color(0.07, 0.08, 0.06, 0.95)
const BORDER: Color = Color(0.4, 0.42, 0.3)
const BUTTON: Color = Color(0.21, 0.235, 0.165)
const BUTTON_HOVER: Color = Color(0.32, 0.35, 0.24)
const BUTTON_PRESSED: Color = Color(0.14, 0.16, 0.11)
const TEXT: Color = Color(0.93, 0.91, 0.82)
const TEXT_DIM: Color = Color(0.7, 0.71, 0.6)
const GOLD: Color = Color(0.98, 0.82, 0.4)
const GOOD: Color = Color(0.55, 0.9, 0.42)
const BAD: Color = Color(1.0, 0.45, 0.33)
const ENEMY: Color = Color(0.95, 0.32, 0.24)


static func create_panel(margin: float = 14.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = _create_box(PANEL, BORDER, 2)
	style.set_content_margin_all(margin)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 8
	return style


static func apply_to_button(button: Button, font_size: int) -> void:
	var states: Dictionary[String, Color] = {
		"normal": BUTTON, "hover": BUTTON_HOVER, "pressed": BUTTON_PRESSED, "disabled": PANEL_DARK,
	}
	for state: String in states:
		var border: Color = GOLD if state == "hover" else BORDER
		var style: StyleBoxFlat = _create_box(states[state], border, 2)
		style.content_margin_left = 22.0
		style.content_margin_right = 22.0
		style.content_margin_top = 9.0
		style.content_margin_bottom = 9.0
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_font_size_override("font_size", font_size)
	button.focus_mode = Control.FOCUS_NONE


static func create_title(text: String, font_size: int, color: Color = GOLD) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", TITLE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func create_label(text: String, font_size: int, color: Color = TEXT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func _create_box(color: Color, border: Color, width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	return style
