class_name MainMenu
extends Control
## Startmenu met de campagne, de losse missie, het vrije gevecht en de instellingen.

const BACKGROUND: Texture2D = preload("res://assets/sprites/menu_background.jpg")
const TITLE: Texture2D = preload("res://assets/ui/title.png")
const TITLE_WIDTH: float = 640.0
const BUTTON_WIDTH: float = 500.0
const LEFT: float = 100.0

var _column: VBoxContainer
var _sub_panel: SubPanel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameSettings.load_from_disk()
	UiSound.play_loop(UiSound.MARCH, GameSettings.MUSIC_BUS)
	_add_background()
	_add_embers()
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 10)
	_column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_column.offset_left = LEFT
	_column.offset_right = LEFT + TITLE_WIDTH
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_column)
	_column.add_child(_create_title())
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 26.0
	_column.add_child(gap)
	_add_button("Campagne", "campaign", _open_campaign)
	_add_button("Operation First Strike", "strike", _choose_difficulty.bind(FirstStrikeScenario))
	_add_button("Vrij gevecht", "skirmish", _open_maps)
	_add_button("Spel laden", "load", _open_load_panel).disabled = not SaveGames.has_any()
	_add_button("Instellingen", "settings", _open_settings)
	_add_button("Stoppen", "quit", get_tree().quit)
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


## Vonken die langzaam door het beeld drijven, als van een brand buiten beeld.
func _add_embers() -> void:
	var glow: Gradient = Gradient.new()
	glow.set_color(0, Color(1.0, 0.75, 0.35, 0.0))
	glow.add_point(0.2, Color(1.0, 0.7, 0.3, 0.9))
	glow.add_point(0.7, Color(1.0, 0.4, 0.15, 0.7))
	glow.set_color(glow.get_point_count() - 1, Color(0.8, 0.2, 0.05, 0.0))
	var embers: CPUParticles2D = CPUParticles2D.new()
	embers.amount = 46
	embers.lifetime = 9.0
	embers.preprocess = 9.0
	embers.position = Vector2(1150.0, 1000.0)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(950.0, 90.0)
	embers.direction = Vector2(-0.5, -1.0)
	embers.spread = 22.0
	embers.gravity = Vector2(-5.0, -7.0)
	embers.initial_velocity_min = 35.0
	embers.initial_velocity_max = 95.0
	embers.scale_amount_min = 0.35
	embers.scale_amount_max = 1.0
	embers.color_ramp = glow
	embers.texture = _create_spark()
	add_child(embers)


## Zacht rond lichtpuntje.
func _create_spark() -> GradientTexture2D:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var spark: GradientTexture2D = GradientTexture2D.new()
	spark.gradient = fade
	spark.width = 16
	spark.height = 16
	spark.fill = GradientTexture2D.FILL_RADIAL
	spark.fill_from = Vector2(0.5, 0.5)
	spark.fill_to = Vector2(1.0, 0.5)
	return spark


func _create_title() -> TextureRect:
	var title: TextureRect = TextureRect.new()
	title.texture = TITLE
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var ratio: float = float(TITLE.get_height()) / TITLE.get_width()
	title.custom_minimum_size = Vector2(TITLE_WIDTH, TITLE_WIDTH * ratio)
	return title


func _add_button(text: String, icon: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	UiStyle.apply_to_menu_button(button, load("res://assets/ui/icon_%s.png" % icon) as Texture2D)
	button.custom_minimum_size.x = BUTTON_WIDTH
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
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


func _open_maps() -> void:
	var panel: MapPanel = MapPanel.new()
	panel.map_chosen.connect(_on_mission_chosen)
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
