class_name SubPanel
extends MenuPanel
## Venster dat vanuit een ander menu opengaat en met Escape weer sluit.

signal closed


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	hide()
	closed.emit()
