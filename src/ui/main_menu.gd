class_name MainMenu
extends Control
## Startmenu met de campagne, de losse missie, het vrije gevecht en de instellingen.

const BACKGROUND: Texture2D = preload("res://assets/sprites/menu_background.jpg")
const COLUMN_WIDTH: float = 460.0

var _column: VBoxContainer
var _sub_panel: SubPanel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameSettings.load_from_disk()
	UiSound.play_loop(UiSound.MARCH, GameSettings.MUSIC_BUS)
	_add_background()
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 14)
	_column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_column.offset_left = 110.0
	_column.offset_right = 110.0 + COLUMN_WIDTH
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_column)
	_column.add_child(_create_heading("IRON FRONT", 92, UiStyle.GOLD))
	_column.add_child(_create_heading("WORLD WAR II", 38, UiStyle.TEXT))
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 40.0
	_column.add_child(gap)
	_add_button("Campagne", _open_campaign)
	_add_button("Operation First Strike", _choose_difficulty.bind(FirstStrikeScenario))
	_add_button("Vrij gevecht", _choose_difficulty.bind(SkirmishScenario))
	_add_button("Spel laden", _open_load_panel).disabled = not SaveGames.has_any()
	_add_button("Instellingen", _open_settings)
	_add_button("Stoppen", get_tree().quit)
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	_column.add_child(UiStyle.create_label("Versie %s" % version, 20, UiStyle.TEXT_DIM))


func _add_background() -> void:
	var picture: TextureRect = TextureRect.new()
	picture.texture = BACKGROUND
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	# Donkere rand links, zodat de tekst goed leesbaar is.
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(0.03, 0.03, 0.02, 0.92))
	gradient.set_color(1, Color(0.03, 0.03, 0.02, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	var shade: TextureRect = TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 1000.0
	add_child(shade)


func _create_heading(text: String, font_size: int, color: Color) -> Label:
	var label: Label = UiStyle.create_title(text, font_size, color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 4)
	label.add_theme_constant_override("shadow_offset_y", 4)
	return label


func _add_button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiStyle.apply_to_button(button, 32)
	button.pressed.connect(UiSound.play.bind(UiSound.CLICK))
	button.pressed.connect(action)
	_column.add_child(button)
	return button


func _choose_difficulty(script: GDScript) -> void:
	_open(DifficultyPanel.new(script))


func _open_campaign() -> void:
	var panel: CampaignPanel = CampaignPanel.new()
	panel.mission_chosen.connect(_on_mission_chosen)
	_open(panel)


func _on_mission_chosen(script: GDScript) -> void:
	_on_sub_panel_closed()
	_choose_difficulty(script)


func _open_load_panel() -> void:
	_open(SavePanel.new())


func _open_settings() -> void:
	_open(SettingsPanel.new())


func _open(panel: SubPanel) -> void:
	if _sub_panel != null:
		return
	_column.hide()
	_sub_panel = panel
	panel.closed.connect(_on_sub_panel_closed)
	add_child(panel)


func _on_sub_panel_closed() -> void:
	_sub_panel.queue_free()
	_sub_panel = null
	_column.show()
