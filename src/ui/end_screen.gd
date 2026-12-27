class_name EndScreen
extends MenuPanel
## Uitslag van het gevecht, met een kort slot en wat de speler nu kan doen.

signal restart_requested
signal menu_requested
signal next_requested
signal verdict_given(verdict: BattleArchive.Verdict)

const PANEL_WIDTH: float = 860.0

var _report: BattleReport
var _report_panel: ReportPanel
## Hier komt de samenvatting van het verslag, boven de knoppen.
var _summary: VBoxContainer
var _report_button: Button


func _ready() -> void:
	hide()


## Result is null bij een nederlaag of een gevecht dat niet meetelt.
func show_result(
	has_won: bool, seconds: float, epilogue: String, has_next: bool = false,
	result: MissionResult = null
) -> void:
	custom_minimum_size.x = PANEL_WIDTH
	add_title(
		"OVERWINNING" if has_won else "VERSLAGEN", UiStyle.GOLD if has_won else UiStyle.BAD, 64
	)
	for text: String in [epilogue, "Speeltijd %s" % format_time(seconds)]:
		add_text(text, 26).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if result != null:
		_add_result(result)
	_summary = VBoxContainer.new()
	_summary.add_theme_constant_override("separation", 10)
	column.add_child(_summary)
	if has_next:
		add_button("Volgende missie", next_requested.emit)
	var first: HBoxContainer = _add_row(column)
	_report_button = _move_to(first, add_button("Gevechtsverslag", _open_report))
	_report_button.hide()
	_move_to(first, add_button("Verder kijken", hide))
	var second: HBoxContainer = _add_row(column)
	_move_to(second, add_button("Opnieuw spelen", restart_requested.emit))
	_move_to(second, add_button("Naar hoofdmenu", menu_requested.emit))
	place_in_center()
	show()


## Met de vraag hoe het ging, als dit gevecht bewaard is om de moeilijkheid af te stellen.
func add_report(report: BattleReport, asks_verdict: bool) -> void:
	_report = report
	_report_button.show()
	for side: Array in [
		["Uitgeschakeld", Entity.Team.ENEMY], ["Verloren", Entity.Team.PLAYER],
	]:
		var text: String = "%s: %s" % [side[0], ReportPanel.describe(report, side[1])]
		_center(_summary, text, 24, UiStyle.TEXT)
	if not asks_verdict:
		return
	_center(_summary, "Hoe was dit gevecht?", 24, UiStyle.GOLD)
	var row: HBoxContainer = _add_row(_summary)
	var group: ButtonGroup = ButtonGroup.new()
	for verdict: BattleArchive.Verdict in BattleArchive.VERDICTS:
		var button: Button = _move_to(
			row, add_button(BattleArchive.VERDICTS[verdict], verdict_given.emit.bind(verdict))
		)
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", 20)
	_center(
		_summary, "Rustig aan gedaan? Dan telt het niet mee bij het afstellen van de moeilijkheid.",
		19, UiStyle.TEXT_DIM
	)


func _open_report() -> void:
	hide()
	_report_panel = ReportPanel.new(_report)
	_report_panel.closed.connect(_on_report_closed)
	add_sibling(_report_panel)


func _on_report_closed() -> void:
	_report_panel.queue_free()
	_report_panel = null
	show()


static func _center(parent: Control, text: String, font_size: int, color: Color) -> void:
	var label: Label = UiStyle.create_label(text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)


static func _add_row(parent: Control) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


## Knoppen naast elkaar, allemaal even breed.
static func _move_to(row: HBoxContainer, button: Button) -> Button:
	button.reparent(row)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = 1.0
	return button


func _add_result(result: MissionResult) -> void:
	column.add_child(MedalRow.create_award(result.level, 26))
	if result.extra_count > 0:
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(UiStyle.create_label(
			MedalRow.describe_extras(result.extras, result.extra_count), 24
		))
		MedalRow.add_stars(row, result.extras, result.extra_count, 24)
		column.add_child(row)
	var text: String = "Beste tijd op dit niveau: %s" % format_time(result.best_seconds)
	if result.is_fastest:
		text = "Je snelste tijd op dit niveau!"
	add_text(text, 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func format_time(seconds: float) -> String:
	var total: int = floori(seconds)
	return "%d:%02d" % [total / 60, total % 60]
