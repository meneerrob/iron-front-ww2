class_name MedalRow
extends RefCounted
## Medaille met niveau, beste tijd en extra doelen op één regel. Het zwaarste gewonnen niveau
## bepaalt de medaille: brons, zilver of goud.

const MEDAL: Texture2D = preload("res://assets/ui/icon_medal.png")
const COLORS: Dictionary[Difficulty.Level, Color] = {
	Difficulty.Level.EASY: Color(0.8, 0.5, 0.28),
	Difficulty.Level.NORMAL: Color(0.82, 0.86, 0.9),
	Difficulty.Level.HARD: Color(1.0, 0.8, 0.28),
}
const NAMES: Dictionary[Difficulty.Level, String] = {
	Difficulty.Level.EASY: "Bronzen medaille",
	Difficulty.Level.NORMAL: "Zilveren medaille",
	Difficulty.Level.HARD: "Gouden medaille",
}


## Het beste resultaat van een gevecht. Leeg als het nog niet gewonnen is.
static func create(key: String, font_size: int, extra_count: int = 0) -> HBoxContainer:
	var best: int = MissionRecords.get_best_level(key)
	var row: HBoxContainer = _create_row()
	if best < 0:
		# Houdt de hoogte gelijk, zodat kaarten naast elkaar op één lijn blijven.
		row.custom_minimum_size.y = font_size * 1.6
		return row
	var level: Difficulty.Level = best as Difficulty.Level
	var record: Dictionary = MissionRecords.get_record(key, level)
	_add_medal(row, level, font_size)
	row.add_child(UiStyle.create_label(
		"%s  %s" % [Difficulty.NAMES[level], EndScreen.format_time(record["seconds"])], font_size
	))
	add_stars(row, record["extras"], extra_count, font_size)
	return row


## Voor het eindscherm: de medaille die de speler net verdiende.
static func create_award(level: Difficulty.Level, font_size: int) -> HBoxContainer:
	var row: HBoxContainer = _create_row()
	_add_medal(row, level, font_size * 2)
	row.add_child(UiStyle.create_label(
		"%s (%s)" % [NAMES[level], Difficulty.NAMES[level].to_lower()], font_size, COLORS[level]
	))
	return row


## Een ster per extra doel; gevuld als het gehaald is.
static func add_stars(row: HBoxContainer, done: int, count: int, font_size: int) -> void:
	for i: int in range(count):
		var color: Color = UiStyle.GOLD if i < done else Color(UiStyle.TEXT_DISABLED, 0.45)
		row.add_child(UiStyle.create_icon(UiStyle.STAR, font_size * 1.1, color))


static func describe_extras(done: int, count: int) -> String:
	return "Extra doelen: %d van %d" % [done, count]


static func _create_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	return row


static func _add_medal(row: HBoxContainer, level: Difficulty.Level, font_size: int) -> void:
	row.add_child(UiStyle.create_icon(MEDAL, font_size * 1.6, COLORS[level]))
