class_name CapturePoint
extends RefCounted
## Een gebouw dat een partij kan veroveren, en hoe ver dat is. Alleen CaptureSystem wijzigt dit.

var house: Obstacle
## Van wie het gebouw is; NEUTRAL zolang niemand het had.
var holder: Entity.Team = Entity.Team.NEUTRAL
## Wie het nu aan het veroveren is, of NEUTRAL.
var contender: Entity.Team = Entity.Team.NEUTRAL
## Seconden dat contender er al ongestoord bij staat.
var progress: float = 0.0


static func create(for_house: Obstacle) -> CapturePoint:
	var point: CapturePoint = CapturePoint.new()
	point.house = for_house
	return point


func get_service() -> ObstacleType.Service:
	return house.type.service


func get_share() -> float:
	return clampf(progress / CaptureSystem.CAPTURE_SECONDS, 0.0, 1.0)
