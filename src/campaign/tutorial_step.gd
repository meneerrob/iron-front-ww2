class_name TutorialStep
extends RefCounted
## Eén opdracht uit de uitleg. Verdwijnt zodra de speler hem uitvoert.

var text: String

## Krijgt de TutorialGuide en geeft true als de opdracht gedaan is.
var _is_done: Callable


func _init(instruction: String, is_done: Callable) -> void:
	text = instruction
	_is_done = is_done


func is_done(guide: TutorialGuide) -> bool:
	return _is_done.call(guide)


## Klaar zodra de speler een bevel van dit soort geeft.
static func after_command(instruction: String, command: GDScript) -> TutorialStep:
	return TutorialStep.new(
		instruction, func(guide: TutorialGuide) -> bool: return guide.has_command(command)
	)


## Klaar zodra de speler dit gebouw heeft.
static func after_building(instruction: String, type: BuildingType) -> TutorialStep:
	return TutorialStep.new(
		instruction,
		func(guide: TutorialGuide) -> bool:
			return guide.simulation.teams[Entity.Team.PLAYER].owns(type)
	)
