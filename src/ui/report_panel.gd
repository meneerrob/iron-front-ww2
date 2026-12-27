class_name ReportPanel
extends SubPanel
## Het gevechtsverslag: wat er verloren en uitgeschakeld is, en hoe het gevecht verliep.

const PANEL_WIDTH: float = 1320.0
const CHART_HEIGHT: float = 250.0
const COLUMN_GAP: int = 40
const KINDS: Dictionary[ProductType.Category, Array] = {
	ProductType.Category.INFANTRY: ["soldaat", "soldaten"],
	ProductType.Category.VEHICLE: ["voertuig", "voertuigen"],
	ProductType.Category.BUILDING: ["gebouw", "gebouwen"],
}

var _report: BattleReport


func _init(report: BattleReport) -> void:
	super()
	_report = report
	custom_minimum_size.x = PANEL_WIDTH


func _ready() -> void:
	add_title("GEVECHTSVERSLAG")
	if not _report.is_complete:
		add_text("Dit spel komt uit een oudere versie. Het verslag telt vanaf het laden.", 20)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", COLUMN_GAP)
	column.add_child(row)
	row.add_child(_create_side("Uitgeschakeld", Entity.Team.ENEMY))
	row.add_child(_create_side("Verloren", Entity.Team.PLAYER))
	column.add_child(UiStyle.create_label("Waarde van beide legers", 26, UiStyle.GOLD))
	var chart: StrengthChart = StrengthChart.new()
	chart.custom_minimum_size.y = CHART_HEIGHT
	chart.setup(_report)
	column.add_child(chart)
	add_button("Terug", close)
	place_in_center()


## Bijvoorbeeld "12 soldaten, 1 voertuig en 2 gebouwen".
static func describe(report: BattleReport, team: Entity.Team) -> String:
	var parts: PackedStringArray = []
	for category: ProductType.Category in KINDS:
		var count: int = report.count_losses(team, category)
		if count > 0:
			parts.append("%d %s" % [count, KINDS[category][0 if count == 1 else 1]])
	if parts.is_empty():
		return "niets"
	if parts.size() == 1:
		return parts[0]
	return ", ".join(parts.slice(0, -1)) + " en " + parts[-1]


func _create_side(title: String, team: Entity.Team) -> VBoxContainer:
	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size.x = (PANEL_WIDTH - 2.0 * MARGIN - COLUMN_GAP) * 0.5
	side.add_child(UiStyle.create_label(title, 26, UiStyle.GOLD))
	side.add_child(UiStyle.create_label(describe(_report, team), 22))
	var cards: HFlowContainer = HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 4)
	cards.add_theme_constant_override("v_separation", 4)
	side.add_child(cards)
	for category: ProductType.Category in KINDS:
		var losses: Dictionary[ProductType, int] = _report.get_losses(team, category)
		for type: ProductType in losses:
			cards.add_child(LossCard.new(type, losses[type]))
	return side
