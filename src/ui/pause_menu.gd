class_name PauseMenu
extends MenuPanel
## Verschijnt met Escape of P en zet het spel stil.

signal restart_requested
signal menu_requested
signal briefing_requested

const RESTART: String = "Opnieuw beginnen"
const CONFIRM: String = "Zeker weten? Klik nog een keer"

var _saver: GameSaver
var _mission: MissionRunner
var _briefing_button: Button
var _radio_button: Button
var _save_button: Button
var _restart_button: Button
var _sub_panel: SubPanel


func _ready() -> void:
	add_title("PAUZE")
	add_button("Verder spelen", close)
	_briefing_button = add_button("Briefing teruglezen", _on_briefing_pressed)
	_radio_button = add_button("Radioberichten", _open_radio_log)
	_save_button = add_button("Spel opslaan", _open_save_panel)
	add_button("Spel laden", _open_load_panel)
	add_button("Instellingen", _open_settings)
	_restart_button = add_button(RESTART, _on_restart_pressed)
	add_button("Naar hoofdmenu", menu_requested.emit)
	place_in_center()
	hide()


## Een gevecht zonder verhaal heeft niets om terug te lezen.
func setup(saver: GameSaver, scenario: Scenario, mission: MissionRunner) -> void:
	_saver = saver
	_mission = mission
	_briefing_button.visible = not scenario.get_briefing().is_empty()
	_radio_button.visible = not scenario.create_events().is_empty()


func _unhandled_input(event: InputEvent) -> void:
	var is_closing: bool = event.is_action_pressed("ui_cancel") or is_pause_key(event)
	if visible and get_tree().paused and is_closing:
		get_viewport().set_input_as_handled()
		close()


static func is_pause_key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	return key != null and key.pressed and not key.echo and key.physical_keycode == KEY_P


func open() -> void:
	_restart_button.text = RESTART
	_save_button.disabled = _saver == null or not _saver.can_save()
	_radio_button.disabled = _mission == null or _mission.messages.is_empty()
	get_tree().paused = true
	# Verborgen knoppen laten anders een lege rand onderaan.
	reset_size()
	place_in_center()
	show()


func close() -> void:
	hide()
	get_tree().paused = false


## Eén klik te veel gooit anders een heel gevecht weg.
func _on_restart_pressed() -> void:
	if _restart_button.text == CONFIRM:
		restart_requested.emit()
	else:
		_restart_button.text = CONFIRM


func _open_save_panel() -> void:
	_open(SavePanel.new(_saver))


func _open_load_panel() -> void:
	_open(SavePanel.new())


func _on_briefing_pressed() -> void:
	_restart_button.text = RESTART
	hide()
	briefing_requested.emit()


func _open_radio_log() -> void:
	_open(RadioLogPanel.new(_mission.messages))


func _open_settings() -> void:
	_open(SettingsPanel.new())


func _open(panel: SubPanel) -> void:
	_restart_button.text = RESTART
	hide()
	_sub_panel = panel
	panel.closed.connect(_on_sub_panel_closed)
	add_sibling(panel)


func _on_sub_panel_closed() -> void:
	_sub_panel.queue_free()
	_sub_panel = null
	show()
