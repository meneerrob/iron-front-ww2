class_name PauseMenu
extends MenuPanel
## Verschijnt met Escape en zet het spel stil.

signal restart_requested
signal menu_requested

var _saver: GameSaver
var _save_button: Button
var _sub_panel: SubPanel


func _ready() -> void:
	add_title("PAUZE")
	add_button("Verder spelen", close)
	_save_button = add_button("Spel opslaan", _open_save_panel)
	add_button("Spel laden", _open_load_panel)
	add_button("Instellingen", _open_settings)
	add_button("Opnieuw beginnen", restart_requested.emit)
	add_button("Naar hoofdmenu", menu_requested.emit)
	place_in_center()
	hide()


func setup(saver: GameSaver) -> void:
	_saver = saver


func _unhandled_input(event: InputEvent) -> void:
	if visible and get_tree().paused and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	_save_button.disabled = _saver == null or not _saver.can_save()
	get_tree().paused = true
	show()


func close() -> void:
	hide()
	get_tree().paused = false


func _open_save_panel() -> void:
	_open(SavePanel.new(_saver))


func _open_load_panel() -> void:
	_open(SavePanel.new())


func _open_settings() -> void:
	_open(SettingsPanel.new())


func _open(panel: SubPanel) -> void:
	hide()
	_sub_panel = panel
	panel.closed.connect(_on_sub_panel_closed)
	add_sibling(panel)


func _on_sub_panel_closed() -> void:
	_sub_panel.queue_free()
	_sub_panel = null
	show()
