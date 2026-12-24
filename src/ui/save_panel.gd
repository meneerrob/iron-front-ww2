class_name SavePanel
extends SubPanel
## Lijst met opgeslagen spellen, om op te slaan of om te laden.

const PANEL_WIDTH: float = 900.0
const CONFIRM_TEXT: String = "Overschrijven? Klik nog een keer"

## Gevuld bij opslaan, null bij laden.
var _saver: GameSaver
## Deze plek wordt overschreven bij nog een klik.
var _confirming: String = ""
var _message: String = ""


func _init(saver: GameSaver = null) -> void:
	super()
	_saver = saver
	custom_minimum_size.x = PANEL_WIDTH


func _ready() -> void:
	_refresh()


static func describe(header: Dictionary) -> String:
	var script: GDScript = GameSession.find_scenario(str(header["scenario"]))
	var title: String = (script.new() as Scenario).get_title().capitalize() if script != null else "?"
	var level: Difficulty.Level = clampi(int(header["difficulty"]), 0, 2) as Difficulty.Level
	return "%s  ·  %s  ·  %s  ·  %s" % [
		title, Difficulty.NAMES[level], EndScreen.format_time(header["seconds"]),
		str(header["date"]).left(16),
	]


func _refresh() -> void:
	clear()
	add_title("SPEL OPSLAAN" if _saver != null else "SPEL LADEN")
	if _saver == null:
		_add_slot(SaveGames.AUTOMATIC, "Automatisch")
	for slot: String in SaveGames.SLOTS:
		_add_slot(slot, slot)
	if not _message.is_empty():
		add_text(_message, 22).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_button("Terug", close)
	place_in_center()


func _add_slot(slot: String, label: String) -> void:
	var header: Dictionary = SaveGames.read_header(slot)
	var is_usable: bool = SaveGames.is_usable(header)
	var text: String = "Leeg"
	if _confirming == slot:
		text = CONFIRM_TEXT
	elif is_usable:
		text = describe(header)
	elif not header.is_empty():
		text = "Van een andere versie van het spel"
	var button: Button = add_button("%s   %s" % [label, text], _on_slot_pressed.bind(slot))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 23)
	button.disabled = _saver == null and not is_usable


func _on_slot_pressed(slot: String) -> void:
	if _saver == null:
		if not GameSession.load_game(get_tree(), slot):
			_message = "Dit spel is beschadigd en kan niet geladen worden."
			_refresh()
		return
	if _confirming != slot and not SaveGames.read_header(slot).is_empty():
		_confirming = slot
		_message = ""
	else:
		_confirming = ""
		_message = "Opgeslagen." if _saver.save(slot) else "Opslaan is niet gelukt."
	_refresh()
