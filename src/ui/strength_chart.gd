class_name StrengthChart
extends Control
## Lijngrafiek met de legerwaarde van beide partijen tijdens het gevecht.
## De muis erboven toont de waarden op dat moment.

const PLAYER_COLOR: Color = Color("#4a9ad0")
const ENEMY_COLOR: Color = Color("#d8503c")
const PLOT_MARGIN: Vector2 = Vector2(78.0, 14.0)
## Ruimte rechts voor de namen bij de lijnen, en onder voor de minuten.
const END_ROOM: Vector2 = Vector2(96.0, 32.0)
const FONT_SIZE: int = 18
const STEPS: Array[int] = [500, 1000, 2000, 5000, 10000, 20000, 50000]
const MINUTE_STEPS: Array[int] = [1, 2, 5, 10, 20, 30, 60]
## De twee namen staan nooit over elkaar heen.
const LABEL_GAP: float = 22.0

var _times: PackedInt32Array
var _player: PackedInt32Array
var _enemy: PackedInt32Array
var _first: float = 0.0
var _seconds: float = 1.0
var _hovered: int = -1


func setup(report: BattleReport) -> void:
	_times = report.get_times()
	_player = report.get_strength(Entity.Team.PLAYER)
	_enemy = report.get_strength(Entity.Team.ENEMY)
	_first = _times[0]
	_seconds = maxf(_times[-1] - _first, 1.0)
	mouse_exited.connect(_hover.bind(-1))


func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null:
		return
	var plot: Rect2 = _get_plot()
	var best: int = -1
	for i: int in range(_player.size()):
		var distance: float = absf(_get_x(i, plot) - motion.position.x)
		if best < 0 or distance < absf(_get_x(best, plot) - motion.position.x):
			best = i
	_hover(best)


func _hover(index: int) -> void:
	if _hovered != index:
		_hovered = index
		queue_redraw()


func _draw() -> void:
	var plot: Rect2 = _get_plot()
	var step: int = _choose(STEPS, _get_most() / 3.0)
	for value: int in range(0, _get_top() + 1, step):
		var y: float = _get_y(value, plot)
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(UiStyle.TEXT, 0.14), 1.0)
		_write("$ %d" % value, Vector2(0.0, y + 6.0), PLOT_MARGIN.x - 12.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var between: int = _choose(MINUTE_STEPS, _seconds / 60.0 / 8.0)
	var minute: int = ceili(_first / 60.0 / between) * between
	while minute * 60.0 <= _first + _seconds:
		var x: float = plot.position.x + plot.size.x * (minute * 60.0 - _first) / _seconds
		_write("%d min" % minute, Vector2(x - 40.0, plot.end.y + 24.0), 80.0, HORIZONTAL_ALIGNMENT_CENTER)
		minute += between
	_draw_series(_enemy, ENEMY_COLOR, plot)
	_draw_series(_player, PLAYER_COLOR, plot)
	_draw_names(plot)
	if _hovered >= 0 and _hovered < _player.size():
		_draw_hover(plot)


func _draw_series(values: PackedInt32Array, color: Color, plot: Rect2) -> void:
	var points: PackedVector2Array = []
	for i: int in range(values.size()):
		points.append(Vector2(_get_x(i, plot), _get_y(values[i], plot)))
	if points.size() > 1:
		draw_polyline(points, color, 2.5, true)
	if not points.is_empty():
		draw_circle(points[-1], 5.0, color, true, -1.0, true)


func _draw_names(plot: Rect2) -> void:
	if _player.is_empty():
		return
	var own: float = _get_y(_player[-1], plot)
	var other: float = _get_y(_enemy[-1], plot)
	if absf(own - other) < LABEL_GAP:
		var middle: float = minf((own + other) * 0.5, plot.end.y - LABEL_GAP * 0.5)
		var side: float = -0.5 if own <= other else 0.5
		own = middle + side * LABEL_GAP
		other = middle - side * LABEL_GAP
	for entry: Array in [["Jij", own], ["Vijand", other]]:
		var at: Vector2 = Vector2(plot.end.x + 14.0, entry[1] + 6.0)
		_write(entry[0], at, END_ROOM.x, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_hover(plot: Rect2) -> void:
	var x: float = _get_x(_hovered, plot)
	draw_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), Color(UiStyle.TEXT, 0.4), 1.0)
	for entry: Array in [[_player, PLAYER_COLOR], [_enemy, ENEMY_COLOR]]:
		var at: Vector2 = Vector2(x, _get_y(entry[0][_hovered], plot))
		draw_circle(at, 6.5, CardArt.FRAME)
		draw_circle(at, 4.5, entry[1], true, -1.0, true)
	var box: Rect2 = Rect2(x + 14.0, plot.position.y, 168.0, 84.0)
	if box.end.x > plot.end.x:
		box.position.x = x - 14.0 - box.size.x
	draw_rect(box, UiStyle.PANEL_DARK)
	draw_rect(box, UiStyle.BORDER, false, 1.0)
	var lines: Array[String] = [
		EndScreen.format_time(_times[_hovered]), "Jij  $ %d" % _player[_hovered],
		"Vijand  $ %d" % _enemy[_hovered],
	]
	for i: int in range(lines.size()):
		var at: Vector2 = box.position + Vector2(28.0 if i > 0 else 12.0, 24.0 + i * 24.0)
		_write(lines[i], at, box.size.x - 30.0, HORIZONTAL_ALIGNMENT_LEFT)
		if i > 0:
			draw_circle(at + Vector2(-11.0, -6.0), 4.5, PLAYER_COLOR if i == 1 else ENEMY_COLOR)


func _get_plot() -> Rect2:
	return Rect2(PLOT_MARGIN, size - PLOT_MARGIN - END_ROOM)


func _get_x(index: int, plot: Rect2) -> float:
	return plot.position.x + plot.size.x * (_times[index] - _first) / _seconds


func _get_y(value: int, plot: Rect2) -> float:
	return plot.end.y - plot.size.y * value / _get_top()


func _get_most() -> int:
	var most: int = 0
	for i: int in range(_player.size()):
		most = maxi(most, maxi(_player[i], _enemy[i]))
	return most


## De as eindigt op een rond bedrag boven de hoogste waarde.
func _get_top() -> int:
	var step: int = _choose(STEPS, _get_most() / 3.0)
	return maxi(1, ceili(float(_get_most()) / step)) * step


static func _choose(steps: Array[int], least: float) -> int:
	for step: int in steps:
		if step >= least:
			return step
	return steps[-1]


func _write(text: String, at: Vector2, width: float, alignment: HorizontalAlignment) -> void:
	draw_string(
		get_theme_default_font(), at, text, alignment, width, FONT_SIZE, UiStyle.TEXT_DIM
	)
