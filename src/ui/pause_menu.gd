class_name PauseMenu
extends MenuPanel
## Verschijnt met Escape en zet het spel stil.

signal restart_requested
signal menu_requested

var _settings: SettingsPanel


func _ready() -> void:
	add_title("PAUZE")
	add_button("Verder spelen", close)
	add_button("Instellingen", _open_settings)
	add_button("Opnieuw beginnen", restart_requested.emit)
	add_button("Naar hoofdmenu", menu_requested.emit)
	place_in_center()
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not get_tree().paused or not (visible or _settings != null):
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	get_tree().paused = true
	show()


func close() -> void:
	if _settings != null:
		GameSettings.save_to_disk()
		_settings.queue_free()
		_settings = null
	hide()
	get_tree().paused = false


func _open_settings() -> void:
	hide()
	_settings = SettingsPanel.new()
	_settings.closed.connect(_on_settings_closed)
	add_sibling(_settings)


func _on_settings_closed() -> void:
	_settings.queue_free()
	_settings = null
	show()
