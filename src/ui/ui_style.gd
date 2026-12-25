class_name UiStyle
extends RefCounted
## Kleuren, platen en vormen die alle panelen, menu's en knoppen delen.
## De platen komen uit tools/art/interface.py.

const TITLE_FONT: Font = preload("res://assets/fonts/black_ops_one.woff2")
const PANEL_DARK: Color = Color(0.07, 0.08, 0.06, 0.95)
const BORDER: Color = Color(0.4, 0.42, 0.3)
const TEXT: Color = Color(0.95, 0.93, 0.84)
const TEXT_DIM: Color = Color(0.74, 0.74, 0.62)
const TEXT_DISABLED: Color = Color(0.56, 0.56, 0.48)
const GOLD: Color = Color(0.98, 0.82, 0.4)
const GOOD: Color = Color(0.55, 0.9, 0.42)
const BAD: Color = Color(1.0, 0.45, 0.33)
const ENEMY: Color = Color(0.95, 0.32, 0.24)

const PANEL_PLATE: Texture2D = preload("res://assets/ui/panel.png")
const INSET_PLATE: Texture2D = preload("res://assets/ui/inset.png")
const HEADER_PLATE: Texture2D = preload("res://assets/ui/header.png")
const KNOB: Texture2D = preload("res://assets/ui/knob.png")
const STAR: Texture2D = preload("res://assets/ui/icon_star.png")
const BUTTON_PLATES: Dictionary[String, Texture2D] = {
	"normal": preload("res://assets/ui/button_normal.png"),
	"hover": preload("res://assets/ui/button_hover.png"),
	"pressed": preload("res://assets/ui/button_pressed.png"),
	"disabled": preload("res://assets/ui/button_disabled.png"),
}
const MENU_PLATES: Dictionary[String, Texture2D] = {
	"normal": preload("res://assets/ui/menu_button_normal.png"),
	"hover": preload("res://assets/ui/menu_button_hover.png"),
	"pressed": preload("res://assets/ui/menu_button_pressed.png"),
	"disabled": preload("res://assets/ui/menu_button_disabled.png"),
}
const DIVIDER_LINE: float = 150.0


static func create_panel(margin: float = 14.0) -> StyleBoxTexture:
	return _create_plate(PANEL_PLATE, Vector2(28.0, 28.0), Vector2(margin, margin))


## Verdiept vak binnen een paneel.
static func create_inset(margin: float = 8.0) -> StyleBoxTexture:
	return _create_plate(INSET_PLATE, Vector2(24.0, 24.0), Vector2(margin, margin * 0.5))


static func apply_to_button(button: Button, font_size: int) -> void:
	_apply_plates(button, BUTTON_PLATES, Vector2(36.0, 16.0), Vector2(22.0, 9.0))
	button.add_theme_font_size_override("font_size", font_size)


## Grote knop van het hoofdmenu, met een pictogram links.
static func apply_to_menu_button(button: Button, icon: Texture2D) -> void:
	_apply_plates(button, MENU_PLATES, Vector2(80.0, 18.0), Vector2(30.0, 12.0))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", TITLE_FONT)
	button.add_theme_font_size_override("font_size", 27)
	set_icon(button, icon, 36)
	button.add_theme_constant_override("h_separation", 20)


static func set_icon(button: Button, icon: Texture2D, size: int) -> void:
	button.icon = icon
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.add_theme_constant_override("icon_max_width", size)
	button.add_theme_color_override("icon_normal_color", GOLD)
	button.add_theme_color_override("icon_hover_color", Color.WHITE)
	button.add_theme_color_override("icon_pressed_color", GOLD)
	button.add_theme_color_override("icon_disabled_color", Color(TEXT_DISABLED, 0.6))


