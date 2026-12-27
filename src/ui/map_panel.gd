class_name MapPanel
extends SubPanel
## Kiest een kaart voor het vrije gevecht.

signal map_chosen(script: GDScript)

const CARD_WIDTH: float = 430.0
const GAP: float = 22.0


func _init() -> void:
	super()
	custom_minimum_size.x = (
		CARD_WIDTH * SkirmishScenario.get_maps().size()
		+ GAP * (SkirmishScenario.get_maps().size() - 1) + 2.0 * MARGIN
	)


func _ready() -> void:
	add_title("VRIJ GEVECHT")
	add_text("Kies een kaart. Blauw is jouw basis, rood die van de vijand.", 22) \
		.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", int(GAP))
	column.add_child(row)
	for script: GDScript in SkirmishScenario.get_maps():
		row.add_child(_create_card(script))
	add_button("Terug", close)
	place_in_center()


func _create_card(script: GDScript) -> VBoxContainer:
	var scenario: SkirmishScenario = script.new()
	var card: VBoxContainer = VBoxContainer.new()
	card.custom_minimum_size.x = CARD_WIDTH
	card.add_theme_constant_override("separation", 10)
	var picture: TextureRect = TextureRect.new()
	picture.texture = scenario.get_briefing_map()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var source: Vector2 = picture.texture.get_size()
	picture.custom_minimum_size = Vector2(CARD_WIDTH, CARD_WIDTH * source.y / source.x)
	card.add_child(picture)
	var button: Button = Button.new()
	button.text = scenario.get_map_name()
	UiStyle.apply_to_button(button, 26)
	button.pressed.connect(UiSound.play.bind(UiSound.CLICK))
	button.pressed.connect(map_chosen.emit.bind(script))
	card.add_child(button)
	card.add_child(MedalRow.create(scenario.get_key(), 20))
	var text: Label = UiStyle.create_label(scenario.get_map_description(), 20, UiStyle.TEXT_DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = CARD_WIDTH
	card.add_child(text)
	return card
