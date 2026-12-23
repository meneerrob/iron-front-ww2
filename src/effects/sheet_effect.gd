class_name SheetEffect
extends Sprite2D
## Speelt een sprite sheet één keer af en ruimt zichzelf op.

var _duration: float = 1.0
var _elapsed: float = 0.0
var _frame_count: int = 1


func setup(sheet: Texture2D, frame_count: int, duration: float) -> void:
	texture = sheet
	hframes = Art.COLUMNS
	vframes = ceili(float(frame_count) / Art.COLUMNS)
	_frame_count = frame_count
	_duration = duration


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	frame = floori(_elapsed / _duration * _frame_count)