static func create_title(text: String, font_size: int, color: Color = GOLD) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override("font", TITLE_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_add_shadow(label)
	return label


static func create_label(text: String, font_size: int, color: Color = TEXT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_add_shadow(label)
	return label


static func create_icon(texture: Texture2D, size: float, color: Color = GOLD) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * size
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.modulate = color
	return icon


## Kopje van een groep: een smalle plaat met pictogram en tekst.
static func create_header(text: String, icon: Texture2D) -> PanelContainer:
	var header: PanelContainer = PanelContainer.new()
	header.add_theme_stylebox_override(
		"panel", _create_plate(HEADER_PLATE, Vector2(14.0, 6.0), Vector2(8.0, 0.0))
	)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(create_icon(icon, 18.0))
	row.add_child(create_label(text, 18))
	header.add_child(row)
	return header


## Sierlijn met een ster in het midden, onder titels.
static func create_divider() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	row.add_child(_create_line())
	row.add_child(create_icon(STAR, 18.0))
	row.add_child(_create_line())
	return row


## Balk voor conditie, stroom of voortgang.
static func create_bar(color: Color, height: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(0.03, 0.035, 0.025, 0.95)
	back.border_color = BORDER.darkened(0.45)
	back.set_border_width_all(1)
	bar.add_theme_stylebox_override("background", back)
	set_bar_color(bar, color)
	return bar


static func set_bar_color(bar: ProgressBar, color: Color) -> void:
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not bar.has_theme_stylebox_override("fill"):
		fill = StyleBoxFlat.new()
		fill.border_width_top = 2
		bar.add_theme_stylebox_override("fill", fill)
	fill.bg_color = color.darkened(0.12)
	fill.border_color = color.lightened(0.35)


static func apply_to_slider(slider: HSlider) -> void:
	for part: Array in [["slider", CardArt.FRAME], ["grabber_area", GOLD], ["grabber_area_highlight", GOLD]]:
		var track: StyleBoxFlat = StyleBoxFlat.new()
		track.bg_color = part[1]
		track.border_color = BORDER.darkened(0.4)
		track.set_border_width_all(1)
		track.content_margin_top = 5.0
		track.content_margin_bottom = 5.0
		slider.add_theme_stylebox_override(part[0], track)
	for state: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(state, KNOB)


## Groen, geel of rood, naar hoeveel er over is.
static func get_health_color(ratio: float) -> Color:
	if ratio > 0.6:
		return GOOD
	return GOLD if ratio > 0.3 else BAD


static func _create_line() -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.color = Color(GOLD, 0.45)
	line.custom_minimum_size = Vector2(DIVIDER_LINE, 2.0)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func _apply_plates(
	button: Button, plates: Dictionary[String, Texture2D], corner: Vector2, margin: Vector2
) -> void:
	for state: String in plates:
		var plate: StyleBoxTexture = _create_plate(plates[state], corner, margin)
		# Herhalen geeft op brede knoppen een zichtbaar patroon.
		plate.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		plate.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		if state == "pressed":
			# De tekst zakt mee met de ingedrukte plaat.
			plate.content_margin_top += 1.0
			plate.content_margin_bottom -= 1.0
		button.add_theme_stylebox_override(state, plate)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_disabled_color", TEXT_DISABLED)
	_add_shadow(button)
	button.focus_mode = Control.FOCUS_NONE


static func _add_shadow(control: Control) -> void:
	if control is Label:
		control.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
		control.add_theme_constant_override("shadow_offset_x", 1)
		control.add_theme_constant_override("shadow_offset_y", 2)
	else:
		control.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.03, 0.85))
		control.add_theme_constant_override("outline_size", 4)


static func _create_plate(texture: Texture2D, corner: Vector2, margin: Vector2) -> StyleBoxTexture:
	var plate: StyleBoxTexture = StyleBoxTexture.new()
	plate.texture = texture
	plate.texture_margin_left = corner.x
	plate.texture_margin_right = corner.x
	plate.texture_margin_top = corner.y
	plate.texture_margin_bottom = corner.y
	plate.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	plate.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	plate.content_margin_left = margin.x
	plate.content_margin_right = margin.x
	plate.content_margin_top = margin.y
	plate.content_margin_bottom = margin.y
	return plate
